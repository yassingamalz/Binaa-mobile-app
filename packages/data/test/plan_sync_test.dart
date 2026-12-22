import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:test/test.dart';

import 'support/plan_fixtures.dart';

void main() {
  late LocalDatabase db;
  late ChildPlanStore store;
  late FakeRemotePlanApi remote;
  late PlanSync sync;

  setUp(() {
    db = inMemoryDatabase();
    store = ChildPlanStore(LocalCache(db));
    remote = FakeRemotePlanApi()..server[planChild] = planSnapshot();
    sync = PlanSync(store: store, remote: remote);
  });

  tearDown(() => db.close());

  test('refresh pulls, caches and returns the server snapshot', () async {
    expect(await sync.cached(planChild), isNull);
    final out = await sync.refresh(planChild);
    expect(out.status, PlanRefreshStatus.updated);
    expect(out.error, isNull);
    expect(out.snapshot, planSnapshot());
    expect(await sync.cached(planChild), planSnapshot());
  });

  test('offline refresh returns the cache with the error category', () async {
    await sync.refresh(planChild);
    remote.failWith = PlanErrorCategory.offline;
    final out = await sync.refresh(planChild);
    expect(out.status, PlanRefreshStatus.failed);
    expect(out.error, PlanErrorCategory.offline);
    expect(out.snapshot, planSnapshot());
  });

  test('offline with nothing cached returns no snapshot', () async {
    remote.failWith = PlanErrorCategory.offline;
    final out = await sync.refresh(planChild);
    expect(out.status, PlanRefreshStatus.failed);
    expect(out.snapshot, isNull);
  });

  test('auth failure keeps the cache', () async {
    await sync.refresh(planChild);
    remote.failWith = PlanErrorCategory.auth;
    final out = await sync.refresh(planChild);
    expect(out.error, PlanErrorCategory.auth);
    expect(out.snapshot, isNotNull);
  });

  test('no backend: cached snapshot, status noBackend', () async {
    await store.save(planSnapshot());
    final local = PlanSync(store: store);
    expect(local.hasBackend, isFalse);
    final out = await local.refresh(planChild);
    expect(out.status, PlanRefreshStatus.noBackend);
    expect(out.snapshot, planSnapshot());
  });

  test('no backend: setComfort keeps the edit locally', () async {
    final local = PlanSync(store: store);
    final s = await local.setComfort(
      planChild,
      const PlanComfortSettings(soundOn: false),
    );
    expect(s.comfort.soundOn, isFalse);
    expect((await local.cached(planChild))!.comfort.soundOn, isFalse);
    expect(await store.pendingComfort(planChild), isNotNull);
  });

  test('setComfort online: server reply stored, nothing pending', () async {
    final first = (await sync.refresh(planChild)).snapshot!;
    final s = await sync.setComfort(
      planChild,
      first.comfort.copyWith(soundVolume: 30),
    );
    expect(s.comfort.soundVolume, 30);
    expect(s.comfort.rowVersion, 2);
    expect(remote.lastComfort!.rowVersion, 1);
    expect(await store.pendingComfort(planChild), isNull);
    expect((await sync.cached(planChild))!.comfort.rowVersion, 2);
    expect(remote.server[planChild]!.comfort.soundVolume, 30);
  });

  test(
    'pending comfort survives offline and is pushed on the next refresh',
    () async {
      final first = (await sync.refresh(planChild)).snapshot!;
      remote.failWith = PlanErrorCategory.offline;
      final s = await sync.setComfort(
        planChild,
        first.comfort.copyWith(lowStimulation: true),
      );
      expect(s.comfort.lowStimulation, isTrue);
      expect(await store.pendingComfort(planChild), isNotNull);

      // Still offline: the edit stays in the cache and pending.
      final offline = await sync.refresh(planChild);
      expect(offline.status, PlanRefreshStatus.failed);
      expect(offline.snapshot!.comfort.lowStimulation, isTrue);
      expect(await store.pendingComfort(planChild), isNotNull);

      // Back online: pushed first, then pulled.
      remote.failWith = null;
      final pushes = remote.saveComfortCalls;
      final online = await sync.refresh(planChild);
      expect(remote.saveComfortCalls, pushes + 1);
      expect(online.status, PlanRefreshStatus.updated);
      expect(online.snapshot!.comfort.lowStimulation, isTrue);
      expect(online.snapshot!.comfort.rowVersion, 2);
      expect(remote.server[planChild]!.comfort.lowStimulation, isTrue);
      expect(await store.pendingComfort(planChild), isNull);
    },
  );

  test('pending edit stays visible when only the push fails', () async {
    final first = (await sync.refresh(planChild)).snapshot!;
    remote.failWith = PlanErrorCategory.server;
    await sync.setComfort(planChild, first.comfort.copyWith(soundOn: false));
    // The server answers the pull again but the save keeps failing.
    remote.failWith = null;
    remote.server[planChild] = planSnapshot();
    final fake = _SaveFails(remote);
    final s2 = PlanSync(store: store, remote: fake);
    final out = await s2.refresh(planChild);
    expect(out.status, PlanRefreshStatus.updated);
    expect(out.snapshot!.comfort.soundOn, isFalse);
    expect(out.snapshot!.comfort.rowVersion, 1);
    expect(await store.pendingComfort(planChild), isNotNull);
  });

  test('conflict: the pending edit is dropped and the server wins', () async {
    final first = (await sync.refresh(planChild)).snapshot!;
    remote.failWith = PlanErrorCategory.offline;
    await sync.setComfort(planChild, first.comfort.copyWith(soundOn: false));
    // Meanwhile someone else saved on the server (version 1 -> 3).
    remote.failWith = null;
    remote.server[planChild] = planSnapshot().copyWith(
      comfort: const PlanComfortSettings(soundVolume: 20, rowVersion: 3),
    );
    final out = await sync.refresh(planChild);
    expect(out.status, PlanRefreshStatus.updated);
    expect(out.snapshot!.comfort.soundOn, isTrue);
    expect(out.snapshot!.comfort.soundVolume, 20);
    expect(await store.pendingComfort(planChild), isNull);
  });

  test('conflict on setComfort refreshes from the server', () async {
    await sync.refresh(planChild);
    remote.server[planChild] = planSnapshot(comfortVersion: 5);
    final s = await sync.setComfort(
      planChild,
      const PlanComfortSettings(soundOn: false, rowVersion: 1),
    );
    expect(s.comfort.rowVersion, 5);
    expect(s.comfort.soundOn, isTrue);
    expect(await store.pendingComfort(planChild), isNull);
  });

  test('setComfort with nothing cached creates a minimal snapshot', () async {
    remote.failWith = PlanErrorCategory.offline;
    final s = await sync.setComfort(
      planChild,
      const PlanComfortSettings(highContrast: true),
    );
    expect(s.childId, planChild);
    expect(s.assignments, isEmpty);
    expect(s.comfort.highContrast, isTrue);
  });

  test(
    'avatar: cache first, pending while offline, pushed on refresh',
    () async {
      await sync.refresh(planChild);
      remote.failWith = PlanErrorCategory.offline;
      final s = await sync.setAvatar(planChild, {'hair': 'AV-HAIR-02'});
      expect(s.avatar, {'hair': 'AV-HAIR-02'});
      expect(await store.pendingAvatar(planChild), {'hair': 'AV-HAIR-02'});
      remote.failWith = null;
      final out = await sync.refresh(planChild);
      expect(out.snapshot!.avatar, {'hair': 'AV-HAIR-02'});
      expect(remote.server[planChild]!.avatar, {'hair': 'AV-HAIR-02'});
      expect(await store.pendingAvatar(planChild), isNull);
    },
  );

  test('avatar online is saved at once', () async {
    final s = await sync.setAvatar(planChild, {'shirt': 'AV-SHIRT-03'});
    expect(s.avatar, {'shirt': 'AV-SHIRT-03'});
    expect(remote.saveAvatarCalls, 1);
    expect(await store.pendingAvatar(planChild), isNull);
  });

  test('purgeChild removes the snapshot and pending edits', () async {
    await sync.refresh(planChild);
    remote.failWith = PlanErrorCategory.offline;
    await sync.setComfort(planChild, const PlanComfortSettings());
    await sync.setAvatar(planChild, {'hair': 'AV-HAIR-01'});
    await store.save(
      ChildPlanSnapshot(
        childId: '77777777-7777-4777-8777-777777777777',
        fetchedAt: DateTime.utc(2027),
      ),
    );
    await sync.purgeChild(planChild);
    expect(await sync.cached(planChild), isNull);
    expect(await store.pendingComfort(planChild), isNull);
    expect(await store.pendingAvatar(planChild), isNull);
    expect(
      await sync.cached('77777777-7777-4777-8777-777777777777'),
      isNotNull,
    );
  });

  test('dropRunningWrites: earlier calls no longer write, later ones do '
      '(sign-out)', () async {
    final before = sync.refresh(planChild);
    sync.dropRunningWrites();
    expect((await before).snapshot, isNull);
    expect(await sync.cached(planChild), isNull);
    await sync.refresh(planChild);
    expect(await sync.cached(planChild), planSnapshot());
  });

  test('an unreadable cache entry is treated as missing', () async {
    await LocalCache(db).write(ChildPlanStore.planKey(planChild), 'not json');
    expect(await sync.cached(planChild), isNull);
  });

  test('calls for one child run one after the other', () async {
    final results = await Future.wait([
      sync.refresh(planChild),
      sync.setComfort(planChild, const PlanComfortSettings(rowVersion: 1)),
      sync.refresh(planChild),
    ]);
    final last = results.last as PlanRefreshOutcome;
    expect(last.snapshot!.comfort.rowVersion, 2);
    expect(remote.saveComfortCalls, 1);
  });
}

/// Delegates to [inner] but every save fails (server error).
class _SaveFails implements RemotePlanApi {
  _SaveFails(this.inner);

  final FakeRemotePlanApi inner;

  @override
  Future<ChildPlanSnapshot> fetch(String childId) => inner.fetch(childId);

  @override
  Future<PlanComfortSettings> saveComfort(
    String childId,
    PlanComfortSettings settings,
  ) async => throw const RemotePlanException(PlanErrorCategory.server);

  @override
  Future<Map<String, String>> saveAvatar(
    String childId,
    Map<String, String> avatar,
  ) async => throw const RemotePlanException(PlanErrorCategory.server);
}
