import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Online / offline signal for `SyncWorker.attach` (BK-110). `true` means
/// a network interface is up; the worker still treats a failed call as
/// offline, so this is only a hint to try again.
abstract interface class ConnectivitySource {
  /// Current state first, then every change.
  Stream<bool> watch();
}

/// [ConnectivitySource] on `connectivity_plus`.
class ConnectivityPlusSource implements ConnectivitySource {
  /// Creates the source. [connectivity] is replaceable for tests.
  ConnectivityPlusSource({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// Whether [results] contain any usable connection.
  static bool isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Stream<bool> watch() async* {
    try {
      yield isOnline(await _connectivity.checkConnectivity());
    } on Object {
      // Unknown: let the first change decide (the worker treats unknown as
      // online and a failed call as a retry).
    }
    yield* _connectivity.onConnectivityChanged.map(isOnline).distinct();
  }
}

/// Always offline: used when the build has no backend, so the worker
/// never tries to send (and never logs failures).
class OfflineConnectivitySource implements ConnectivitySource {
  /// Creates the source.
  const OfflineConnectivitySource();

  @override
  Stream<bool> watch() => Stream.value(false);
}
