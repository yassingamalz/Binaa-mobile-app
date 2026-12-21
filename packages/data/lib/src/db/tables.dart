import 'package:drift/drift.dart';

/// The result-event outbox (docs/12-architecture.md 9.2, NFR-OFF-02).
///
/// One row per [ResultEvent]. The JSON [payload] is written once and never
/// changed (append-only, NFR-OFF-05); only the delivery columns change.
/// Times are UTC milliseconds since the epoch (device clock).
///
/// No column holds personal data beyond the pseudonymous `childRef` (a
/// UUID, CLAUDE.md section 10); [lastError] holds only a short category
/// code such as `offline` or a server reason code such as `not_linked`.
@DataClassName('OutboxRow')
@TableIndex(name: 'outbox_status_seq', columns: {#status, #seq})
class OutboxEvents extends Table {
  @override
  String get tableName => 'outbox';

  /// Insertion order (oldest first when sending).
  IntColumn get seq => integer().autoIncrement()();

  /// Event UUID generated on the device; the idempotency key (NFR-OFF-04).
  TextColumn get eventId => text().unique()();

  /// Pseudonymous child UUID (purge per child, sync status per child).
  TextColumn get childRef => text()();

  /// `ResultEvent.toJson()` encoded as JSON text.
  TextColumn get payload => text()();

  /// `pending`, `sent` or `rejected` (see `OutboxStatus`).
  TextColumn get status => text().withDefault(const Constant('pending'))();

  /// When the event was queued.
  IntColumn get createdAtMs => integer()();

  /// Failed upload attempts so far.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Category of the last failure or the rejection reason code.
  TextColumn get lastError => text().nullable()();

  /// Not sent before this time (backoff); null = due now.
  IntColumn get nextAttemptAtMs => integer().nullable()();

  /// When the server confirmed the event (accepted or duplicate).
  IntColumn get sentAtMs => integer().nullable()();
}

/// Key–value cache of data pulled from the server (BK-050, FR-SY-01,
/// NFR-OFF-01): the child's plan snapshot (`plan:<childId>`) and edits not
/// yet sent (`comfort_pending:<childId>`, `avatar_pending:<childId>`).
///
/// [value] is JSON text. It holds pseudonymous IDs, activity configuration
/// and settings only: no names, no clinical text (CLAUDE.md section 10).
/// The whole database file is encrypted (D39). Times are UTC milliseconds.
@DataClassName('CacheRow')
class CacheEntries extends Table {
  @override
  String get tableName => 'cache';

  /// Namespaced key, e.g. `plan:<childId>`.
  TextColumn get key => text()();

  /// JSON text.
  TextColumn get value => text()();

  /// When the value was last written (device clock).
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
