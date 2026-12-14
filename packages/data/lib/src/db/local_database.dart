import 'package:drift/drift.dart';

import 'tables.dart';

part 'local_database.g.dart';

/// The app's local database (BK-050): for now only the result outbox; the
/// cache of assignments, content and child settings follows in later
/// slices (docs/12-architecture.md 9.1).
///
/// Open it through a `DatabaseOpener` (encrypted file on the device) or,
/// in tests, with an in-memory `NativeDatabase`.
@DriftDatabase(tables: [OutboxEvents])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  /// Bump on every schema change, add a step in [migration] and run
  /// `dart run drift_dev make-migrations` (see build.yaml).
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // No upgrade steps yet (schema v1). Never drop the outbox in a
    // migration: pending events must survive app updates (NFR-OFF-02).
    onUpgrade: (m, from, to) async {},
  );
}
