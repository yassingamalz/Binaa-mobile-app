import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:clock/clock.dart';

import '../cache/cache_models.dart';
import '../remote/remote_api.dart';
import '../store/local_store.dart';
import '../util/ids.dart';
import '../util/serial.dart';

/// Delivery state of a queued event.
enum OutboxStatus {
  /// Waiting to be sent.
  pending,

  /// Stored by the server (`accepted` or `duplicate`).
  synced,

  /// Refused by the server with a reason; kept, not retried automatically
  /// (docs/12 9.2, NFR-OFF-11).
  rejected,
}

/// A queued result event with its delivery state.
final class OutboxEntry {
  const OutboxEntry._({
    required this.eventId,
    required this.seq,
    required this.event,
    required this.childRef,
    required this.enqueuedAt,
    required this.enqueuedOffline,
    required this.status,
    required this.attempts,
    this.reason,
    this.syncedAt,
  });

  /// Idempotency key (UUID from the engine).
  final String eventId;

  /// Queue order (oldest first).
  final int seq;

  /// The event exactly as queued (wire format, never changed:
  /// NFR-OFF-05).
  final Map<String, Object?> event;

  /// Pseudonymous child reference (for purging and status per child).
  final String childRef;

  /// Device time when the event was queued.
  final DateTime enqueuedAt;

  /// Whether the device was offline when the event was queued.
  final bool enqueuedOffline;

  /// Delivery state.
  final OutboxStatus status;

  /// Number of failed send attempts.
  final int attempts;

  /// Rejection reason code.
  final String? reason;

  /// When the server confirmed it.
  final DateTime? syncedAt;

  /// The event as sent: unchanged, except `queuedOffline` is true when the
  /// event waited in the queue (offline at queueing, or a failed attempt).
  Map<String, Object?> toWire() => {
    ...event,
    'queuedOffline':
        event['queuedOffline'] == true || enqueuedOffline || attempts > 0,
  };
}

/// Counts for the sync indicator (FR-SY-04, NFR-OFF-08).
final class OutboxCounts {
  /// Creates the counts.
  const OutboxCounts({
    required this.pending,
    required this.rejected,
    required this.pendingCommands,
  });

  /// Events waiting to be sent.
  final int pending;

  /// Events the server refused.
  final int rejected;

  /// Setting changes waiting to be sent.
  final int pendingCommands;
}

/// A queued setting change (docs/12 9.1 "command records").
final class OutboxCommand {
  const OutboxCommand._({
    required this.id,
    required this.seq,
    required this.childId,
    required this.field,
    required this.value,
    required this.createdAt,
    required this.attempts,
  });

  factory OutboxCommand._fromRecord(String id, StoreRecord r) =>
      OutboxCommand._(
        id: id,
        seq: (r['seq']! as num).toInt(),
        childId: r['child_id']! as String,
        field: ComfortField.fromColumn(r['column']! as String),
        value: r['value']!,
        createdAt: DateTime.parse(r['created_at']! as String),
        attempts: (r['attempts']! as num).toInt(),
      );

  /// Command ID.
  final String id;

  /// Queue order.
  final int seq;

  /// The child.
  final String childId;

  /// Comfort field changed.
  final ComfortField field;

  /// New value.
  final Object value;

  /// Device time of the change.
  final DateTime createdAt;

  /// Failed send attempts.
  final int attempts;
}

/// Append-only, persistent queue of result events and setting changes
/// (FR-SY-02, NFR-OFF-02, -04, -05).
///
/// Events are written to the [LocalStore] before anything is sent, so a
/// kill or restart loses nothing. An event record is written once and
/// never changed; its delivery state lives in a separate record. Adding an
/// `eventId` twice is a no-op, so a retried `add` cannot duplicate.
final class Outbox {
  /// Creates the outbox on [store].
  Outbox(this._store, {Clock? clock}) : _clockOverride = clock;

  final LocalStore _store;
  final Clock? _clockOverride;
  Clock get _clock => _clockOverride ?? clock;
  final Serial _serial = Serial();

  static const _events = 'outbox_events';
  static const _state = 'outbox_state';
  static const _commands = 'outbox_commands';
  static const _meta = 'outbox_meta';

  Future<int> _nextSeq(List<StoreOp> ops) async {
    final meta = await _store.get(_meta, 'seq');
    final next = ((meta?['next'] as num?) ?? 0).toInt();
    ops.add(StoreOp.put(_meta, 'seq', {'next': next + 1}));
    return next;
  }

  /// Queues [event]. Returns false if its `eventId` is already queued.
  ///
  /// [recordedByUserId] is the signed-in adult (D40: the recorder stays on
  /// each event). It is added only when the event has none, so that a later
  /// upload by another specialist of the child keeps the real recorder.
  Future<bool> add(
    ResultEvent event, {
    String? recordedByUserId,
    bool enqueuedOffline = false,
  }) => _serial.run(() async {
    if (await _store.get(_events, event.eventId) != null) return false;
    final json = event.toJson();
    if (json['recordedByUserId'] == null && recordedByUserId != null) {
      json['recordedByUserId'] = recordedByUserId;
      ResultEvent.fromJson(json); // validates the UUID
    }
    final ops = <StoreOp>[];
    final seq = await _nextSeq(ops);
    ops
      ..add(
        StoreOp.put(_events, event.eventId, {
          'seq': seq,
          'event': json,
          'child_ref': event.childRef,
          'enqueued_at': _clock.now().toUtc().toIso8601String(),
          'enqueued_offline': enqueuedOffline,
        }),
      )
      ..add(
        StoreOp.put(_state, event.eventId, {
          'status': OutboxStatus.pending.name,
          'attempts': 0,
        }),
      );
    await _store.write(ops);
    return true;
  });

  OutboxEntry _entry(String id, StoreRecord e, StoreRecord? s) {
    final state = s ?? const {'status': 'pending', 'attempts': 0};
    final synced = state['synced_at'] as String?;
    return OutboxEntry._(
      eventId: id,
      seq: (e['seq']! as num).toInt(),
      event: Map.unmodifiable((e['event']! as Map).cast<String, Object?>()),
      childRef: e['child_ref']! as String,
      enqueuedAt: DateTime.parse(e['enqueued_at']! as String),
      enqueuedOffline: e['enqueued_offline'] == true,
      status: OutboxStatus.values.byName(state['status']! as String),
      attempts: (state['attempts']! as num).toInt(),
      reason: state['reason'] as String?,
      syncedAt: synced == null ? null : DateTime.parse(synced),
    );
  }

  /// All entries, oldest first.
  Future<List<OutboxEntry>> entries() => _serial.run(() async {
    final events = await _store.getAll(_events);
    final states = await _store.getAll(_state);
    return [
      for (final e in events.entries) _entry(e.key, e.value, states[e.key]),
    ]..sort((a, b) => a.seq.compareTo(b.seq));
  });

  /// Pending entries, oldest first, at most [limit].
  Future<List<OutboxEntry>> pending({int? limit}) async {
    final all = [
      for (final e in await entries())
        if (e.status == OutboxStatus.pending) e,
    ];
    return limit == null || all.length <= limit ? all : all.sublist(0, limit);
  }

  /// Counts for the indicator.
  Future<OutboxCounts> counts() async {
    final all = await entries();
    final commands = await _store.getAll(_commands);
    return OutboxCounts(
      pending: all.where((e) => e.status == OutboxStatus.pending).length,
      rejected: all.where((e) => e.status == OutboxStatus.rejected).length,
      pendingCommands: commands.length,
    );
  }

  /// Applies the server reply for a sent batch. `accepted` and `duplicate`
  /// both mean stored (idempotent ingestion). A rejection with
  /// [retryableReasons] keeps the event pending. Events missing from the
  /// reply stay pending.
  Future<void> applyIngest(
    IngestResponse response, {
    Set<String> retryableReasons = const {},
  }) => _serial.run(() async {
    final now = _clock.now().toUtc().toIso8601String();
    final ops = <StoreOp>[];
    for (final r in response.results) {
      final state = await _store.get(_state, r.eventId);
      if (state == null) continue; // not ours (should not happen)
      final attempts = (state['attempts']! as num).toInt();
      switch (r.status) {
        case IngestStatus.accepted || IngestStatus.duplicate:
          ops.add(
            StoreOp.put(_state, r.eventId, {
              'status': OutboxStatus.synced.name,
              'attempts': attempts,
              'synced_at': now,
            }),
          );
        case IngestStatus.rejected:
          final retry = retryableReasons.contains(r.reason);
          ops.add(
            StoreOp.put(_state, r.eventId, {
              'status': retry
                  ? OutboxStatus.pending.name
                  : OutboxStatus.rejected.name,
              'attempts': attempts + 1,
              'reason': r.reason,
            }),
          );
      }
    }
    if (ops.isNotEmpty) await _store.write(ops);
  });

  /// Counts one failed attempt (no reply) for [eventIds].
  Future<void> recordFailedAttempt(Iterable<String> eventIds) =>
      _serial.run(() async {
        final ops = <StoreOp>[];
        for (final id in eventIds) {
          final state = await _store.get(_state, id);
          if (state == null) continue;
          ops.add(
            StoreOp.put(_state, id, {
              ...state,
              'attempts': (state['attempts']! as num).toInt() + 1,
            }),
          );
        }
        if (ops.isNotEmpty) await _store.write(ops);
      });

  /// Puts rejected events (optionally only those with [reason]) back in
  /// the queue, e.g. after consent was given ("send again" for staff).
  Future<int> retryRejected({String? reason}) => _serial.run(() async {
    final states = await _store.getAll(_state);
    final ops = <StoreOp>[
      for (final s in states.entries)
        if (s.value['status'] == OutboxStatus.rejected.name &&
            (reason == null || s.value['reason'] == reason))
          StoreOp.put(_state, s.key, {
            'status': OutboxStatus.pending.name,
            'attempts': s.value['attempts'],
          }),
    ];
    if (ops.isNotEmpty) await _store.write(ops);
    return ops.length;
  });

  /// Deletes events the server confirmed more than [retention] ago
  /// (docs/12 9.2). Pending and rejected events are never deleted here.
  Future<int> purgeSynced(Duration retention) => _serial.run(() async {
    final cutoff = _clock.now().toUtc().subtract(retention);
    final states = await _store.getAll(_state);
    final ops = <StoreOp>[];
    for (final s in states.entries) {
      final at = s.value['synced_at'] as String?;
      if (s.value['status'] == OutboxStatus.synced.name &&
          at != null &&
          DateTime.parse(at).isBefore(cutoff)) {
        ops
          ..add(StoreOp.delete(_events, s.key))
          ..add(StoreOp.delete(_state, s.key));
      }
    }
    if (ops.isNotEmpty) await _store.write(ops);
    return ops.length ~/ 2;
  });

  /// Queues a comfort-setting change for [childId].
  Future<OutboxCommand> addComfortChange(
    String childId,
    ComfortField field,
    Object value,
  ) => _serial.run(() async {
    field.validate(value);
    final ops = <StoreOp>[];
    final seq = await _nextSeq(ops);
    final id = uuidV4();
    final record = <String, Object?>{
      'seq': seq,
      'child_id': childId,
      'column': field.column,
      'value': value,
      'created_at': _clock.now().toUtc().toIso8601String(),
      'attempts': 0,
    };
    ops.add(StoreOp.put(_commands, id, record));
    await _store.write(ops);
    return OutboxCommand._fromRecord(id, record);
  });

  /// Queued setting changes, oldest first (optionally for one child).
  Future<List<OutboxCommand>> commands({String? childId}) =>
      _serial.run(() async {
        final all = await _store.getAll(_commands);
        return [
          for (final c in all.entries)
            if (childId == null || c.value['child_id'] == childId)
              OutboxCommand._fromRecord(c.key, c.value),
        ]..sort((a, b) => a.seq.compareTo(b.seq));
      });

  /// Removes a command once the server answered it.
  Future<void> completeCommand(String id) =>
      _serial.run(() => _store.write([StoreOp.delete(_commands, id)]));

  /// Counts one failed attempt for a command.
  Future<void> recordCommandAttempt(String id) => _serial.run(() async {
    final c = await _store.get(_commands, id);
    if (c == null) return;
    await _store.write([
      StoreOp.put(_commands, id, {
        ...c,
        'attempts': (c['attempts']! as num).toInt() + 1,
      }),
    ]);
  });

  /// Drops queued setting changes of a child removed from the device.
  /// Result events of the child stay queued (docs/12 9.4).
  Future<void> dropCommandsFor(String childId) => _serial.run(() async {
    final all = await _store.getAll(_commands);
    final ops = [
      for (final c in all.entries)
        if (c.value['child_id'] == childId) StoreOp.delete(_commands, c.key),
    ];
    if (ops.isNotEmpty) await _store.write(ops);
  });
}
