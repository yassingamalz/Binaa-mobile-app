import 'package:drift/drift.dart';

import 'tables.dart';

part 'local_database.g.dart';

/// The app's local database (BK-050): the result outbox and a key–value
/// cache of what the server pull returns (plan snapshot per child, pending
/// settings edits; docs/12-architecture.md 9.1). Content bundles follow in
/// a later slice.
///
/// Open it through a `DatabaseOpener` (encrypted file on the device) or,
/// in tests, with an in-memory `NativeDatabase`.
@DriftDatabase(tables: [OutboxEvents, CacheEntries])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  /// Bump on every schema change, add a step in [migration] and run
  /// `dart run drift_dev make-migrations` (see build.yaml).
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Never drop the outbox in a migration: pending events must survive
    // app updates (NFR-OFF-02).
    onUpgrade: (m, from, to) async {
      // v2 (BK-050 server pull): key–value cache.
      if (from < 2) await m.createTable(cacheEntries);
    },
  );
}
