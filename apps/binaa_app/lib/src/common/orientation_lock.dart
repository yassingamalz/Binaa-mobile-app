import 'package:flutter/services.dart';

/// Screen orientation requests of the app screens (D53).
///
/// Screens that need an orientation (splash and welcome on phones:
/// portrait; child mode: landscape) [request] it when they appear and
/// [release] it when they go away. The latest request that is still held
/// applies; when none is left the orientation is free.
///
/// A plain "set on show, reset on dispose" is not enough: when one screen
/// replaces another, the new screen starts before the old one is
/// disposed, and the old reset would undo the new lock.
abstract final class OrientationLock {
  static final List<(Object, List<DeviceOrientation>)> _requests = [];

  /// Portrait only (phones outside child mode, D53).
  static const List<DeviceOrientation> portrait = [
    DeviceOrientation.portraitUp,
  ];

  /// Landscape only (child mode, D8).
  static const List<DeviceOrientation> landscape = [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  /// Asks for [orientations]; returns the handle to [release].
  static Object request(List<DeviceOrientation> orientations) {
    final handle = Object();
    _requests.add((handle, orientations));
    SystemChrome.setPreferredOrientations(orientations);
    return handle;
  }

  /// Gives back the request [handle]: the latest remaining request applies
  /// again, or the free setting.
  static void release(Object handle) {
    final index = _requests.indexWhere((r) => identical(r.$1, handle));
    if (index < 0) return;
    final wasLatest = index == _requests.length - 1;
    _requests.removeAt(index);
    if (!wasLatest) return;
    SystemChrome.setPreferredOrientations(
      _requests.isEmpty ? const [] : _requests.last.$2,
    );
  }
}
