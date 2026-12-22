import 'package:binaa_core_models/binaa_core_models.dart';

/// Server side of the result upload (docs/12 9.2): in production the
/// Supabase RPC `ingest_events(p_device_id, p_events, p_pending_after)`
/// (backend/supabase/migrations/…_rpc.sql), implemented by
/// `SupabaseRemoteResultApi`; the app passes URL and key from its build
/// configuration (this package has none).
///
/// Contract the implementation must keep:
/// - The server is idempotent by `eventId` (unique constraint,
///   NFR-OFF-04): an event it already has is reported as stored
///   (`duplicate`), never inserted twice. So resending a batch whose reply
///   was lost is always safe.
/// - Per-event result: stored (`accepted` or `duplicate`), `rejected` with a
///   reason code, or retryable.
/// - A failure of the whole call (no network, timeout, 5xx, auth) throws
///   [RemoteUploadException]; 401 should refresh the session first
///   (docs/12 9.2).
abstract interface class RemoteResultApi {
  /// Uploads [events] (at most `SyncWorker.batchSize`). [pendingAfter] is
  /// the number of events still queued after this batch (RPC
  /// `p_pending_after`, shown to staff as sync health, NFR-REL-06).
  Future<UploadOutcome> upload(List<ResultEvent> events, {int? pendingAfter});
}

/// Per-event result of one upload.
final class UploadOutcome {
  UploadOutcome({
    Iterable<String> stored = const [],
    Map<String, String> rejected = const {},
    Iterable<String> retryable = const [],
  }) : stored = Set.unmodifiable(stored),
       rejected = Map.unmodifiable(rejected),
       retryable = Set.unmodifiable(retryable);

  /// Event IDs the server now has (`accepted` + `duplicate`).
  final Set<String> stored;

  /// Event ID → reason code (e.g. `not_linked`, `no_consent`,
  /// `app_update_required`). Not retried automatically.
  final Map<String, String> rejected;

  /// Event IDs to try again later (e.g. a per-row transient error).
  final Set<String> retryable;
}

/// Why a whole upload call failed. Only categories, never messages from
/// the server or payload data (CLAUDE.md section 10, NFR-PRIV-*).
enum UploadErrorCategory {
  /// No connection (airplane mode, DNS, socket).
  offline,

  /// No reply in time; the server may or may not have stored the batch.
  timeout,

  /// 5xx or a malformed reply.
  server,

  /// Session missing or not refreshable (sign-in needed).
  auth,

  /// Anything else.
  unknown,
}

/// Thrown by a [RemoteResultApi] when the whole call failed.
class RemoteUploadException implements Exception {
  const RemoteUploadException(this.category);

  final UploadErrorCategory category;

  @override
  String toString() => 'RemoteUploadException(${category.name})';
}
