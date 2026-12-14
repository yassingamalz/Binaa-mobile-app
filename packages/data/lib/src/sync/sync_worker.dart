import 'package:benaa_core_models/benaa_core_models.dart';

import '../outbox/outbox.dart';
import 'remote_result_api.dart';

/// Result of one [SyncWorker.runOnce] (counts only, no payloads).
final class SyncReport {
  const SyncReport({
    this.sent = 0,
    this.rejected = 0,
    this.failed = 0,
    this.remaining = 0,
    this.error,
  });

  /// Events the server confirmed in this run.
  final int sent;

  /// Events the server refused in this run.
  final int rejected;

  /// Events scheduled for a retry in this run.
  final int failed;

  /// Pending events left after the run (due or waiting for backoff).
  final int remaining;

  /// Category of the call failure that stopped the run, if any.
  final UploadErrorCategory? error;

  @override
  String toString() =>
      'SyncReport(sent: $sent, rejected: $rejected, failed: $failed, '
      'remaining: $remaining, error: ${error?.name})';
}

/// Drains the [Outbox] through a [RemoteResultApi] (docs/12 9.2 – 9.3;
/// FR-SY-02; NFR-OFF-03).
///
/// The app calls [runOnce] (or the named hooks) on app start, app to
/// foreground, connectivity regained, activity end and from a foreground
/// timer ([Outbox.nextDueAt]). This package has no platform plugin and no
/// timer of its own.
///
/// Safety: if the server stored a batch but the reply was lost, the events
/// stay pending and are sent again; the server ignores known `eventId`s
/// (NFR-OFF-04), so nothing is duplicated.
///
/// D40: on a shared tablet any specialist of the child may upload queued
/// events; each event keeps its own `recordedByUserId`. The worker sends
/// every pending event with whatever session the [RemoteResultApi] has.
///
/// Nothing is logged; the [SyncReport] holds counts and a category only.
class SyncWorker {
  SyncWorker({
    required this.outbox,
    required this.remote,
    this.batchSize = 200,
    this.maxBatchesPerRun = 20,
    this.keepQueuedReasons = const {'app_update_required'},
  }) : assert(batchSize > 0 && batchSize <= 500); // RPC limit: 500

  final Outbox outbox;
  final RemoteResultApi remote;

  /// Events per upload call (docs/12 9.2 suggests 200; RPC max 500).
  final int batchSize;

  /// Upper bound of calls per run, so one run never loops for long.
  final int maxBatchesPerRun;

  /// Rejection reasons that keep the event queued (retried with backoff)
  /// instead of marking it rejected: docs/12 9.4, an outdated app keeps its
  /// events until it is updated (NFR-REL-08).
  final Set<String> keepQueuedReasons;

  Future<SyncReport>? _running;

  /// True while a run is in progress.
  bool get isRunning => _running != null;

  /// Sends all due events, batch by batch, oldest first. Concurrent calls
  /// share the run in progress (single flight).
  Future<SyncReport> runOnce() {
    final current = _running;
    if (current != null) return current;
    final run = _run().whenComplete(() => _running = null);
    return _running = run;
  }

  /// Hook: app came to the foreground.
  Future<SyncReport> onAppForeground() => runOnce();

  /// Hook: network connectivity regained.
  Future<SyncReport> onConnectivityRestored() => runOnce();

  /// Hook: an activity ended (its events are in the outbox).
  Future<SyncReport> onActivityEnded() => runOnce();

  Future<SyncReport> _run() async {
    var sent = 0, rejected = 0, failed = 0;
    UploadErrorCategory? error;
    for (var i = 0; i < maxBatchesPerRun; i++) {
      final batch = await outbox.pending(limit: batchSize);
      if (batch.isEmpty) break;

      // Payloads were validated at enqueue; a row that no longer parses
      // (e.g. after a model change) is rejected locally, not retried.
      final events = <ResultEvent>[];
      final unreadable = <String>[];
      for (final entry in batch) {
        try {
          events.add(entry.toEvent());
        } on Object {
          unreadable.add(entry.eventId);
        }
      }
      await outbox.markRejected(unreadable, 'local_unreadable');
      rejected += unreadable.length;
      if (events.isEmpty) continue;

      final ids = [for (final e in events) e.eventId];
      final pendingAfter = await outbox.count() - ids.length;
      final UploadOutcome outcome;
      try {
        outcome = await remote.upload(events, pendingAfter: pendingAfter);
      } on Object catch (e) {
        // Never log the error: it could quote the request body.
        error = e is RemoteUploadException
            ? e.category
            : UploadErrorCategory.unknown;
        await outbox.markFailed(ids, error.name);
        failed += ids.length;
        break;
      }

      final stored = ids.where(outcome.stored.contains).toList();
      await outbox.markSent(stored);
      sent += stored.length;

      final byReason = <String, List<String>>{};
      for (final id in ids) {
        final reason = outcome.rejected[id];
        if (reason != null &&
            !outcome.stored.contains(id) &&
            !keepQueuedReasons.contains(reason)) {
          (byReason[reason] ??= []).add(id);
        }
      }
      for (final MapEntry(key: reason, value: rIds) in byReason.entries) {
        await outbox.markRejected(rIds, reason);
        rejected += rIds.length;
      }

      // Retryable, kept queued, or not mentioned in the reply at all.
      final retry = [
        for (final id in ids)
          if (!outcome.stored.contains(id) &&
              !byReason.values.any((l) => l.contains(id)))
            id,
      ];
      if (retry.isNotEmpty) {
        final byCode = <String, List<String>>{};
        for (final id in retry) {
          (byCode[outcome.rejected[id] ?? 'retryable'] ??= []).add(id);
        }
        for (final MapEntry(key: code, value: cIds) in byCode.entries) {
          await outbox.markFailed(cIds, code);
        }
        failed += retry.length;
        break; // let the backoff work before trying again
      }
    }
    return SyncReport(
      sent: sent,
      rejected: rejected,
      failed: failed,
      remaining: await outbox.count(),
      error: error,
    );
  }
}
