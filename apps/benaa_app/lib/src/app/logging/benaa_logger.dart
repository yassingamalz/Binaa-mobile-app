/// Logger facade without child personal data (BK-037, NFR-PRIV-04,
/// docs/12-architecture.md §6.6 and §14.1).
///
/// Rules enforced here, not left to callers:
/// - structured key/value fields only; there is no free-text message;
/// - only keys from [BenaaLogger.allowedKeys] are kept, every other key is
///   dropped (names, notes, e-mails, tokens … can never pass);
/// - values must be numbers, booleans, enums or short identifier-like
///   strings (no spaces, at most 64 characters); anything else is
///   replaced by [BenaaLogger.redacted];
/// - errors are logged as their runtime type and stack trace only, never
///   their message (messages may interpolate model data);
/// - release builds keep `warning` and above only.
library;

import 'dart:collection';

import 'package:flutter/foundation.dart';

/// Severity of a [LogRecord].
enum LogLevel { debug, info, warning, error }

/// One sanitized log entry.
@immutable
class LogRecord {
  const LogRecord({
    required this.time,
    required this.level,
    required this.module,
    required this.event,
    this.fields = const {},
    this.errorType,
    this.stackTrace,
  });

  final DateTime time;
  final LogLevel level;

  /// Module or layer, e.g. `app`, `router`, `skill_building`.
  final String module;

  /// Event name, e.g. `route_changed`, `uncaught_error`.
  final String event;

  /// Sanitized fields (allowed keys, safe values only).
  final Map<String, Object> fields;

  /// Runtime type of the error, if any (never its message).
  final String? errorType;
  final StackTrace? stackTrace;

  /// Single-line form used by the console sink and in tests.
  @override
  String toString() {
    final buffer = StringBuffer()
      ..write('${level.name.toUpperCase()} $module/$event');
    fields.forEach((key, value) => buffer.write(' $key=$value'));
    if (errorType != null) buffer.write(' error=$errorType');
    return buffer.toString();
  }
}

/// Destination of log records (console, ring buffer, test capture).
abstract interface class LogSink {
  void write(LogRecord record);
}

/// Keeps the last [capacity] records in memory (§14.1: logs stay on the
/// device).
class RingBufferLogSink implements LogSink {
  RingBufferLogSink({this.capacity = 300});

  final int capacity;
  final Queue<LogRecord> _records = Queue();

  List<LogRecord> get records => List.unmodifiable(_records);

  @override
  void write(LogRecord record) {
    _records.addLast(record);
    while (_records.length > capacity) {
      _records.removeFirst();
    }
  }
}

/// Prints records with [debugPrint] (no `print`, lint `avoid_print`).
class ConsoleLogSink implements LogSink {
  const ConsoleLogSink();

  @override
  void write(LogRecord record) => debugPrint(record.toString());
}

/// The app logger. Created once in the composition root and read through
/// `loggerProvider`.
class BenaaLogger {
  BenaaLogger({
    List<LogSink>? sinks,
    LogLevel? minimumLevel,
    DateTime Function()? clock,
  }) : sinks = sinks ?? [if (kDebugMode) const ConsoleLogSink()],
       minimumLevel =
           minimumLevel ?? (kReleaseMode ? LogLevel.warning : LogLevel.debug),
       _clock = clock ?? DateTime.now;

  /// Logger that drops everything (default in widget tests).
  BenaaLogger.silent() : this(sinks: const []);

  final List<LogSink> sinks;
  final LogLevel minimumLevel;
  final DateTime Function() _clock;

  /// Field keys that may appear in logs (docs/12-architecture.md §6.6:
  /// level, module, event, app version, flavor, device class, OS major,
  /// pseudonymous IDs, error type, route names).
  static const Set<String> allowedKeys = {
    'appVersion',
    'flavor',
    'deviceClass',
    'osMajor',
    'locale',
    'themeMode',
    'route',
    'routeId',
    'previousRouteId',
    'action',
    'destination',
    'count',
    'durationMs',
    'fatal',
    'library',
    'childRef',
    'assignmentId',
    'activityId',
    'engineId',
    'droppedKeys',
  };

  /// Replacement for values that are not safe to log.
  static const String redacted = '[redacted]';

  static final RegExp _safeString = RegExp(r'^[A-Za-z0-9_.:/\-]{0,64}$');

  void debug(String module, String event, [Map<String, Object?>? fields]) =>
      log(LogLevel.debug, module, event, fields: fields);

  void info(String module, String event, [Map<String, Object?>? fields]) =>
      log(LogLevel.info, module, event, fields: fields);

  void warning(String module, String event, [Map<String, Object?>? fields]) =>
      log(LogLevel.warning, module, event, fields: fields);

  void error(
    String module,
    String event, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?>? fields,
  }) => log(
    LogLevel.error,
    module,
    event,
    fields: fields,
    error: error,
    stackTrace: stackTrace,
  );

  /// Writes one record after sanitizing [fields] and [error].
  void log(
    LogLevel level,
    String module,
    String event, {
    Map<String, Object?>? fields,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level.index < minimumLevel.index || sinks.isEmpty) return;
    final record = LogRecord(
      time: _clock(),
      level: level,
      module: sanitizeValue(module).toString(),
      event: sanitizeValue(event).toString(),
      fields: sanitizeFields(fields ?? const {}),
      errorType: error == null ? null : errorTypeOf(error),
      stackTrace: stackTrace,
    );
    for (final sink in sinks) {
      sink.write(record);
    }
  }

  /// Keeps allowed keys with safe values; counts the dropped keys.
  static Map<String, Object> sanitizeFields(Map<String, Object?> fields) {
    final result = <String, Object>{};
    var dropped = 0;
    fields.forEach((key, value) {
      if (!allowedKeys.contains(key) || key == 'droppedKeys') {
        dropped++;
        return;
      }
      if (value == null) return;
      result[key] = sanitizeValue(value);
    });
    if (dropped > 0) result['droppedKeys'] = dropped;
    return result;
  }

  /// A number, boolean, enum name or identifier-like string; everything
  /// else (free text, objects, collections) becomes [redacted].
  static Object sanitizeValue(Object value) => switch (value) {
    num() || bool() => value,
    Enum(:final name) => name,
    String() when _safeString.hasMatch(value) => value,
    _ => redacted,
  };

  /// Runtime type of [error] without its message. FlutterError details
  /// are unwrapped to the original exception type.
  static String errorTypeOf(Object error) {
    final inner = error is FlutterErrorDetails ? error.exception : error;
    final type = inner.runtimeType.toString();
    return _safeString.hasMatch(type) ? type : redacted;
  }
}
