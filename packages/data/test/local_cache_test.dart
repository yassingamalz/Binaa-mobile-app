import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:test/test.dart';

void main() {
  late LocalDatabase db;
  late LocalCache cache;
  var now = 1000;

  setUp(() {
    db = inMemoryDatabase();
    cache = LocalCache(db, nowMs: () => now);
  });

  tearDown(() => db.close());

  test('read of a missing key is null', () async {
    expect(await cache.read('plan:x'), isNull);
  });

  test('write then read, write again replaces', () async {
    await cache.write('plan:a', '{"v":1}');
    expect(await cache.read('plan:a'), '{"v":1}');
    now = 2000;
    await cache.write('plan:a', '{"v":2}');
    expect(await cache.read('plan:a'), '{"v":2}');
    final row = await db.select(db.cacheEntries).getSingle();
    expect(row.updatedAtMs, 2000);
  });

  test('delete removes one key', () async {
    await cache.write('plan:a', '1');
    await cache.write('plan:b', '2');
    await cache.delete('plan:a');
    await cache.delete('plan:missing');
    expect(await cache.read('plan:a'), isNull);
    expect(await cache.read('plan:b'), '2');
  });

  test('deletePrefix removes only matching keys', () async {
    await cache.write('plan:a', '1');
    await cache.write('plan:b', '2');
    await cache.write('comfort_pending:a', '3');
    await cache.deletePrefix('plan:');
    expect(await cache.read('plan:a'), isNull);
    expect(await cache.read('plan:b'), isNull);
    expect(await cache.read('comfort_pending:a'), '3');
  });

  test('clear removes everything', () async {
    await cache.write('plan:a', '1');
    await cache.write('avatar_pending:a', '2');
    await cache.clear();
    expect(await db.select(db.cacheEntries).get(), isEmpty);
  });
}
