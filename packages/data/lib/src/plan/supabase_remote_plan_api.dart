import '../sync/rpc_transport.dart';
import '../sync/supabase_remote_result_api.dart' show SessionTokens;
import 'child_plan.dart';
import 'remote_plan_api.dart';

/// [RemotePlanApi] over the Supabase RPCs of migration
/// `20261219600001_child_device_plan.sql` (BK-050, FR-SY-01, FR-SY-05):
///
/// - `child_device_plan(p_child)`
/// - `set_child_comfort_settings(p_child, p_expected_row_version, p_settings)`
/// - `set_child_avatar(p_child, p_avatar)`
///
/// No session → [PlanErrorCategory.auth]; a 401 refreshes the session once
/// and retries, then `auth`; no reply → `offline`. PostgREST error codes:
/// `40001` → `conflict`, `42501` or 403 → `forbidden`, `22023` or 400 →
/// `invalid`, anything else → `server`. Nothing is logged and no server
/// message is kept (CLAUDE.md section 10).
class SupabaseRemotePlanApi implements RemotePlanApi {
  SupabaseRemotePlanApi({
    required RpcTransport transport,
    required this._tokens,
  }) : _rpc = transport;

  final RpcTransport _rpc;
  final SessionTokens _tokens;

  @override
  Future<ChildPlanSnapshot> fetch(String childId) async {
    final body = await _call('child_device_plan', {'p_child': childId});
    try {
      return ChildPlanSnapshot.fromJson(body);
    } on FormatException {
      throw const RemotePlanException(PlanErrorCategory.server);
    }
  }

  @override
  Future<PlanComfortSettings> saveComfort(
    String childId,
    PlanComfortSettings settings,
  ) async {
    final body = await _call('set_child_comfort_settings', {
      'p_child': childId,
      'p_expected_row_version': settings.rowVersion,
      'p_settings': settings.settingsJson(),
    });
    if (body is! Map || body['rowVersion'] is! int) {
      throw const RemotePlanException(PlanErrorCategory.server);
    }
    return PlanComfortSettings.fromJson(body);
  }

  @override
  Future<Map<String, String>> saveAvatar(
    String childId,
    Map<String, String> avatar,
  ) async {
    final body = await _call('set_child_avatar', {
      'p_child': childId,
      'p_avatar': avatar,
    });
    final stored = body is Map ? body['avatar'] : null;
    if (stored is! Map) {
      throw const RemotePlanException(PlanErrorCategory.server);
    }
    return {
      for (final e in stored.entries)
        if (e.value is String) '${e.key}': e.value as String,
    };
  }

  /// One RPC call; refreshes the session once on 401. Returns the body of
  /// a successful reply.
  Future<Object?> _call(String function, Map<String, Object?> params) async {
    final token = await _tokens.accessToken();
    if (token == null) {
      throw const RemotePlanException(PlanErrorCategory.auth);
    }
    var response = await _send(function, params, token);
    if (response.statusCode == 401) {
      final fresh = await _tokens.refresh();
      if (fresh == null) {
        throw const RemotePlanException(PlanErrorCategory.auth);
      }
      response = await _send(function, params, fresh);
      if (response.statusCode == 401) {
        throw const RemotePlanException(PlanErrorCategory.auth);
      }
    }
    if (!response.isSuccess) {
      throw RemotePlanException(categoryFor(response));
    }
    return response.body;
  }

  Future<RpcResponse> _send(
    String function,
    Map<String, Object?> params,
    String token,
  ) async {
    try {
      return await _rpc.call(function, params, accessToken: token);
    } on RpcTransportException {
      throw const RemotePlanException(PlanErrorCategory.offline);
    } on RemotePlanException {
      rethrow;
    } on Object {
      throw const RemotePlanException(PlanErrorCategory.server);
    }
  }

  /// Category of a failed reply: the PostgREST error `code` first, then the
  /// HTTP status.
  static PlanErrorCategory categoryFor(RpcResponse r) {
    final body = r.body;
    final code = body is Map ? body['code'] : null;
    switch (code) {
      case '40001':
        return PlanErrorCategory.conflict;
      case '42501':
        return PlanErrorCategory.forbidden;
      case '22023':
        return PlanErrorCategory.invalid;
    }
    return switch (r.statusCode) {
      401 => PlanErrorCategory.auth,
      403 => PlanErrorCategory.forbidden,
      400 => PlanErrorCategory.invalid,
      _ => PlanErrorCategory.server,
    };
  }
}
