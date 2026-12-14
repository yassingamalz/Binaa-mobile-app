import 'package:benaa_data/benaa_data.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:test/test.dart';

import 'drift/local/generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('schema version is 1 and every version has a stored snapshot', () {
    final db = LocalDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 1);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('a fresh database matches the stored v1 schema', () async {
    final connection = await verifier.startAt(1);
    final db = LocalDatabase(connection);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 1);
  });

  test('fresh install creates the outbox table and its index', () async {
    final db = LocalDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final rows = await db
        .customSelect(
          "SELECT type, name FROM sqlite_master WHERE name LIKE 'outbox%' "
          'ORDER BY name',
        )
        .get();
    expect(
      [for (final r in rows) r.read<String>('name')],
      ['outbox', 'outbox_status_seq'],
    );
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 1);
  });

  // Add a test per upgrade (e.g. v1 -> v2 with data) when the schema
  // changes; `dart run drift_dev make-migrations` generates the skeleton.
}
