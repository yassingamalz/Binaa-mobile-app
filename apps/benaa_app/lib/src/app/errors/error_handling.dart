/// Global error handling (BK-037, docs/12-architecture.md §6.5).
///
/// Programming errors are caught by [FlutterError.onError] (framework:
/// build, layout, paint, gestures) and [PlatformDispatcher.onError]
/// (uncaught async errors), logged without PII and passed to the
/// [CrashReporter] (no-op until D31). In release builds a widget that
/// fails to build shows [CalmErrorFallback] instead of the red error box;
/// child screens never show technical text (SITE §1).
library;

import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/states/benaa_state_view.dart';
import '../config/app_config.dart';
import '../logging/benaa_logger.dart';
import 'crash_reporter.dart';

/// Routes uncaught errors to the logger and the crash reporter.
class AppErrorHandler {
  AppErrorHandler({
    required this.logger,
    required this.reporter,
    required this.flavor,
  });

  final BenaaLogger logger;
  final CrashReporter reporter;
  final BenaaFlavor flavor;

  FlutterExceptionHandler? _previousFlutterHandler;
  ErrorCallback? _previousPlatformHandler;
  ErrorWidgetBuilder? _previousErrorWidgetBuilder;
  bool _installed = false;

  /// Installs the handlers. [replaceErrorWidget] defaults to release
  /// builds only, so debug builds and tests keep the detailed error box.
  void install({bool replaceErrorWidget = kReleaseMode}) {
    if (_installed) return;
    _installed = true;
    _previousFlutterHandler = FlutterError.onError;
    _previousPlatformHandler = PlatformDispatcher.instance.onError;
    _previousErrorWidgetBuilder = ErrorWidget.builder;

    FlutterError.onError = (details) {
      handleFlutterError(details);
      // Keeps the console dump in debug builds.
      if (kDebugMode) FlutterError.presentError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      handleError(error, stack, fatal: true);
      return true;
    };
    if (replaceErrorWidget) {
      ErrorWidget.builder = (_) => const CalmErrorFallback();
    }
  }

  /// Restores the handlers that were active before [install] (tests).
  void uninstall() {
    if (!_installed) return;
    FlutterError.onError = _previousFlutterHandler;
    PlatformDispatcher.instance.onError = _previousPlatformHandler;
    if (_previousErrorWidgetBuilder != null) {
      ErrorWidget.builder = _previousErrorWidgetBuilder!;
    }
    _installed = false;
  }

  /// Handles one framework error report.
  void handleFlutterError(FlutterErrorDetails details) {
    handleError(
      details.exception,
      details.stack,
      fatal: false,
      library: details.library,
    );
  }

  /// Logs [error] (type and stack only) and reports it.
  void handleError(
    Object error,
    StackTrace? stack, {
    required bool fatal,
    String? library,
  }) {
    final type = BenaaLogger.errorTypeOf(error);
    final safeLibrary = library?.replaceAll(' ', '_');
    logger.error(
      'app',
      'uncaught_error',
      error: error,
      stackTrace: stack,
      fields: {'fatal': fatal, 'library': safeLibrary, 'flavor': flavor},
    );
    reporter.report(
      ErrorReport(
        errorType: type,
        fatal: fatal,
        flavor: flavor,
        library: safeLibrary,
        stackTrace: stack,
      ),
    );
  }
}

/// Replacement for a widget that failed to build (release builds): a calm
/// picture-based error state, no technical text. Works even where no
/// localizations are available (shows the picture only).
class CalmErrorFallback extends StatelessWidget {
  const CalmErrorFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const BenaaStateView(
      state: BenaaScreenState.error,
      audience: BenaaStateAudience.child,
    );
  }
}
