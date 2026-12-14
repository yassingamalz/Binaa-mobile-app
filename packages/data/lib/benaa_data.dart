/// Data layer of the Benaa app (BK-050): encrypted local store, offline
/// cache, append-only outbox and sync worker (D4, D39, D40; FR-SY-01 – 06,
/// NFR-OFF-01 – 07).
///
/// Pure Dart. Storage ([LocalStore]) and transport ([RemoteApi],
/// [PostgrestGateway]) are interfaces, so tests run with in-memory fakes and
/// the app wires the real implementations in its DI root.
library;

export 'src/cache/cache_models.dart';
export 'src/cache/offline_cache.dart';
export 'src/outbox/outbox.dart';
export 'src/remote/remote_api.dart';
export 'src/remote/supabase_remote_api.dart';
export 'src/store/file_local_store.dart';
export 'src/store/local_store.dart';
export 'src/store/store_cipher.dart';
export 'src/sync/backoff.dart';
export 'src/sync/sync_worker.dart';
export 'src/util/ids.dart' show uuidV4;
