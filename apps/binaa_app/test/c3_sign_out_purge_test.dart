import 'package:binaa_app/src/features/parent/parent_repository.dart';
import 'package:binaa_app/src/features/settings/device_data.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:flutter_test/flutter_test.dart';

/// Track B2 follow-up: signing out also removes the cached child plan,
/// progress, stars and avatar from the device (FR-ID-10, NFR-OFF-10),
/// not only the result outbox.
void main() {
  test('sign-out purge empties the outbox and the child cache', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final outbox = Outbox(db);
    final sync = SyncService(outbox: outbox);
    addTearDown(sync.dispose);
    final cache = LocalCache(db);
    const child = '00000000-0000-4000-8000-0000000000c3';
    final store = ChildPlanStore(cache);
    await store.save(
      ChildPlanSnapshot(
        childId: child,
        fetchedAt: DateTime.utc(2026, 12, 21),
        starsTotal: 40,
        avatar: const {'character': 'owl'},
      ),
    );
    await store.setPendingAvatar(child, const {'character': 'cat'});
    await cache.write('progress:$child', '{"stars": 40}');
    expect(await store.load(child), isNotNull);

    final data = SyncDeviceChildData(
      sync: sync,
      outbox: outbox,
      cache: cache,
      plans: PlanSync(store: store),
      parentCache: MemoryParentCacheStore(),
    );
    await data.purge();

    expect(await store.load(child), isNull);
    expect(await store.pendingAvatar(child), isNull);
    expect(await cache.read('progress:$child'), isNull);
    expect(await data.unsentCount(), 0);
  });
}
