import 'dart:async';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';

import '../app/logging/benaa_logger.dart';

/// Where [SyncResultSink] queues events: `SyncWorker.record` in the app
/// (BK-110, docs/12-architecture.md §5.2). A function so tests and the
/// worker's asynchronous start-up stay out of the engine's way.
typedef RecordResult = Future<bool> Function(ResultEvent event);

/// The app's [ResultSink]: every event of the activity runner goes to
/// `SyncWorker.record` (the encrypted outbox), which also starts a sync at
/// the end of an activity.
///
/// Child mode never sees a sync or storage error (FR-CM-18): [write]
/// never throws. If the local write fails (e.g. the store is still
/// opening and its opening failed), the event is kept in memory, the error
/// type is logged (no event content, NFR-PRIV-04), and the event is
/// written again before the next one and on [retryHeld].
class SyncResultSink implements ResultSink {
  /// Creates the sink. [record] resolves the worker lazily (it opens the
  /// encrypted store asynchronously after start-up).
  SyncResultSink({required this._record, required this._logger});

  final Future<RecordResult> _record;
  final BenaaLogger _logger;
  final List<ResultEvent> _held = [];
  Future<void> _tail = Future.value();

  /// Events waiting in memory after a failed local write.
  int get heldCount => _held.length;

  @override
  Future<void> write(ResultEvent event) => _serial(() async {
    _held.add(event);
    await _flush();
  });

  /// Writes the held events again (e.g. when the app returns to the
  /// foreground).
  Future<void> retryHeld() => _serial(_flush);

  Future<void> _serial(Future<void> Function() task) {
    final next = _tail.then((_) => task());
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _flush() async {
    while (_held.isNotEmpty) {
      final event = _held.first;
      try {
        final record = await _record;
        await record(event);
      } on Object catch (error) {
        _logger.error(
          'sync',
          'result_write_failed',
          error: error,
          fields: {'count': _held.length},
        );
        return; // keep the event; never throw into the play loop
      }
      _held.removeAt(0);
    }
  }
}
