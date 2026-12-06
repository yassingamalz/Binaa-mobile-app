// Internal helpers for hand-written JSON (de)serialization. Not exported.

import '../exceptions.dart';

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Validates a UUID string (canonical 8-4-4-4-12 hex form) and returns it in
/// lower case. Throws [ModelValidationException].
String requireUuid(String value, String model, String field) {
  final normalized = value.toLowerCase();
  if (!_uuidPattern.hasMatch(normalized)) {
    throw ModelValidationException(model, field, 'not a UUID: "$value"');
  }
  return normalized;
}

/// Same as [requireUuid] for nullable values.
String? optionalUuid(String? value, String model, String field) =>
    value == null ? null : requireUuid(value, model, field);

/// Returns [value] as a UTC [DateTime].
DateTime utc(DateTime value) => value.toUtc();

/// Same as [utc] for nullable values.
DateTime? optionalUtc(DateTime? value) => value?.toUtc();

/// Returns a UTC midnight [DateTime] for a calendar date (Postgres `date`).
DateTime dateOnly(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// Same as [dateOnly] for nullable values.
DateTime? optionalDateOnly(DateTime? value) =>
    value == null ? null : dateOnly(value);

/// Formats a calendar date as `YYYY-MM-DD`.
String formatDate(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-'
      '${two(value.day)}';
}

/// Fails with a [ModelValidationException] unless [condition] holds.
void check(bool condition, String model, String field, String reason) {
  if (!condition) throw ModelValidationException(model, field, reason);
}

/// Fails unless [value] is not empty after trimming.
String requireNonBlank(String value, String model, String field) {
  check(value.trim().isNotEmpty, model, field, 'must not be blank');
  return value;
}

/// Returns a deep, unmodifiable copy of a JSON value and checks that it only
/// holds JSON types (null, bool, num, String, List, Map with String keys).
Object? freezeJson(Object? value, String model, String field) {
  if (value == null || value is bool || value is num || value is String) {
    if (value is double && !value.isFinite) {
      throw ModelValidationException(model, field, 'non-finite number');
    }
    return value;
  }
  if (value is List) {
    return List<Object?>.unmodifiable(
      value.map((Object? e) => freezeJson(e, model, field)),
    );
  }
  if (value is Map) {
    final out = <String, Object?>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) {
        throw ModelValidationException(model, field, 'map keys must be text');
      }
      out[key] = freezeJson(entry.value, model, '$field.$key');
    }
    return Map<String, Object?>.unmodifiable(out);
  }
  throw ModelValidationException(
    model,
    field,
    'not a JSON value (${value.runtimeType})',
  );
}

/// [freezeJson] for a JSON object.
Map<String, Object?> freezeObject(
  Map<String, Object?> value,
  String model,
  String field,
) => freezeJson(value, model, field)! as Map<String, Object?>;

/// Deep equality for JSON values.
bool jsonEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !jsonEquals(a[key], b[key])) return false;
    }
    return true;
  }
  return a == b;
}

/// Deep hash for JSON values, consistent with [jsonEquals].
int jsonHash(Object? value) {
  if (value is List) return Object.hashAll(value.map(jsonHash));
  if (value is Map) {
    // Order-independent for maps.
    return Object.hashAllUnordered(
      value.entries.map((e) => Object.hash(e.key, jsonHash(e.value))),
    );
  }
  return value.hashCode;
}

/// Equality for lists of values with normal `==`.
bool listEquals<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Converts a raw JSON value to text, for use inside [JsonReader.field].
String asText(Object? value) {
  if (value == null) throw const FormatException('is required');
  if (value is! String) throw const FormatException('expected text');
  return value;
}

/// Converts a raw JSON value to a list, for use inside [JsonReader.field].
List<Object?> asList(Object? value) {
  if (value == null) throw const FormatException('is required');
  if (value is! List<Object?>) throw const FormatException('expected an array');
  return value;
}

/// Typed, validating reader over a decoded JSON object.
///
/// Every failure is a [ModelValidationException] naming the model and key.
/// Values of failing fields are not included (they may be free text).
final class JsonReader {
  JsonReader(this.json, this.model);

  final Map<String, Object?> json;
  final String model;

  Never _fail(String key, String reason) =>
      throw ModelValidationException(model, key, reason);

  Object? _required(String key) {
    if (!json.containsKey(key) || json[key] == null) {
      _fail(key, 'is required');
    }
    return json[key];
  }

  /// Required text value.
  String string(String key) {
    final value = _required(key);
    if (value is! String) _fail(key, 'expected text');
    return value;
  }

  /// Optional text value (absent or null gives null).
  String? optString(String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) _fail(key, 'expected text');
    return value;
  }

  int _toInt(String key, Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite && value == value.truncate()) {
      return value.toInt();
    }
    _fail(key, 'expected an integer');
  }

  /// Required integer.
  int integer(String key) => _toInt(key, _required(key));

  /// Optional integer; [defaultValue] when absent or null.
  int? optInt(String key, {int? defaultValue}) {
    final value = json[key];
    if (value == null) return defaultValue;
    return _toInt(key, value);
  }

  /// Boolean; [defaultValue] when absent or null, required if no default.
  bool boolean(String key, {bool? defaultValue}) {
    final value = json[key];
    if (value == null) {
      if (defaultValue != null) return defaultValue;
      _fail(key, 'is required');
    }
    if (value is! bool) _fail(key, 'expected true or false');
    return value;
  }

  DateTime _toDateTime(String key, Object? value) {
    if (value is! String) _fail(key, 'expected an ISO-8601 timestamp');
    final parsed = DateTime.tryParse(value);
    if (parsed == null) _fail(key, 'expected an ISO-8601 timestamp');
    return parsed.toUtc();
  }

  /// Required timestamp (`timestamptz`), returned in UTC.
  DateTime dateTime(String key) => _toDateTime(key, _required(key));

  /// Optional timestamp, returned in UTC.
  DateTime? optDateTime(String key) {
    final value = json[key];
    return value == null ? null : _toDateTime(key, value);
  }

  DateTime _toDate(String key, Object? value) {
    if (value is! String) _fail(key, 'expected a date YYYY-MM-DD');
    final match = _datePattern.firstMatch(value);
    if (match == null) _fail(key, 'expected a date YYYY-MM-DD');
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final date = DateTime.utc(y, m, d);
    if (date.year != y || date.month != m || date.day != d) {
      _fail(key, 'not a real calendar date');
    }
    return date;
  }

  /// Required calendar date (`date`), as UTC midnight.
  DateTime date(String key) => _toDate(key, _required(key));

  /// Optional calendar date.
  DateTime? optDate(String key) {
    final value = json[key];
    return value == null ? null : _toDate(key, value);
  }

  Map<String, Object?> _toObject(String key, Object? value) {
    if (value is! Map<String, Object?>) _fail(key, 'expected a JSON object');
    return value;
  }

  /// Required JSON object.
  Map<String, Object?> object(String key) => _toObject(key, _required(key));

  /// Optional JSON object.
  Map<String, Object?>? optObject(String key) {
    final value = json[key];
    return value == null ? null : _toObject(key, value);
  }

  List<Object?> _toList(String key, Object? value) {
    if (value is! List<Object?>) _fail(key, 'expected a JSON array');
    return value;
  }

  /// Required JSON array.
  List<Object?> list(String key) => _toList(key, _required(key));

  /// Optional JSON array.
  List<Object?>? optList(String key) {
    final value = json[key];
    return value == null ? null : _toList(key, value);
  }

  /// Required array of text values.
  List<String> stringList(String key) => _strings(key, list(key));

  /// Optional array of text values.
  List<String>? optStringList(String key) {
    final raw = optList(key);
    return raw == null ? null : _strings(key, raw);
  }

  List<String> _strings(String key, List<Object?> raw) => [
    for (final e in raw)
      if (e is String) e else _fail(key, 'expected an array of text'),
  ];

  /// Optional array of integers.
  List<int>? optIntList(String key) {
    final raw = optList(key);
    if (raw == null) return null;
    return [for (final e in raw) _toInt(key, e)];
  }

  /// Converts the value at [key] with [convert]; nested validation errors are
  /// re-thrown with this model and key as prefix, and other format errors
  /// (e.g. from ID value types) are wrapped.
  T field<T>(String key, T Function(Object? raw) convert) {
    try {
      return convert(json[key]);
    } on ModelValidationException catch (e) {
      if (e.model == model && e.field == key) rethrow;
      // Value types and enums report field `value`: name the key instead.
      if (e.field == 'value') _fail(key, e.reason);
      throw e.nestedIn(model, key);
    } on FormatException catch (e) {
      _fail(key, e.message);
    } on ArgumentError catch (e) {
      _fail(key, '${e.message}');
    }
  }
}
