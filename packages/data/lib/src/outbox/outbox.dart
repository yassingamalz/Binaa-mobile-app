import 'dart:convert';
import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:drift/drift.dart';

import '../db/local_database.dart';
import 'backoff.dart';

/// Delivery state of an outbox row.
enum OutboxStatus {
  /// Waiting to be sent (maybe after a backoff delay).
  pending,

  /// Stored by the server (accepted or already known).
  sent,

  /// Refused by the server for a reason that a retry cannot fix (e.g.
  /// `not_linked`). Kept on the device, not retried (docs/12 9.2,
  /// NFR-OFF-11).
  rejected;

  /// Value of the `status` column.
  String get wire => name;
}

/// Where the app's result emitter writes (the app adapts its `ResultSink`
/// to this, docs/12 8.2).
abstract interface class OutboxResultStore {
  /// Stores [event] for later upload. Returns false if an event with the
  /// same `eventId` is already in the outbox (no-op, idempotent).
  Future<bool> enqueue(ResultEvent event);
}

/// A queued event as read back for upload.
final class OutboxEntry {
  const OutboxEntry({
    required this.eventId,
    required this.payload,
    required this.attempts,
  });

  final String eventId;

  /// The stored JSON object (`ResultEvent.toJson()` at enqueue time).
  final Map<String, Object?> payload;

  /// Failed attempts so far.
  final int attempts;

  /// Parses the payload back into a [ResultEvent].
  ResultEvent toEvent() => ResultEvent.fromJson(payload);
}

/// Append-only outbox of result events (BK-050; docs/12 9.2;
/// NFR-OFF-02 – 05).
///
/// - [enqueue] is idempotent on `eventId`: a second enqueue is a no-op and
///   never changes the stored payload.
/// - The payload is never edited; only delivery columns change.
/// - Nothing here logs; error columns hold category codes only.
class Outbox implements OutboxResultStore {
  Outbox(
    this._db, {
    DateTime Function()? now,
    Random? random,
    this.backoff = const Backoff(),
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random();

  final LocalDatabase _db;
  final DateTime Function() _now;
  final Random _random;
  final Backoff backoff;

  int get _nowMs => _now().toUtc().millisecondsSinceEpoch;

  $OutboxEventsTable get _t => _db.outboxEvents;

  /// Stores [event] with `queuedOffline: true` (the event went through the
  /// outbox before sending, core_models `ResultEvent.queuedOffline`).
  ///
  /// [Assumption – pending BK-050 review] every event is queued first, so
  /// `queuedOffline` is always true; see packages/data/README.md.
  @override
  Future<bool> enqueue(ResultEvent event) async {
    final json = event.copyWith(queuedOffline: true).toJson();
    final row = await _db
        .into(_t)
        .insertReturningOrNull(
          OutboxEventsCompanion.insert(
            eventId: event.eventId,
            childRef: event.childRef,
            payload: jsonEncode(json),
            createdAtMs: _nowMs,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    // Null when the eventId was already queued (ignored, row unchanged).
    return row != null;
  }

  /// Up to [limit] pending events that are due now, oldest first.
  Future<List<OutboxEntry>> pending({int limit = 100}) async {
    final now = _nowMs;
    final rows =
        await (_db.select(_t)
              ..where(
                (r) =>
                    r.status.equals(OutboxStatus.pending.wire) &
                    (r.nextAttemptAtMs.isNull() |
                        r.nextAttemptAtMs.isSmallerOrEqualValue(now)),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.seq)])
              ..limit(limit))
            .get();
    return [
      for (final r in rows)
        OutboxEntry(
          eventId: r.eventId,
          payload: (jsonDecode(r.payload) as Map).cast<String, Object?>(),
          attempts: r.attempts,
        ),
    ];
  }

  /// Marks [eventIds] as stored by the server (accepted or duplicate).
  Future<void> markSent(Iterable<String> eventIds) async {
    final ids = eventIds.toList();
    if (ids.isEmpty) return;
    await (_db.update(_t)..where((r) => r.eventId.isIn(ids))).write(
      OutboxEventsCompanion(
        status: Value(OutboxStatus.sent.wire),
        sentAtMs: Value(_nowMs),
        nextAttemptAtMs: const Value(null),
      ),
    );
  }

  /// Records a failed attempt for [eventIds] and schedules the next one
  /// with exponential backoff and jitter. [category] is a short code
  /// (e.g. `offline`, `server`), never a message or payload.
  Future<void> markFailed(Iterable<String> eventIds, String category) async {
    final ids = eventIds.toList();
    if (ids.isEmpty) return;
    final code = sanitizeCode(category);
    await _db.transaction(() async {
      final rows = await (_db.select(
        _t,
      )..where((r) => r.eventId.isIn(ids))).get();
      for (final r in rows) {
        if (r.status != OutboxStatus.pending.wire) continue;
        final attempts = r.attempts + 1;
        final next =
            _nowMs + backoff.delayFor(attempts, _random).inMilliseconds;
        await (_db.update(_t)..where((x) => x.seq.equals(r.seq))).write(
          OutboxEventsCompanion(
            attempts: Value(attempts),
            lastError: Value(code),
            nextAttemptAtMs: Value(next),
          ),
        );
      }
    });
  }

  /// Marks [eventIds] as rejected by the server with [reason] (a server
  /// reason code such as `not_linked`). Rejected rows are kept and not
  /// retried.
  Future<void> markRejected(Iterable<String> eventIds, String reason) async {
    final ids = eventIds.toList();
    if (ids.isEmpty) return;
    await (_db.update(_t)..where(
          (r) =>
              r.eventId.isIn(ids) & r.status.equals(OutboxStatus.pending.wire),
        ))
        .write(
          OutboxEventsCompanion(
            status: Value(OutboxStatus.rejected.wire),
            lastError: Value(sanitizeCode(reason)),
            nextAttemptAtMs: const Value(null),
          ),
        );
  }

  /// Events of [childRef] queued at or after [since], oldest first,
  /// whatever their delivery state (read-only). For on-device views such
  /// as the "played today" check of the skill worlds (BK-064); sent rows
  /// stay readable until [purgeSent] removes them.
  Future<List<ResultEvent>> eventsSince(String childRef, DateTime since) async {
    final sinceMs = since.toUtc().millisecondsSinceEpoch;
    final rows =
        await (_db.select(_t)
              ..where(
                (r) =>
                    r.childRef.equals(childRef) &
                    r.createdAtMs.isBiggerOrEqualValue(sinceMs),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.seq)]))
            .get();
    return [
      for (final r in rows)
        ResultEvent.fromJson(
          (jsonDecode(r.payload) as Map).cast<String, Object?>(),
        ),
    ];
  }

  /// Number of rows with [status] (default: pending, due or not).
  Future<int> count({OutboxStatus status = OutboxStatus.pending}) async {
    final c = _t.seq.count();
    final q = _db.selectOnly(_t)
      ..addColumns([c])
      ..where(_t.status.equals(status.wire));
    return (await q.getSingle()).read(c) ?? 0;
  }

  /// Earliest time a pending event becomes due, or null if none is
  /// pending. Lets the app schedule its next `SyncWorker.runOnce()`.
  Future<DateTime?> nextDueAt() async {
    final m = _t.nextAttemptAtMs.min();
    final anyNull = _t.seq.count(filter: _t.nextAttemptAtMs.isNull());
    final q = _db.selectOnly(_t)
      ..addColumns([m, anyNull])
      ..where(_t.status.equals(OutboxStatus.pending.wire));
    final row = await q.getSingle();
    if ((row.read(anyNull) ?? 0) > 0) return _now().toUtc();
    final ms = row.read(m);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// Deletes sent rows confirmed more than [olderThan] ago (retention
  /// window, docs/12 9.2). Pending and rejected rows are never purged here.
  /// Returns the number of deleted rows.
  Future<int> purgeSent({Duration olderThan = const Duration(days: 7)}) {
    final cutoff = _nowMs - olderThan.inMilliseconds;
    return (_db.delete(_t)..where(
          (r) =>
              r.status.equals(OutboxStatus.sent.wire) &
              r.sentAtMs.isSmallerThanValue(cutoff),
        ))
        .go();
  }

  /// When the server last confirmed an event (latest `sent_at`), or null
  /// if no sent row is kept (none yet, or purged after the retention
  /// window). Sync status for BK-051.
  Future<DateTime?> lastSentAt() async {
    final m = _t.sentAtMs.max();
    final q = _db.selectOnly(_t)
      ..addColumns([m])
      ..where(_t.status.equals(OutboxStatus.sent.wire));
    final ms = (await q.getSingle()).read(m);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// Makes pending rows whose last failure was [category] due now (e.g.
  /// `offline` when the network may be back), so a retry does not wait for
  /// a long backoff. Attempts are kept. Returns the number of rows.
  Future<int> makeDueNow(String category) =>
      (_db.update(_t)..where(
            (r) =>
                r.status.equals(OutboxStatus.pending.wire) &
                r.lastError.equals(sanitizeCode(category)) &
                r.nextAttemptAtMs.isNotNull(),
          ))
          .write(const OutboxEventsCompanion(nextAttemptAtMs: Value(null)));

  /// Emits after every write to the outbox ([inserts] only: after new
  /// events only). For the sync status and the "new event" trigger.
  Stream<void> changes({bool inserts = false}) => _db
      .tableUpdates(
        TableUpdateQuery.onTable(
          _t,
          limitUpdateKind: inserts ? UpdateKind.insert : null,
        ),
      )
      .map((_) {});

  /// Deletes every row of the outbox, pending ones included (sign-out
  /// purge, FR-ID-10, NFR-OFF-10). With [keepPending] only sent and
  /// rejected rows go (e.g. a shared center tablet, D40, where a colleague
  /// may still upload the queue). Returns the number of deleted rows.
  ///
  /// The caller warns the user first when pending rows exist (FR-ID-10).
  Future<int> purgeAll({bool keepPending = false}) {
    final q = _db.delete(_t);
    if (keepPending) {
      q.where((r) => r.status.equals(OutboxStatus.pending.wire).not());
    }
    return q.go();
  }

  /// Keeps only `[a-z0-9_]`, max 40 characters, so no message text, ID or
  /// payload can end up in the error column.
  static String sanitizeCode(String code) {
    final c = code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (c.isEmpty) return 'unknown';
    return c.length > 40 ? c.substring(0, 40) : c;
  }
}
