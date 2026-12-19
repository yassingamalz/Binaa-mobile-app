/// Local data, outbox and sync (BK-050, BK-051; docs/12-architecture.md 9).
///
/// Pure Dart (no Flutter): the app wires the platform parts (secure key
/// storage, database file path, lifecycle triggers, the signed-in session
/// and the backend URL from its build configuration). See README.md.
library;

export 'src/db/local_database.dart' show LocalDatabase;
export 'src/db/opener.dart';
export 'src/outbox/backoff.dart';
export 'src/outbox/outbox.dart';
export 'src/sync/device_identity.dart';
export 'src/sync/remote_result_api.dart';
export 'src/sync/rpc_transport.dart';
export 'src/sync/supabase_remote_result_api.dart';
export 'src/sync/sync_service.dart';
export 'src/sync/sync_worker.dart';
