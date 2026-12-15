import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// App foreground signal for `SyncWorker.attach` (BK-110): `true` when the
/// app comes to the foreground, `false` when it leaves it.
abstract interface class ForegroundSource {
  /// Changes of the foreground state.
  Stream<bool> watch();

  /// Stops listening.
  void dispose();
}

/// [ForegroundSource] on Flutter's [AppLifecycleListener].
class AppLifecycleForegroundSource implements ForegroundSource {
  /// Creates the source. Needs an initialised [WidgetsBinding].
  AppLifecycleForegroundSource() {
    _listener = AppLifecycleListener(
      onResume: () => _controller.add(true),
      onPause: () => _controller.add(false),
    );
  }

  final StreamController<bool> _controller = StreamController.broadcast();
  late final AppLifecycleListener _listener;

  @override
  Stream<bool> watch() => _controller.stream;

  @override
  void dispose() {
    _listener.dispose();
    unawaited(_controller.close());
  }
}
