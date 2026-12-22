import 'package:binaa_data/binaa_data.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:test/test.dart';

import 'drift/local/generated/schema.dart';
import 'drift/local/generated/schema_v1.dart' as v1;
import 'drift/local/generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('schema version is 2 and every version has a stored snapshot', () {
    final db = LocalDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 2);
    expect(GeneratedHelper.versions, [1, 2]);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('a fresh database matches the stored v2 schema', () async {
    final connection = await verifier.startAt(2);
    final db = LocalDatabase(connection);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);
  });

  test('fresh install creates the outbox, its index and the cache', () async {
    final db = LocalDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name LIKE 'outbox%' "
          "OR name = 'cache' ORDER BY name",
        )
        .get();
    expect(
      [for (final r in rows) r.read<String>('name')],
      ['cache', 'outbox', 'outbox_status_seq'],
    );
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
  });

  test('v1 -> v2 keeps outbox rows and creates the cache table', () async {
    final schema = await verifier.schemaAt(1);

    final old = v1.DatabaseAtV1(schema.newConnection());
    await old
        .into(old.outbox)
        .insert(
          v1.OutboxCompanion.insert(
            eventId: 'aaaaaaaa-aaaa-4aaa-8aaa-000000000001',
            childRef: '11111111-1111-4111-8111-111111111111',
            payload: '{"fictional":true}',
            createdAtMs: 1000,
          ),
        );
    await old.close();

    final db = LocalDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);
    await db.close();

    final check = v2.DatabaseAtV2(schema.newConnection());
    addTearDown(check.close);
    final rows = await check.select(check.outbox).get();
    expect(rows, hasLength(1));
    expect(rows.single.eventId, 'aaaaaaaa-aaaa-4aaa-8aaa-000000000001');
    expect(rows.single.status, 'pending');
    expect(await check.select(check.cache).get(), isEmpty);
  });
}
