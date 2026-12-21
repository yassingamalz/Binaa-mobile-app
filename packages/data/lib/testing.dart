/// Test doubles for `benaa_data` (tests and previews only; never wired in
/// a release build).
library;

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:drift/native.dart';

import 'src/db/local_database.dart';

import 'src/db/opener.dart';
import 'src/plan/child_plan.dart';
import 'src/plan/remote_plan_api.dart';
import 'src/sync/remote_result_api.dart';
import 'src/sync/rpc_transport.dart';
import 'src/sync/supabase_remote_result_api.dart';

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

/// An unencrypted in-memory database (tests only).
LocalDatabase inMemoryDatabase() => LocalDatabase(NativeDatabase.memory());

/// [KeyStore] kept in memory (tests).
class MemoryKeyStore implements KeyStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}

/// [SessionTokens] with a settable token (tests).
class FakeSessionTokens implements SessionTokens {
  FakeSessionTokens({this.token = 'token-1', this.refreshTo});

  /// Current token; null = signed out.
  String? token;

  /// Token returned by [refresh] (null = refresh fails, sign-in needed).
  String? refreshTo;

  /// Number of [refresh] calls.
  int refreshes = 0;

  @override
  Future<String?> accessToken() async => token;

  @override
  Future<String?> refresh() async {
    refreshes++;
    token = refreshTo;
    return token;
  }
}

/// A recorded RPC call (tests).
final class RecordedRpcCall {
  const RecordedRpcCall(this.function, this.params, this.accessToken);

  final String function;
  final Map<String, Object?> params;
  final String accessToken;
}

/// In-memory stand-in of the Supabase RPCs `register_device` and
/// `ingest_events` (tests): registered devices, events stored once by
/// `eventId`, expired tokens, lost replies and HTTP failures.
class FakeIngestRpc implements RpcTransport {
  /// Every call in order.
  final List<RecordedRpcCall> calls = [];

  /// Registered device IDs.
  final Set<String> devices = {};

  /// Devices answered `revoked` by `register_device`.
  final Set<String> revokedDevices = {};

  /// Stored events by `eventId` (each once).
  final Map<String, Map<String, Object?>> stored = {};

  /// Tokens the server accepts (others get 401).
  final Set<String> validTokens = {'token-1'};

  /// When set, every call fails without a reply.
  RpcFailure? failWith;

  /// When set, every call gets this HTTP status and an error body.
  int? statusOverride;

  /// When true, the next `ingest_events` stores the batch and then the
  /// reply is lost (timeout).
  bool loseNextReply = false;

  /// Reason code for events the server refuses (null = accept).
  String? Function(Map<String, Object?> event)? rejectWhen;

  int get ingestCalls =>
      calls.where((c) => c.function == 'ingest_events').length;

  int get registerCalls =>
      calls.where((c) => c.function == 'register_device').length;

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    calls.add(RecordedRpcCall(function, params, accessToken));
    final fail = failWith;
    if (fail != null) throw RpcTransportException(fail);
    final status = statusOverride;
    if (status != null) {
      return RpcResponse(status, const {'message': 'fake error'});
    }
    if (!validTokens.contains(accessToken)) {
      return const RpcResponse(401, {'code': 'PGRST301'});
    }
    switch (function) {
      case 'register_device':
        final id = params['p_device_id']! as String;
        if (revokedDevices.contains(id)) {
          return RpcResponse(200, {'deviceId': id, 'status': 'revoked'});
        }
        final known = devices.add(id) ? 'registered' : 'updated';
        return RpcResponse(200, {'deviceId': id, 'status': known});
      case 'ingest_events':
        final device = params['p_device_id']! as String;
        final events = (params['p_events']! as List)
            .cast<Map<String, Object?>>();
        final results = <Map<String, Object?>>[];
        var acc = 0, dup = 0, rej = 0;
        for (final e in events) {
          final id = e['eventId']! as String;
          if (stored.containsKey(id)) {
            dup++;
            results.add({'eventId': id, 'status': 'duplicate'});
            continue;
          }
          final reason = !devices.contains(device)
              ? 'unknown_device'
              : rejectWhen?.call(e);
          if (reason != null) {
            rej++;
            results.add({
              'eventId': id,
              'status': 'rejected',
              'reason': reason,
            });
            continue;
          }
          stored[id] = e;
          acc++;
          results.add({'eventId': id, 'status': 'accepted'});
        }
        if (loseNextReply) {
          loseNextReply = false;
          throw const RpcTransportException(RpcFailure.timeout);
        }
        return RpcResponse(200, {
          'accepted': acc,
          'duplicate': dup,
          'rejected': rej,
          'results': results,
        });
      default:
        return const RpcResponse(404, {'code': 'PGRST202'});
    }
  }
}

/// In-memory [RemotePlanApi] that behaves like the plan RPCs (tests):
/// snapshots per child, comfort saves with the row-version check of
/// `set_child_comfort_settings` (stale → conflict, else version + 1),
/// failures on demand and call counters.
class FakeRemotePlanApi implements RemotePlanApi {
  /// The "server" state by child ID. A child not in the map is refused
  /// with [PlanErrorCategory.forbidden].
  final Map<String, ChildPlanSnapshot> server = {};

  /// When set, every call throws [RemotePlanException] with it.
  PlanErrorCategory? failWith;

  int fetchCalls = 0;
  int saveComfortCalls = 0;
  int saveAvatarCalls = 0;

  /// The comfort settings received by the last save call.
  PlanComfortSettings? lastComfort;

  ChildPlanSnapshot _child(String childId) {
    final fail = failWith;
    if (fail != null) throw RemotePlanException(fail);
    final s = server[childId];
    if (s == null) {
      throw const RemotePlanException(PlanErrorCategory.forbidden);
    }
    return s;
  }

  @override
  Future<ChildPlanSnapshot> fetch(String childId) async {
    fetchCalls++;
    return _child(childId);
  }

  @override
  Future<PlanComfortSettings> saveComfort(
    String childId,
    PlanComfortSettings settings,
  ) async {
    saveComfortCalls++;
    lastComfort = settings;
    final s = _child(childId);
    if (settings.rowVersion != s.comfort.rowVersion) {
      throw const RemotePlanException(PlanErrorCategory.conflict);
    }
    if (settings.soundVolume < 0 || settings.soundVolume > 100) {
      throw const RemotePlanException(PlanErrorCategory.invalid);
    }
    final stored = settings.copyWith(rowVersion: s.comfort.rowVersion + 1);
    server[childId] = s.copyWith(comfort: stored);
    return stored;
  }

  @override
  Future<Map<String, String>> saveAvatar(
    String childId,
    Map<String, String> avatar,
  ) async {
    saveAvatarCalls++;
    final s = _child(childId);
    if (avatar.length > 8 ||
        avatar.values.any((v) => v.isEmpty || v.length > 64)) {
      throw const RemotePlanException(PlanErrorCategory.invalid);
    }
    server[childId] = s.copyWith(avatar: avatar);
    return Map.of(avatar);
  }
}
