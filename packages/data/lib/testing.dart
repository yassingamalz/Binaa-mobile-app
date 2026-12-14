/// Test doubles for `benaa_data` (tests and previews only; never wired in
/// a release build).
library;

import 'package:benaa_core_models/benaa_core_models.dart';

import 'src/db/opener.dart';
import 'src/sync/remote_result_api.dart';

/// In-memory [RemoteResultApi] that behaves like `ingest_events`: stores
/// each `eventId` once and reports known IDs as stored (duplicate).
class FakeRemoteResultApi implements RemoteResultApi {
  /// Events the "server" stored, by `eventId` (each once).
  final Map<String, ResultEvent> stored = {};

  /// Number of upload calls, including failed ones.
  int calls = 0;

  /// Events received over all calls, duplicates included.
  int received = 0;

  /// Batch sizes of all calls.
  final List<int> batchSizes = [];

  /// Last `pendingAfter` value received.
  int? lastPendingAfter;

  /// When set, every call throws [RemoteUploadException] with it (e.g.
  /// [UploadErrorCategory.offline] for airplane mode).
  UploadErrorCategory? failWith;

  /// When true, the next call stores the batch and then throws a timeout,
  /// as if the reply was lost on the way back.
  bool loseNextReply = false;

  /// Reason code for events the server refuses (null = accept).
  String? Function(ResultEvent event)? rejectWhen;

  /// Event IDs answered as retryable (not stored) while in this set.
  final Set<String> retryableIds = {};

  @override
  Future<UploadOutcome> upload(
    List<ResultEvent> events, {
    int? pendingAfter,
  }) async {
    calls++;
    batchSizes.add(events.length);
    lastPendingAfter = pendingAfter;
    final fail = failWith;
    if (fail != null) throw RemoteUploadException(fail);
    received += events.length;

    final ok = <String>[];
    final rejected = <String, String>{};
    final retry = <String>[];
    for (final e in events) {
      if (stored.containsKey(e.eventId)) {
        ok.add(e.eventId); // duplicate: already stored, not inserted again
        continue;
      }
      if (retryableIds.contains(e.eventId)) {
        retry.add(e.eventId);
        continue;
      }
      final reason = rejectWhen?.call(e);
      if (reason != null) {
        rejected[e.eventId] = reason;
        continue;
      }
      stored[e.eventId] = e;
      ok.add(e.eventId);
    }
    if (loseNextReply) {
      loseNextReply = false;
      throw const RemoteUploadException(UploadErrorCategory.timeout);
    }
    return UploadOutcome(stored: ok, rejected: rejected, retryable: retry);
  }
}

/// [KeyStore] kept in memory (tests).
class MemoryKeyStore implements KeyStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}
