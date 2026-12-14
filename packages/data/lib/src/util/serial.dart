import 'dart:async';

/// Runs async tasks one after another (a simple async mutex).
final class Serial {
  Future<void> _tail = Future<void>.value();

  /// Runs [task] after every task queued before it has finished.
  Future<T> run<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
