# binaa_data

Local data, the result outbox and the sync worker (BK-050; docs/12-architecture.md §9; D4 option C "play offline, sync later"; D39 drift + SQLCipher; D40).

Pure Dart: no Flutter import and no platform plugin. The app supplies the platform parts (secure key storage, database file path, lifecycle and connectivity triggers, the Supabase client).

**First slice (this version): the result outbox only.** The cache of assignments, content bundles and child settings (FR-SY-01, NFR-OFF-01) and the server pull (FR-SY-05) come in later slices of BK-050.

## Outbox (`Outbox`)

Every `ResultEvent` from the game runner is written to the `outbox` table of the local, encrypted database before anything is sent (NFR-OFF-02). Play never waits for the network (NFR-PERF-07).

| Operation | Behaviour |
| --- | --- |
| `enqueue(event)` | Stores `event.toJson()` with `queuedOffline: true`. Idempotent on `eventId`: a second enqueue of the same ID is a no-op and returns `false`; the stored payload never changes (append-only, NFR-OFF-05). |
| `pending(limit)` | Pending events that are due now, oldest first (insertion order). |
| `markSent(ids)` | Server has the events (accepted or duplicate). |
| `markFailed(ids, category)` | One more failed attempt; next attempt after exponential backoff with jitter (`Backoff`: 5 s, 10 s, 20 s … capped at 15 min, up to 50 % jitter). |
| `markRejected(ids, reason)` | Server refused (e.g. `not_linked`, `no_consent`): kept on the device, not retried (NFR-OFF-11, docs/12 §9.2). |
| `count(status)`, `nextDueAt()` | Sync health for the UI (BK-051) and the next timer for the app. |
| `purgeSent(olderThan)` | Deletes sent rows after a retention window (default 7 days [Suggestion]). Pending and rejected rows are never purged here. |

Table `outbox` (schema v1): `seq` (autoincrement, order), `event_id` (unique, idempotency key), `child_ref` (pseudonymous UUID), `payload` (JSON text), `status` (`pending` / `sent` / `rejected`), `created_at_ms`, `attempts`, `last_error`, `next_attempt_at_ms`, `sent_at_ms`. Times are UTC milliseconds (device clock).

`last_error` holds only a short code (`offline`, `timeout`, `server`, `auth`, `unknown`, `retryable` or a server reason code), cleaned by `Outbox.sanitizeCode` to `[a-z0-9_]{1,40}`. No message text, no payload, no names.

## Sync worker (`SyncWorker`)

`runOnce()` drains the outbox in batches (default 200, RPC maximum 500) through a `RemoteResultApi`:

- result per event: **stored** (accepted or duplicate) → `sent`; **rejected** with a reason → `rejected`; **retryable** or missing from the reply → backoff; `app_update_required` keeps the event queued (docs/12 §9.4);
- a failed call (`RemoteUploadException`: offline, timeout, server, auth, unknown) → the whole batch backs off and the run stops;
- concurrent calls share the running run (single flight);
- returns a `SyncReport` with counts and an error category; **nothing is logged**, never a payload.

**Lost reply → resend is safe.** If the server stored a batch but the reply was lost (timeout), the events stay pending and are sent again. The server is idempotent by `eventId` (`ingest_events`: unique constraint, `ON CONFLICT (event_id) DO NOTHING`, NFR-OFF-04) and answers `duplicate`, which the worker treats as stored. Test: `resend after lost reply does not duplicate on the server`.

**D40.** On a shared center tablet any specialist of the child may upload queued events; the recorder stays on each event (`recordedByUserId` in the payload). The worker therefore sends every pending event with whatever session the `RemoteResultApi` has.

Triggers are hooks the app calls (docs/12 §9.2): `onAppForeground()`, `onConnectivityRestored()`, `onActivityEnded()`, plus a foreground timer at `outbox.nextDueAt()`. Background execution while the app is closed is not relied on.

## Remote: `SupabaseRemoteResultApi` (BK-050)

The production `RemoteResultApi`. It calls two backend RPCs through an `RpcTransport`:

1. `register_device(p_device_id, p_platform, p_app_version, p_kind, p_center)` (migration `20261219300001_register_device.sql`), once per session before the first upload. The device ID is a random UUID v4 kept in the platform key store (`DeviceIdentity`, name `binaa_device_id_v1`); it identifies the installation, not a person. The center comes from the caller's membership; `kind` defaults to `center_tablet` for staff and `home` for guardians. A colleague on a shared tablet gets `shared` (D40); a revoked device gets `revoked` and nothing is uploaded.
2. `ingest_events(p_device_id, p_events, p_pending_after)` with `p_events = [ResultEvent.toJson(), …]` (at most `SyncWorker.batchSize`).

| Reply | Result |
| --- | --- |
| `accepted`, `duplicate` | stored → `sent` (resends are safe, NFR-OFF-04) |
| `rejected` + reason | `rejected` (kept, not retried); `app_update_required` stays queued |
| `rejected` + `unknown_device` | registers again and resends those events once; still unknown → retryable |
| other status / missing | retryable (backoff) |
| 401 | refreshes the session once (`SessionTokens.refresh`) and retries; then `auth` |
| 403, no session, revoked device | `auth`: the sync stops until sign-in |
| 408, 429, 5xx, malformed reply | `server` |
| other 4xx | `unknown` |
| no reply | `offline` / `timeout` |

`HttpRpcTransport` posts to `<url>/rest/v1/rpc/<function>` with `apikey` and `Authorization: Bearer <access token>`, over `dart:io` (no extra package). URL and anon key come from the app's build configuration (`BINAA_BACKEND_URL`, `BINAA_BACKEND_ANON_KEY`); none is in the repository. Nothing is logged; exceptions carry a category only.

## Sync service and status: `SyncService` (BK-050 triggers, BK-051)

Wraps the worker for the app:

- **Triggers:** `start()` (app start), `onAppForeground()` (resume), a new event in the outbox (after 3 s), the backoff due time, a probe every minute while offline (no connectivity plugin), a check every 5 minutes while results wait, `onConnectivityRestored()`, `syncNow()` (manual, ignores backoff). `onAppBackground()` stops the timers.
- **Auth:** an `auth` failure stops every automatic try (`SyncPhase.waitingForSignIn`) until `onSignedIn()` or a successful `syncNow()`.
- **Status:** `status` is a stream of `SyncStatus` (phase, pending, rejected, last sent time, last error category): counts and times only.
- **No backend:** without a remote the phase is `localOnly`; nothing is sent.
- **Sign-out purge (FR-ID-10, NFR-OFF-10):** `purgeAll({keepPending})` waits for a running upload, deletes the outbox rows (with `keepPending: true` only sent and rejected rows, for a shared center tablet, D40) and resets the device check. Warn first when `current.pending > 0` and offer `syncNow()`.

Test doubles in `package:binaa_data/testing.dart`: `FakeIngestRpc` (both RPCs in memory: registered devices, idempotent store, expired tokens, lost replies, HTTP failures), `FakeSessionTokens`, `inMemoryDatabase()`.

## Encryption

- `EncryptedDatabaseOpener` opens the file in a background isolate and applies a raw 256-bit key with `PRAGMA key = "x'…'"` (SQLCipher syntax, also accepted by SQLite3MultipleCiphers) before any other statement. It then checks that the loaded library is a cipher build (`PRAGMA cipher_version` / `PRAGMA cipher`) and that the key opens the file. **It fails closed**: on a plain SQLite build it throws `EncryptionUnavailableException` and nothing is written.
- `DatabaseKeyProvider` creates the key once (32 bytes from `Random.secure()`, 64 hex characters) and keeps it in a `KeyStore` (interface). It never replaces a malformed stored key (that would make the queue unreadable); it throws instead.
- Which SQLite library is bundled is chosen by the `sqlite3` package's build hook (sqlite3 3.x; `sqlcipher_flutter_libs` is end-of-life). The choice goes in the **workspace root** `pubspec.yaml` (user defines are read from the root of a pub workspace):

  ```yaml
  hooks:
    user_defines:
      sqlite3:
        source: sqlcipher   # D39; or sqlite3mc (SQLite3MultipleCiphers, no OpenSSL)
  ```

  Without it the default plain SQLite is bundled and the app cannot open the database (fail closed). [Assumption – pending orchestrator] the root pubspec is not owned by this package, so this line is not added yet.
- Tested here: with the default build the "fails closed" test runs; with `source: sqlcipher` and `source: sqlite3mc` (checked in a scratch copy of this package, 2026-12-14) the encryption tests run: the file has no plain SQLite header, a wrong key is refused, and a drift round trip through the encrypted opener in a background isolate keeps the queue across close/reopen. On a device (Android, iOS) this is **not verified** yet.
- With `source: sqlcipher`, a wrong key makes SQLCipher print `ERROR CORE … hmac check failed` to stderr; it contains no key and no data.

## Tests

`dart test` (or `flutter test`): enqueue idempotency, ordering, batch upload, retry/backoff with a fake clock, rejected vs retryable, airplane mode then reconnect, kill and restart (file database closed and reopened), resend after lost reply, purge, key provider, fail-closed opener, schema v1 snapshot (`drift_schemas/local/drift_schema_v1.json`, `SchemaVerifier`).

CI needs nothing extra: the `sqlite3` build hook downloads its native library from the package's GitHub releases (sha256-checked) when tests run, so no system `libsqlite3` is needed. The two cipher-only tests are skipped on the default build.

## Code generation

Generated files are committed (`lib/src/db/local_database.g.dart`, `test/drift/local/generated/`); CI does not run build_runner. After changing a table:

```sh
dart run build_runner build --delete-conflicting-outputs
# schema change: bump LocalDatabase.schemaVersion, add the migration step, then
dart run drift_dev make-migrations
dart format .
```

## What the app must wire

Dependencies the app adds (allow-list first): `flutter_secure_storage` (or similar) for the key, `path_provider` for the file location. In the app (not in this package):

```dart
// Key storage (flutter_secure_storage).
class SecureKeyStore implements KeyStore {
  const SecureKeyStore(this._s);
  final FlutterSecureStorage _s;
  @override
  Future<String?> read(String name) => _s.read(key: name);
  @override
  Future<void> write(String name, String value) => _s.write(key: name, value: value);
}

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final db = LocalDatabase(
    EncryptedDatabaseOpener.lazy(
      resolveFile: () async => File(p.join(
          (await getApplicationSupportDirectory()).path, 'binaa_local.sqlite')),
      keys: DatabaseKeyProvider(const SecureKeyStore(FlutterSecureStorage())),
    ).open(),
  );
  ref.onDispose(db.close);
  return db;
});

final outboxProvider = Provider((ref) => Outbox(ref.watch(localDatabaseProvider)));

// RemoteResultApi: Supabase RPC ingest_events once D7 is decided; until then
// the fake from package:binaa_data/testing.dart (debug/preview only).
final remoteResultApiProvider = Provider<RemoteResultApi>((ref) => FakeRemoteResultApi());

final syncWorkerProvider = Provider((ref) => SyncWorker(
      outbox: ref.watch(outboxProvider),
      remote: ref.watch(remoteResultApiProvider),
    ));

// The game runner's ResultSink → outbox (3 lines).
class OutboxResultSink implements ResultSink {
  OutboxResultSink(this._store);
  final OutboxResultStore _store;
  @override
  void add(ResultEvent event) => unawaited(_store.enqueue(event));
}
```

Then call `syncWorker.onAppForeground()` from an `AppLifecycleListener` (`onResume`) and at start, `onConnectivityRestored()` from a connectivity listener, `onActivityEnded()` after C06, and `outbox.purgeSent()` now and then.
