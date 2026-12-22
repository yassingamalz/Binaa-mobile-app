import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:test/test.dart';

import 'support/plan_fixtures.dart';

/// Scripted [RpcTransport]: answers from [replies] in order (or [reply]),
/// records every call.
class _ScriptedRpc implements RpcTransport {
  final List<RecordedRpcCall> calls = [];
  final List<RpcResponse> replies = [];
  RpcResponse reply = const RpcResponse(200, null);
  RpcFailure? failWith;

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    calls.add(RecordedRpcCall(function, params, accessToken));
    final f = failWith;
    if (f != null) throw RpcTransportException(f);
    return replies.isNotEmpty ? replies.removeAt(0) : reply;
  }
}

void main() {
  late _ScriptedRpc rpc;
  late FakeSessionTokens tokens;
  late SupabaseRemotePlanApi api;

  setUp(() {
    rpc = _ScriptedRpc();
    tokens = FakeSessionTokens(refreshTo: 'token-2');
    api = SupabaseRemotePlanApi(transport: rpc, tokens: tokens);
  });

  Future<PlanErrorCategory?> failure(Future<Object?> f) async {
    try {
      await f;
      return null;
    } on RemotePlanException catch (e) {
      return e.category;
    }
  }

  test('fetch calls child_device_plan with p_child and parses it', () async {
    rpc.reply = RpcResponse(200, planJson());
    final s = await api.fetch(planChild);
    expect(s, planSnapshot());
    expect(rpc.calls.single.function, 'child_device_plan');
    expect(rpc.calls.single.params, {'p_child': planChild});
    expect(rpc.calls.single.accessToken, 'token-1');
  });

  test('saveComfort sends the expected row version and settings', () async {
    rpc.reply = const RpcResponse(200, {
      'soundOn': false,
      'soundVolume': 40,
      'animationOn': true,
      'lowStimulation': false,
      'highContrast': false,
      'rowVersion': 4,
    });
    final stored = await api.saveComfort(
      planChild,
      const PlanComfortSettings(soundOn: false, soundVolume: 40, rowVersion: 3),
    );
    expect(stored.rowVersion, 4);
    expect(stored.soundOn, isFalse);
    final c = rpc.calls.single;
    expect(c.function, 'set_child_comfort_settings');
    expect(c.params, {
      'p_child': planChild,
      'p_expected_row_version': 3,
      'p_settings': {
        'soundOn': false,
        'soundVolume': 40,
        'animationOn': true,
        'lowStimulation': false,
        'highContrast': false,
      },
    });
  });

  test('saveAvatar sends p_avatar and returns the stored avatar', () async {
    rpc.reply = const RpcResponse(200, {
      'avatar': {'hair': 'AV-HAIR-01'},
    });
    final stored = await api.saveAvatar(planChild, {'hair': 'AV-HAIR-01'});
    expect(stored, {'hair': 'AV-HAIR-01'});
    expect(rpc.calls.single.function, 'set_child_avatar');
    expect(rpc.calls.single.params, {
      'p_child': planChild,
      'p_avatar': {'hair': 'AV-HAIR-01'},
    });
  });

  test('no session: auth, nothing sent', () async {
    tokens.token = null;
    expect(await failure(api.fetch(planChild)), PlanErrorCategory.auth);
    expect(rpc.calls, isEmpty);
  });

  test('401 refreshes once and retries with the new token', () async {
    rpc.replies.addAll([
      const RpcResponse(401, {'code': 'PGRST301'}),
      RpcResponse(200, planJson()),
    ]);
    await api.fetch(planChild);
    expect(tokens.refreshes, 1);
    expect([for (final c in rpc.calls) c.accessToken], ['token-1', 'token-2']);
  });

  test('401 twice, or refresh fails: auth', () async {
    rpc.reply = const RpcResponse(401, {'code': 'PGRST301'});
    expect(await failure(api.fetch(planChild)), PlanErrorCategory.auth);
    expect(tokens.refreshes, 1);
    expect(rpc.calls, hasLength(2));

    tokens
      ..token = 'token-1'
      ..refreshTo = null;
    expect(await failure(api.fetch(planChild)), PlanErrorCategory.auth);
  });

  test('no reply: offline', () async {
    rpc.failWith = RpcFailure.offline;
    expect(await failure(api.fetch(planChild)), PlanErrorCategory.offline);
    rpc.failWith = RpcFailure.timeout;
    expect(
      await failure(api.saveAvatar(planChild, {'hair': 'x'})),
      PlanErrorCategory.offline,
    );
  });

  test('PostgREST error codes map to categories', () async {
    Future<PlanErrorCategory?> with_(int status, Object? body) {
      rpc.reply = RpcResponse(status, body);
      return failure(api.saveComfort(planChild, const PlanComfortSettings()));
    }

    expect(
      await with_(400, {'code': '40001', 'message': 'x'}),
      PlanErrorCategory.conflict,
    );
    expect(await with_(400, {'code': '42501'}), PlanErrorCategory.forbidden);
    expect(await with_(403, {'code': '42501'}), PlanErrorCategory.forbidden);
    expect(await with_(403, null), PlanErrorCategory.forbidden);
    expect(await with_(400, {'code': '22023'}), PlanErrorCategory.invalid);
    expect(await with_(400, {'code': 'XX000'}), PlanErrorCategory.invalid);
    expect(await with_(500, {'code': 'XX000'}), PlanErrorCategory.server);
    expect(await with_(404, {'code': 'PGRST202'}), PlanErrorCategory.server);
  });

  test('malformed success replies are server errors', () async {
    rpc.reply = const RpcResponse(200, {'nothing': true});
    expect(await failure(api.fetch(planChild)), PlanErrorCategory.server);
    expect(
      await failure(api.saveComfort(planChild, const PlanComfortSettings())),
      PlanErrorCategory.server,
    );
    expect(
      await failure(api.saveAvatar(planChild, const {})),
      PlanErrorCategory.server,
    );
  });

  test('the exception carries the category only', () {
    expect(
      const RemotePlanException(PlanErrorCategory.conflict).toString(),
      'RemotePlanException(conflict)',
    );
  });
}
