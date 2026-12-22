import 'dart:async';

import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

/// Timers the test fires by hand.
class FakeTimers {
  final List<FakeTimer> all = [];

  Timer create(Duration delay, void Function() callback) {
    final t = FakeTimer(delay, callback);
    all.add(t);
    return t;
  }

  List<FakeTimer> get active => [
    for (final t in all)
      if (t.isActive) t,
  ];

  /// Fires every active timer with [delay] (any delay when null).
  Future<void> fire([Duration? delay]) async {
    for (final t in active) {
      if (delay == null || t.delay == delay) t.fire();
    }
    await pumpEventQueue();
  }
}

class FakeTimer implements Timer {
  FakeTimer(this.delay, this._callback);

  final Duration delay;
  final void Function() _callback;
  bool _active = true;

  void fire() {
    if (!_active) return;
    _active = false;
    _callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

/// Integration: outbox (drift, in memory) + SyncWorker + SupabaseRemoteResultApi
/// over the fake RPC + SyncService triggers and status.
void main() {
  late LocalDatabase db;
  late FakeClock clock;
  late Outbox outbox;
  late FakeIngestRpc rpc;
  late FakeSessionTokens tokens;
  late SupabaseRemoteResultApi remote;
  late FakeTimers timers;
  late SyncService service;
  late List<SyncStatus> seen;

  setUp(() async {
    db = LocalDatabase(NativeDatabase.memory());
    clock = FakeClock();
    outbox = Outbox(db, now: clock.call, random: FixedRandom(0));
    rpc = FakeIngestRpc();
    tokens = FakeSessionTokens();
    remote = SupabaseRemoteResultApi(
      transport: rpc,
      tokens: tokens,
      device: DeviceIdentity(MemoryKeyStore()),
      description: const DeviceDescription(
        platform: 'android',
        appVersion: '0.1.0',
      ),
    );
    timers = FakeTimers();
    service = SyncService(
      outbox: outbox,
      remote: remote,
      now: clock.call,
      timer: timers.create,
    );
    seen = [];
    service.status.listen(seen.add);
  });
  tearDown(() async {
    await service.dispose();
    await db.close();
  });

  Future<void> enqueue(Iterable<int> ns) async {
    for (final n in ns) {
      await outbox.enqueue(trialEvent(n));
    }
    await pumpEventQueue();
  }

  test('app start sends what was queued and publishes the status', () async {
    await enqueue([1, 2, 3]);
    await service.start();
    await pumpEventQueue();
    expect(rpc.stored, hasLength(3));
    expect(service.current.pending, 0);
    expect(service.current.phase, SyncPhase.idle);
    expect(service.current.lastSentAt, clock.now.toUtc());
    expect(service.current.allSent, isTrue);
    expect(seen.map((s) => s.phase), contains(SyncPhase.syncing));
  });

  test('a new event is sent after the short delay', () async {
    await service.start();
    await enqueue([1]);
    expect(service.current.pending, 1);
    expect(rpc.stored, isEmpty);
    await timers.fire(service.newEventDelay);
    expect(rpc.stored.keys, [eventIdFor(1)]);
    expect(service.current.pending, 0);
  });

  test(
    'airplane mode: waits for network, the probe delivers all once back',
    () async {
      rpc.failWith = RpcFailure.offline;
      await enqueue([1, 2]);
      await service.start();
      expect(service.current.phase, SyncPhase.waitingForNetwork);
      expect(service.current.pending, 2);
      expect(service.current.lastError, UploadErrorCategory.offline);
      expect(timers.active.map((t) => t.delay), contains(service.offlineProbe));

      await enqueue([3]); // play continues offline
      await timers.fire(service.newEventDelay);
      expect(service.current.phase, SyncPhase.waitingForNetwork);

      rpc.failWith = null; // back online; probe ignores the backoff
      await timers.fire(service.offlineProbe);
      expect(rpc.stored, hasLength(3));
      expect(service.current.pending, 0);
      expect(service.current.phase, SyncPhase.idle);
      expect(service.current.lastError, isNull);
    },
  );

  test('expired session: stops, waits for sign-in, then sends', () async {
    tokens.token = 'expired';
    tokens.refreshTo = null;
    await enqueue([1]);
    await service.start();
    expect(service.current.phase, SyncPhase.waitingForSignIn);
    expect(
      timers.active,
      isEmpty,
      reason: 'no automatic retry without sign-in',
    );

    // New events and resume do not call the server meanwhile.
    final before = rpc.calls.length;
    await enqueue([2]);
    await service.onAppForeground();
    await timers.fire();
    expect(rpc.calls.length, before);

    tokens.token = 'token-1';
    await service.onSignedIn();
    expect(rpc.stored, hasLength(2));
    expect(service.current.phase, SyncPhase.idle);
    expect(service.current.pending, 0);
  });

  test('lost reply: resend does not duplicate on the server', () async {
    rpc.loseNextReply = true;
    await enqueue([1, 2]);
    await service.start();
    expect(rpc.stored, hasLength(2)); // stored, reply lost
    expect(service.current.pending, 2);
    expect(service.current.phase, SyncPhase.waitingForNetwork);

    await timers.fire(service.offlineProbe);
    expect(rpc.stored, hasLength(2));
    expect(service.current.pending, 0);
  });

  test('server error: retries after the backoff', () async {
    rpc.statusOverride = 503;
    await enqueue([1]);
    await service.start();
    expect(service.current.phase, SyncPhase.retrying);
    expect(timers.active, hasLength(1));
    expect(timers.active.single.delay, const Duration(seconds: 5));

    rpc.statusOverride = null;
    clock.advance(const Duration(seconds: 5));
    await timers.fire();
    expect(service.current.pending, 0);
  });

  test('rejected events are counted, not retried', () async {
    rpc.rejectWhen = (e) => e['eventId'] == eventIdFor(2) ? 'not_linked' : null;
    await enqueue([1, 2]);
    await service.start();
    expect(service.current.pending, 0);
    expect(service.current.rejected, 1);
  });

  test('background stops timers; foreground sends again', () async {
    await service.start();
    service.onAppBackground();
    await enqueue([1]);
    expect(timers.active, isEmpty);
    await service.onAppForeground();
    expect(rpc.stored, hasLength(1));
  });

  test('syncNow ignores the backoff (manual "sync now")', () async {
    rpc.statusOverride = 500;
    await enqueue([1]);
    await service.start();
    rpc.statusOverride = null;
    final report = await service.syncNow();
    expect(report?.sent, 1);
  });

  test('purgeAll deletes the outbox and resets the status', () async {
    rpc.failWith = RpcFailure.offline;
    await enqueue([1, 2]);
    await service.start();
    expect(service.current.pending, 2);
    final n = await service.purgeAll();
    expect(n, 2);
    expect(await outbox.count(), 0);
    expect(service.current.pending, 0);
    expect(service.current.phase, SyncPhase.idle);
    expect(timers.active, isEmpty);
    expect(remote.isRegistered, isFalse);
  });

  test('purgeAll(keepPending) keeps the queue (shared tablet)', () async {
    await enqueue([1]);
    await service.start(); // 1 sent
    rpc.failWith = RpcFailure.offline;
    await enqueue([2]);
    await timers.fire(service.newEventDelay);
    final n = await service.purgeAll(keepPending: true);
    expect(n, 1);
    expect(await outbox.count(), 1);
    expect(service.current.pending, 1);
  });

  test(
    'without a backend: local only, counts still shown, nothing sent',
    () async {
      final local = SyncService(outbox: outbox, timer: timers.create);
      addTearDown(local.dispose);
      await enqueue([1]);
      await local.start();
      expect(local.canSync, isFalse);
      expect(local.current.phase, SyncPhase.localOnly);
      expect(local.current.pending, 1);
      expect(await local.syncNow(), isNull);
    },
  );
}
