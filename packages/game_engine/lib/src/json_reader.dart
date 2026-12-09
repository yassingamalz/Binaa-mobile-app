/// Strict reading of activity and content JSON with exact field paths in
/// the errors (docs/12-architecture.md §8.4: "fail with exact field
/// errors"). No Flutter imports.
library;

/// Activity or content data that does not match the expected shape.
class ActivityDataException implements Exception {
  ActivityDataException(this.path, this.message);

  /// Field path, e.g. `engineParams.itemsPerTrial`.
  final String path;

  /// What is wrong.
  final String message;

  @override
  String toString() => 'ActivityDataException($path: $message)';
}

/// Reads fields of one JSON object; [prefix] is its path.
class JsonFields {
  JsonFields(Object? json, this.prefix) : _json = _asObject(json, prefix);

  static Map<String, Object?> _asObject(Object? json, String prefix) {
    if (json is Map<String, Object?>) return json;
    if (json is Map && json.keys.every((k) => k is String)) {
      return Map<String, Object?>.from(json);
    }
    throw ActivityDataException(
      prefix.isEmpty ? r'$' : prefix,
      'expected a JSON object',
    );
  }

  final Map<String, Object?> _json;
  final String prefix;

  /// The underlying object.
  Map<String, Object?> get raw => _json;

  /// Path of [key] inside this object.
  String path(String key) => prefix.isEmpty ? key : '$prefix.$key';

  bool has(String key) => _json[key] != null;

  Object? value(String key) => _json[key];

  ActivityDataException error(String key, String message) =>
      ActivityDataException(path(key), message);

  String string(String key) {
    final v = _json[key];
    if (v is String && v.trim().isNotEmpty) return v;
    throw error(key, 'expected a non-empty string');
  }

  String? optString(String key) {
    final v = _json[key];
    if (v == null) return null;
    if (v is String && v.trim().isNotEmpty) return v;
    throw error(key, 'expected a non-empty string or null');
  }

  int integer(String key, {int? min, int? max}) {
    final v = _json[key];
    if (v is! int) throw error(key, 'expected an integer');
    if (min != null && v < min) throw error(key, 'must be >= $min');
    if (max != null && v > max) throw error(key, 'must be <= $max');
    return v;
  }

  int? optInt(String key, {int? min, int? max}) =>
      _json[key] == null ? null : integer(key, min: min, max: max);

  bool boolean(String key, {bool? defaultValue}) {
    final v = _json[key];
    if (v == null && defaultValue != null) return defaultValue;
    if (v is bool) return v;
    throw error(key, 'expected true or false');
  }

  JsonFields object(String key) => JsonFields(_json[key], path(key));

  JsonFields? optObject(String key) => _json[key] == null ? null : object(key);

  List<Object?> list(String key, {int minLength = 0}) {
    final v = _json[key];
    if (v is! List) throw error(key, 'expected a list');
    if (v.length < minLength) {
      throw error(key, 'expected at least $minLength entries');
    }
    return List<Object?>.from(v);
  }

  /// A string-to-string map, e.g. item tags.
  Map<String, String> stringMap(String key) {
    final v = _json[key];
    if (v == null) return const {};
    final m = JsonFields(v, path(key)).raw;
    return {
      for (final e in m.entries)
        e.key: e.value is String
            ? e.value! as String
            : throw ActivityDataException(
                '${path(key)}.${e.key}',
                'expected a string',
              ),
    };
  }

  /// Parses [key] with [parse]; a format error of the value becomes an
  /// [ActivityDataException] on this field.
  T field<T>(String key, T Function(Object? value) parse) {
    try {
      return parse(_json[key]);
    } on ActivityDataException {
      rethrow;
    } on Object catch (e) {
      throw error(key, _short(e));
    }
  }

  static String _short(Object e) {
    final text = e.toString();
    return text.length > 160 ? '${text.substring(0, 160)}…' : text;
  }
}
