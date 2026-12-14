import 'dart:convert';
import 'dart:io';

import 'issue.dart';

/// A schema file uses a keyword this validator does not implement, or is
/// otherwise malformed. Thrown at load time, so an unsupported keyword is
/// never silently ignored.
final class SchemaDefinitionException implements Exception {
  /// Creates the exception.
  const SchemaDefinitionException(this.schema, this.path, this.message);

  /// Schema name, e.g. `activity.schema.json`.
  final String schema;

  /// Location inside the schema.
  final String path;

  /// What is wrong.
  final String message;

  @override
  String toString() => 'Invalid schema $schema at $path: $message';
}

/// One place where an instance does not match its schema.
final class SchemaViolation {
  /// Creates a violation.
  const SchemaViolation(this.path, this.message);

  /// JSON path in the instance.
  final JsonPath path;

  /// Message.
  final String message;

  @override
  String toString() => '$path: $message';
}

/// A set of JSON Schema documents (a strict subset of draft 2020-12),
/// addressed by their file name relative to the schema folder, e.g.
/// `activity.schema.json` or `engine-params/ENG.MEMORY_CARDS.schema.json`.
///
/// Supported keywords: `type`, `enum`, `const`, `required`, `properties`,
/// `additionalProperties`, `propertyNames`, `pattern`, `minLength`,
/// `maxLength`, `minimum`, `maximum`, `minItems`, `maxItems`, `uniqueItems`,
/// `items`, `$ref` (`#/$defs/x` and `file.json#/$defs/x`), `$defs`, and the
/// annotations `$schema`, `$id`, `$comment`, `title`, `description`. Any other
/// keyword is rejected when the schema is loaded. `default` is rejected on
/// purpose: values come from authors and specialists, never from schema
/// defaults (NFR-CONT-06).
final class SchemaSet {
  SchemaSet._(this._docs);

  /// Builds a set from already decoded documents (name -> JSON).
  factory SchemaSet.fromDocuments(Map<String, Object?> docs) {
    final set = SchemaSet._(Map.unmodifiable(docs));
    for (final e in docs.entries) {
      set._check(e.key, e.value, '#');
    }
    return set;
  }

  /// Loads every `*.json` file under [dir] (recursively).
  factory SchemaSet.load(Directory dir) {
    final docs = <String, Object?>{};
    final rootPath = dir.absolute.path;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final name = f.absolute.path
          .substring(rootPath.length + 1)
          .replaceAll(Platform.pathSeparator, '/');
      try {
        docs[name] = jsonDecode(f.readAsStringSync());
      } on FormatException catch (e) {
        throw SchemaDefinitionException(
          name,
          '#',
          'not valid JSON: ${e.message}',
        );
      }
    }
    return SchemaSet.fromDocuments(docs);
  }

  final Map<String, Object?> _docs;

  /// Names of the loaded schema documents.
  Iterable<String> get names => _docs.keys;

  /// Whether a document named [name] exists.
  bool contains(String name) => _docs.containsKey(name);

  static const _annotations = {
    r'$schema',
    r'$id',
    r'$comment',
    'title',
    'description',
  };
  static const _keywords = {
    'type',
    'enum',
    'const',
    'required',
    'properties',
    'additionalProperties',
    'propertyNames',
    'pattern',
    'minLength',
    'maxLength',
    'minimum',
    'maximum',
    'minItems',
    'maxItems',
    'uniqueItems',
    'items',
    r'$ref',
    r'$defs',
  };
  static const _types = {
    'object',
    'array',
    'string',
    'integer',
    'number',
    'boolean',
    'null',
  };

  void _check(String doc, Object? schema, String at) {
    if (schema is bool) return;
    if (schema is! Map<String, Object?>) {
      throw SchemaDefinitionException(doc, at, 'a schema must be an object');
    }
    for (final e in schema.entries) {
      final k = e.key;
      final v = e.value;
      final here = '$at/$k';
      if (k == 'default') {
        throw SchemaDefinitionException(
          doc,
          here,
          '"default" is not allowed: values are set by authors and '
          'specialists, not by schema defaults (NFR-CONT-06)',
        );
      }
      if (_annotations.contains(k)) continue;
      if (!_keywords.contains(k)) {
        throw SchemaDefinitionException(doc, here, 'unsupported keyword "$k"');
      }
      switch (k) {
        case 'type':
          final list = v is List ? v : [v];
          for (final t in list) {
            if (!_types.contains(t)) {
              throw SchemaDefinitionException(doc, here, 'unknown type $t');
            }
          }
        case 'properties' || r'$defs':
          if (v is! Map<String, Object?>) {
            throw SchemaDefinitionException(doc, here, 'must be an object');
          }
          for (final p in v.entries) {
            _check(doc, p.value, '$here/${p.key}');
          }
        case 'additionalProperties' || 'items' || 'propertyNames':
          _check(doc, v, here);
        case 'required' || 'enum':
          if (v is! List) {
            throw SchemaDefinitionException(doc, here, 'must be an array');
          }
        case 'pattern':
          if (v is! String) {
            throw SchemaDefinitionException(doc, here, 'must be a string');
          }
          RegExp(v);
        case r'$ref':
          if (v is! String) {
            throw SchemaDefinitionException(doc, here, 'must be a string');
          }
          _resolve(doc, v, here);
      }
    }
  }

  ({String doc, Object? schema}) _resolve(String doc, String ref, String at) {
    final hash = ref.indexOf('#');
    final filePart = hash < 0 ? ref : ref.substring(0, hash);
    final pointer = hash < 0 ? '' : ref.substring(hash + 1);
    var target = doc;
    if (filePart.isNotEmpty) {
      final slash = doc.lastIndexOf('/');
      target = slash < 0 ? filePart : '${doc.substring(0, slash + 1)}$filePart';
      // Allow references from a sub-folder to the schema root.
      if (!_docs.containsKey(target) && _docs.containsKey(filePart)) {
        target = filePart;
      }
    }
    if (!_docs.containsKey(target)) {
      throw SchemaDefinitionException(doc, at, 'unresolved \$ref "$ref"');
    }
    Object? node = _docs[target];
    for (final part in pointer.split('/').where((p) => p.isNotEmpty)) {
      if (node is Map<String, Object?> && node.containsKey(part)) {
        node = node[part];
      } else {
        throw SchemaDefinitionException(doc, at, 'unresolved \$ref "$ref"');
      }
    }
    return (doc: target, schema: node);
  }

  /// Validates [instance] against the schema document [name]. Returns every
  /// violation; an empty list means valid.
  /// [at] is the path of [instance] inside its file (default `$`).
  List<SchemaViolation> validate(
    String name,
    Object? instance, {
    JsonPath at = JsonPath.root,
  }) {
    if (!_docs.containsKey(name)) {
      throw ArgumentError.value(name, 'name', 'unknown schema');
    }
    final out = <SchemaViolation>[];
    _validate(name, _docs[name], instance, at, out);
    return out;
  }

  void _validate(
    String doc,
    Object? schema,
    Object? value,
    JsonPath path,
    List<SchemaViolation> out,
  ) {
    if (schema == true) return;
    if (schema == false) {
      out.add(SchemaViolation(path, 'not allowed here'));
      return;
    }
    final s = schema! as Map<String, Object?>;

    final ref = s[r'$ref'];
    if (ref is String) {
      final r = _resolve(doc, ref, path.toString());
      _validate(r.doc, r.schema, value, path, out);
    }

    final type = s['type'];
    if (type != null) {
      final types = type is List ? type.cast<String>() : [type as String];
      if (!types.any((t) => _isType(value, t))) {
        out.add(
          SchemaViolation(
            path,
            'expected ${types.join(' or ')}, got ${_describe(value)}',
          ),
        );
        return;
      }
    }
    if (s.containsKey('const') && !jsonDeepEquals(s['const'], value)) {
      out.add(
        SchemaViolation(
          path,
          'must be ${jsonEncode(s['const'])}, got ${_describe(value)}',
        ),
      );
      return;
    }
    final enumValues = s['enum'];
    if (enumValues is List &&
        !enumValues.any((e) => jsonDeepEquals(e, value))) {
      out.add(
        SchemaViolation(
          path,
          'must be one of ${enumValues.map(jsonEncode).join(', ')}; '
          'got ${_describe(value)}',
        ),
      );
      return;
    }

    if (value is String) {
      final pattern = s['pattern'];
      if (pattern is String && !RegExp(pattern).hasMatch(value)) {
        out.add(
          SchemaViolation(
            path,
            '${_describe(value)} does not match the pattern $pattern',
          ),
        );
      }
      final minLength = s['minLength'];
      if (minLength is int && value.runes.length < minLength) {
        out.add(
          SchemaViolation(
            path,
            minLength == 1
                ? 'must not be empty'
                : 'must have at least $minLength characters',
          ),
        );
      }
      final maxLength = s['maxLength'];
      if (maxLength is int && value.runes.length > maxLength) {
        out.add(
          SchemaViolation(path, 'must have at most $maxLength characters'),
        );
      }
    }

    if (value is num) {
      final minimum = s['minimum'];
      if (minimum is num && value < minimum) {
        out.add(SchemaViolation(path, 'must be >= $minimum, got $value'));
      }
      final maximum = s['maximum'];
      if (maximum is num && value > maximum) {
        out.add(SchemaViolation(path, 'must be <= $maximum, got $value'));
      }
    }

    if (value is List) {
      final minItems = s['minItems'];
      if (minItems is int && value.length < minItems) {
        out.add(
          SchemaViolation(
            path,
            'must have at least $minItems item(s), has ${value.length}',
          ),
        );
      }
      final maxItems = s['maxItems'];
      if (maxItems is int && value.length > maxItems) {
        out.add(
          SchemaViolation(
            path,
            'must have at most $maxItems item(s), has ${value.length}',
          ),
        );
      }
      if (s['uniqueItems'] == true) {
        for (var i = 0; i < value.length; i++) {
          for (var j = 0; j < i; j++) {
            if (jsonDeepEquals(value[i], value[j])) {
              out.add(SchemaViolation(path.index(i), 'duplicate of [$j]'));
              break;
            }
          }
        }
      }
      if (s.containsKey('items')) {
        for (var i = 0; i < value.length; i++) {
          _validate(doc, s['items'], value[i], path.index(i), out);
        }
      }
    }

    if (value is Map<String, Object?>) {
      final required = s['required'];
      if (required is List) {
        for (final r in required.cast<String>()) {
          if (!value.containsKey(r)) {
            out.add(
              SchemaViolation(path.key(r), 'required property is missing'),
            );
          }
        }
      }
      final props = s['properties'];
      final properties = props is Map<String, Object?>
          ? props
          : const <String, Object?>{};
      final names = s['propertyNames'];
      for (final e in value.entries) {
        final childPath = path.key(e.key);
        if (names != null) {
          final sub = <SchemaViolation>[];
          _validate(doc, names, e.key, childPath, sub);
          if (sub.isNotEmpty) {
            out.add(
              SchemaViolation(
                childPath,
                'invalid property name: ${sub.first.message}',
              ),
            );
          }
        }
        if (properties.containsKey(e.key)) {
          _validate(doc, properties[e.key], e.value, childPath, out);
        } else if (s.containsKey('additionalProperties')) {
          final ap = s['additionalProperties'];
          if (ap == false) {
            out.add(
              SchemaViolation(
                childPath,
                'unknown property (not allowed by the schema)',
              ),
            );
          } else {
            _validate(doc, ap, e.value, childPath, out);
          }
        }
      }
    }
  }

  static bool _isType(Object? v, String t) => switch (t) {
    'null' => v == null,
    'boolean' => v is bool,
    'string' => v is String,
    'number' => v is num,
    'integer' => v is int || (v is double && v == v.truncateToDouble()),
    'object' => v is Map<String, Object?>,
    'array' => v is List,
    _ => false,
  };

  static String _describe(Object? v) {
    switch (v) {
      case null:
        return 'null';
      case bool():
        return 'boolean $v';
      case int():
        return 'integer $v';
      case double():
        return 'number $v';
      case String():
        final short = v.length > 40 ? '${v.substring(0, 40)}...' : v;
        return 'string ${jsonEncode(short)}';
      case List():
        return 'array';
      case Map():
        return 'object';
      default:
        return v.runtimeType.toString();
    }
  }
}

/// Deep equality of decoded JSON values.
bool jsonDeepEquals(Object? a, Object? b) {
  if (a is num && b is num) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonDeepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !jsonDeepEquals(a[k], b[k])) return false;
    }
    return true;
  }
  return a == b;
}
