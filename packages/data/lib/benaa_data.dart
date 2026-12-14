/// Local data, outbox and sync (BK-050; docs/12-architecture.md 9).
///
/// Pure Dart (no Flutter): the app wires the platform parts (secure key
/// storage, database file path, lifecycle and connectivity triggers, the
/// Supabase client). See README.md.
library;

export 'src/db/local_database.dart' show LocalDatabase;
export 'src/db/opener.dart';
export 'src/outbox/backoff.dart';
export 'src/outbox/outbox.dart';
export 'src/sync/remote_result_api.dart';
export 'src/sync/sync_worker.dart';
