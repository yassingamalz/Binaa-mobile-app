# benaa_data

Data layer of the Benaa app (BK-050): encrypted local store, offline cache,
append-only outbox and sync worker. Pure Dart; depends only on
`benaa_core_models` and a few well-known packages (`cryptography`, `crypto`,
`clock`). It does not depend on `packages/game_engine`; the app wires the
engine's `ResultSink` to `SyncWorker.record` (docs/12 §5.2).

Sources: D4 (offline: play and sync later), D39, D40, FR-SY-01 – 06,
NFR-OFF-01 – 07, docs/12 §9, migrations in `backend/supabase/migrations`
(they win over docs/11).

## Parts

| Part | File | What it does |
| --- | --- | --- |
| `LocalStore` | `lib/src/store/local_store.dart` | Interface: JSON collections + blobs, atomic multi-op writes. `InMemoryLocalStore` for tests |
| `FileLocalStore` | `lib/src/store/file_local_store.dart` | Encrypted files (AES-256-GCM via `StoreCipher`), temp-file + rename, redo journal for multi-collection writes, recovery on open |
| `Outbox` | `lib/src/outbox/outbox.dart` | Append-only event queue, idempotent by `eventId`; delivery state kept apart from the event; comfort-setting commands |
| `OfflineCache` | `lib/src/cache/offline_cache.dart` | Children (minimal), assignments, activity versions, content bundles, media (SHA-256 checked), comfort settings, accommodations; `openActivity` freezes a `PlayableActivity` |
| `RemoteApi` | `lib/src/remote/remote_api.dart` | Interface of the backend calls |
| `SupabaseRemoteApi` | `lib/src/remote/supabase_remote_api.dart` | `RemoteApi` on a small `PostgrestGateway` interface (rpc/select/update/insert/download), names checked against the migrations by a test |
| `SyncWorker` | `lib/src/sync/sync_worker.dart` | Triggers (start, foreground, reconnect, activity end, periodic, manual), backoff retry, push → pull, status stream |

## Sync run

1. Register the device (`devices`, insert, ignore duplicates).
2. Send pending events oldest first in batches of 200 to `ingest_events(p_device_id, p_events, p_pending_after)`.
   `accepted` and `duplicate` → synced; `rejected` → kept with reason (not retried
   automatically; `Outbox.retryRejected` for "send again"); `unknown_device` →
   register again and resend once. No reply → events stay pending; resend is safe.
3. Send queued comfort-setting changes one field at a time (last writer wins per field).
4. Pull a full snapshot (children, assignments, comfort, accommodations, current plan
   version for specialists) – server authoritative; children no longer visible are purged
   (their queued results stay).
5. Fetch missing activity versions, content bundles, media rows (with variants) and files.
6. Remove unused cached content (not for running activities); delete synced events after 7 days.

Failures retry with exponential backoff and jitter (5 s doubling to 15 min); an auth error
refreshes the session once.

## App wiring (not in this package)

- Store key: `AesGcmStoreCipher.generateKey()` once, kept in Keychain / Android Keystore
  (e.g. `flutter_secure_storage`) [Suggestion].
- `PostgrestGateway` adapter on the `supabase` client, mapping errors to `RemoteException`.
- Connectivity and lifecycle streams passed to `SyncWorker.attach`.

## Tests

`dart test` / `flutter test`: store contract and crash recovery, cipher, outbox,
backoff, Supabase adapter (including column names parsed from the migrations), and
integration tests – airplane-mode play, kill-and-restart with a pending queue (real
encrypted files), resend after a lost reply, pause mid-activity, version change while
offline, comfort conflicts, child removal, D40 shared tablet, PII-free logs.
