// BK-050 / BK-044: sign-out leaves no child data on the device (FR-ID-10,
// NFR-OFF-10), also when a server answer arrives after the purge, and
// "send now" before it reports what really happened. FICTIONAL data.
import 'dart:async';

import 'package:binaa_app/src/features/parent/fake_parent_repository.dart';
import 'package:binaa_app/src/features/parent/parent_models.dart';
import 'package:binaa_app/src/features/parent/parent_repository.dart';
import 'package:binaa_app/src/features/settings/device_data.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

const _child = '00000000-0000-4000-8000-0000000000c3';

ResultEvent _event(int n) => ResultEvent(
  eventId: 'aaaaaaaa-aaaa-4aaa-8aaa-00000000000$n',
  eventType: ResultEventType.trialResult,
  childRef: _child,
  sessionId: '33333333-3333-4333-8333-333333333333',
  activityId: ActivityId('ACT-ODD_SHAPE-0001'),
  activityVersion: 1,
  engineId: EngineId('ENG.ODD_ONE_OUT'),
  skillIds: TargetSkills(primary: SkillId('VIS.DSC')),
  context: PlayContext.home,
  isFreePractice: true,
  deviceTime: DateTime.utc(2026, 12, 14, 10),
  deviceTzOffsetMin: 120,
  appVersion: binaaAppVersion,
  payload: TrialResultPayload(
    trialIndex: 0,
    itemId: 'shape_circle_blue',
    outcome: TrialOutcome.correct,
    attempts: 1,
    responseTimeMs: ResponseTimes(first: 900, last: 900),
    hintsUsed: 0,
    highestHintLevel: 0,
    assisted: false,
    independent: true,
  ).toJson(),
);

/// A plan pull that answers only when told to.
class _SlowPlanApi extends FakeRemotePlanApi {
  final started = Completer<void>();
  final answer = Completer<void>();

  @override
  Future<ChildPlanSnapshot> fetch(String childId) async {
    started.complete();
    await answer.future;
    return super.fetch(childId);
  }
}

class _SlowParentRepository extends FakeParentRepository {
  _SlowParentRepository() : super(now: () => DateTime(2026, 12, 22));

  final answer = Completer<void>();

  @override
  Future<ParentOverview> overview(
    String childRef, {
    required DateTime from,
    required DateTime to,
  }) async {
    await answer.future;
    return super.overview(childRef, from: from, to: to);
  }
}

class _Device {
  _Device({RemoteResultApi? remote, RemotePlanApi? plan}) {
    outbox = Outbox(db);
    sync = SyncService(outbox: outbox, remote: remote);
    cache = LocalCache(db);
    plans = PlanSync(store: ChildPlanStore(cache), remote: plan);
    data = SyncDeviceChildData(
      sync: sync,
      outbox: outbox,
      cache: cache,
      plans: plans,
      parentCache: parentCache,
    );
    addTearDown(() async {
      await sync.dispose();
      await db.close();
    });
  }

  final db = inMemoryDatabase();
  final parentCache = MemoryParentCacheStore();
  late final Outbox outbox;
  late final SyncService sync;
  late final LocalCache cache;
  late final PlanSync plans;
  late final SyncDeviceChildData data;
}

void main() {
  group('purge', () {
    test('empties outbox, plan, avatar, progress and parent overviews; the '
        'next account can cache again', () async {
      final d = _Device();
      await d.outbox.enqueue(_event(1));
      await d.plans.setAvatar(_child, {'character': 'girl'});
      await d.plans.setComfort(
        _child,
        const PlanComfortSettings(lowStimulation: true),
      );
      await d.cache.write('progress:$_child', '{"stars": 40}');
      await d.parentCache.write('$_child.2026-12-19', '{}');
      expect(await d.data.unsentCount(), 1);

      await d.data.purge();

      expect(await d.db.select(d.db.cacheEntries).get(), isEmpty);
      expect(await d.db.select(d.db.outboxEvents).get(), isEmpty);
      expect(d.parentCache.values, isEmpty);

      await d.plans.setAvatar(_child, {'character': 'boy'});
      expect((await d.plans.cached(_child))?.avatar, {'character': 'boy'});
    });

    test('a plan pull that ends after the purge stores nothing', () async {
      final api = _SlowPlanApi()
        ..server[_child] = ChildPlanSnapshot(
          childId: _child,
          fetchedAt: DateTime.utc(2026, 12, 22),
          starsTotal: 40,
        );
      final d = _Device(plan: api);
      final pull = d.plans.refresh(_child);
      await api.started.future;
      await d.data.purge();
      api.answer.complete();
      expect((await pull).snapshot, isNull);
      expect(await d.db.select(d.db.cacheEntries).get(), isEmpty);
    });

    test(
      'a parent overview that arrives after the purge is not kept',
      () async {
        final d = _Device();
        final inner = _SlowParentRepository();
        final overview = CachedParentRepository(inner, d.parentCache).overview(
          'c-demo-0001',
          from: DateTime(2026, 12, 19),
          to: DateTime(2026, 12, 25),
        );
        await d.data.purge();
        inner.answer.complete();
        await overview;
        expect(d.parentCache.values, isEmpty);
      },
    );
  });

  group('send now', () {
    test('without a backend: not possible, the result stays', () async {
      final d = _Device();
      await d.outbox.enqueue(_event(1));
      expect((await d.data.sendUnsent()).possible, isFalse);
      expect(await d.data.unsentCount(), 1);
    });

    test('all sent', () async {
      final remote = FakeRemoteResultApi();
      final d = _Device(remote: remote);
      await d.outbox.enqueue(_event(1));
      await d.outbox.enqueue(_event(2));
      final result = await d.data.sendUnsent();
      expect((result.possible, result.waiting, result.rejected), (true, 0, 0));
      expect(remote.stored, hasLength(2));
    });

    test('offline: still waiting, nothing lost', () async {
      final remote = FakeRemoteResultApi()
        ..failWith = UploadErrorCategory.offline;
      final d = _Device(remote: remote);
      await d.outbox.enqueue(_event(1));
      expect((await d.data.sendUnsent()).waiting, 1);
      expect(await d.data.unsentCount(), 1);
    });

    test('refused results are reported, not called sent', () async {
      final remote = FakeRemoteResultApi()..rejectWhen = (_) => 'not_linked';
      final d = _Device(remote: remote);
      await d.outbox.enqueue(_event(1));
      final result = await d.data.sendUnsent();
      expect((result.waiting, result.rejected), (0, 1));
    });
  });
}
