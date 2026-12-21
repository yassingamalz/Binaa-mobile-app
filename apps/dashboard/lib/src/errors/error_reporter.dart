/// Error reporting of the dashboard (BK-080, NFR-REL-04,
/// docs/security/error-reporting.md).
///
/// The tool is not chosen yet **[Assumption – pending D31]**: the default
/// [NoopErrorReporter] sends nothing anywhere. Every implementation must
/// pass reports through [scrubPii] before anything leaves the browser, and
/// never attaches user-entered text, request bodies or user identities.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

/// One error report, already scrubbed.
@immutable
class ErrorReport {
  const ErrorReport({
    required this.errorType,
    required this.message,
    required this.stackTrace,
    this.route,
    this.fatal = false,
  });

  /// Runtime type of the error (e.g. `StateError`).
  final String errorType;
  final String message;
  final String stackTrace;

  /// Route name without parameters (breadcrumb).
  final String? route;
  final bool fatal;
}

/// Receives scrubbed error reports.
abstract interface class ErrorReporter {
  Future<void> report(ErrorReport report);
}

/// Sends nothing (default until D31). In debug builds it prints the
/// scrubbed report to the console.
class NoopErrorReporter implements ErrorReporter {
  const NoopErrorReporter();

  @override
  Future<void> report(ErrorReport report) async {
    if (kDebugMode) {
      debugPrint('[error] ${report.errorType}: ${report.message}');
    }
  }
}

/// Maximum length of a message or stack trace (8 KB) [Suggestion].
const int maxReportLength = 8 * 1024;

final _email = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');
final _uuid = RegExp(
  r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
);
final _jwt = RegExp(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+');
final _bearer = RegExp(
  r'''((?:bearer|apikey|authorization|password|token|secret)["']?\s*[:=]?\s*)["']?[^\s"',;}]+''',
  caseSensitive: false,
);
final _key = RegExp(
  r'\b(?:sb_(?:publishable|secret)_|sk-|sk_live_|pk_live_)[A-Za-z0-9_-]{8,}',
);
final _phone = RegExp(r'\+?\d[\d \-]{7,}\d');
final _query = RegExp(r'(https?://[^\s?#]+)[?#][^\s]*');

/// Removes personal data and secrets from [text] (docs/security/
/// error-reporting.md §2): e-mails, ids, tokens and keys, phone-like digit
/// runs, URL query strings and fragments; truncates to [maxReportLength].
String scrubPii(String text) {
  var s = text;
  s = s.replaceAllMapped(_query, (m) => m[1]!);
  s = s.replaceAll(_jwt, '<secret>');
  s = s.replaceAll(_key, '<secret>');
  s = s.replaceAllMapped(_bearer, (m) => '${m[1]}<secret>');
  s = s.replaceAll(_email, '<email>');
  s = s.replaceAll(_uuid, '<id>');
  s = s.replaceAll(_phone, '<phone>');
  if (s.length > maxReportLength) s = s.substring(0, maxReportLength);
  return s;
}

/// Route without parameters: path segments that look like ids become `:id`.
String scrubRoute(String route) {
  final path = route.split(RegExp('[?#]')).first;
  return [
    for (final part in path.split('/'))
      if (_uuid.hasMatch(part) || RegExp(r'^[\w-]*\d[\w-]*$').hasMatch(part))
        ':id'
      else
        part,
  ].join('/');
}

/// Builds a scrubbed report.
ErrorReport scrubbedReport(
  Object error,
  StackTrace? stack, {
  String? route,
  bool fatal = false,
}) => ErrorReport(
  errorType: error.runtimeType.toString(),
  message: scrubPii(error.toString()),
  stackTrace: scrubPii((stack ?? StackTrace.empty).toString()),
  route: route == null ? null : scrubRoute(route),
  fatal: fatal,
);

/// Sends uncaught Flutter and platform errors to [reporter]. The previous
/// handlers still run (console output in debug).
void installErrorReporting(ErrorReporter reporter) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    unawaited(
      reporter.report(scrubbedReport(details.exception, details.stack)),
    );
    previous?.call(details);
  };
  final platform = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(reporter.report(scrubbedReport(error, stack, fatal: true)));
    return platform?.call(error, stack) ?? false;
  };
}
