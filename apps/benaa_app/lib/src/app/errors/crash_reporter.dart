/// Crash / error reporting interface (BK-037).
///
/// **[Assumption – pending D31]** The reporting tool is not decided yet
/// (docs/12-architecture.md §14.3). Until then the app uses
/// [NoopCrashReporter]; the recommended option A (sanitized records into a
/// Supabase `client_errors` table through the outbox) implements this
/// interface later, without changes to callers.
library;

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// A sanitized error report: no messages, no child data, no free text.
@immutable
class ErrorReport {
  const ErrorReport({
    required this.errorType,
    required this.fatal,
    required this.flavor,
    this.library,
    this.stackTrace,
  });

  /// Runtime type of the error (see `BenaaLogger.errorTypeOf`).
  final String errorType;

  /// Whether the error escaped every handler (zone / platform dispatcher).
  final bool fatal;
  final BenaaFlavor flavor;

  /// Flutter library that reported the error (e.g. `widgets library`).
  final String? library;
  final StackTrace? stackTrace;

  @override
  String toString() =>
      'ErrorReport($errorType, fatal: $fatal, flavor: ${flavor.name}, '
      'library: $library)';
}

/// Sends [ErrorReport]s somewhere (D31).
abstract interface class CrashReporter {
  Future<void> report(ErrorReport report);
}

/// Default reporter: does nothing **[Assumption – pending D31]**.
class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  Future<void> report(ErrorReport report) async {}
}
