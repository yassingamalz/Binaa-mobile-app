import 'package:benaa_core_models/benaa_core_models.dart';

import 'device_identity.dart';
import 'remote_result_api.dart';
import 'rpc_transport.dart';

/// The signed-in session as the sync needs it. The app adapts its auth
/// client (BK-040 – 044) to this; nothing here stores tokens.
abstract interface class SessionTokens {
  /// The current access token (JWT), or null when nobody is signed in.
  Future<String?> accessToken();

  /// Refreshes the session after a 401; returns the new access token, or
  /// null when the user must sign in again.
  Future<String?> refresh();
}

/// What the server needs to register this device (`register_device`).
final class DeviceDescription {
  const DeviceDescription({
    required this.platform,
    required this.appVersion,
    this.kind,
    this.centerId,
  });

  /// `android`, `ios`, `ipados` or `web`.
  final String platform;

  /// App version (`pubspec` version name).
  final String appVersion;

  /// `home` or `center_tablet`; null lets the server choose from the
  /// caller's role (staff → tablet, guardian → home).
  final String? kind;

  /// Needed only when the user has roles in more than one center.
  final String? centerId;
}

/// A [RemoteResultApi] that a sign-in change affects.
abstract interface class SessionBoundRemote {
  /// Forget anything tied to the previous session (e.g. the device
  /// registration check). Called on sign-in and sign-out.
  void sessionChanged();
}

/// [RemoteResultApi] over the Supabase RPCs `register_device` and
/// `ingest_events` (backend/supabase/migrations; docs/12 §9.2).
///
/// - Registers the device once per session before the first upload; an
///   `unknown_device` reply registers again and resends those events once
///   (safe: the server is idempotent by `eventId`, NFR-OFF-04).
/// - A 401 refreshes the session once and retries; when that fails, or no
///   one is signed in, the call fails with [UploadErrorCategory.auth] and
///   the events stay queued until sign-in.
/// - Errors are reduced to an [UploadErrorCategory]; no server message,
///   token or payload is kept or logged (CLAUDE.md §10).
class SupabaseRemoteResultApi implements RemoteResultApi, SessionBoundRemote {
  SupabaseRemoteResultApi({
    required RpcTransport transport,
    required this._tokens,
    required this._device,
    required this._description,
  }) : _rpc = transport;

  final RpcTransport _rpc;
  final SessionTokens _tokens;
  final DeviceIdentity _device;
  final DeviceDescription _description;

  bool _registered = false;

  /// True once `register_device` succeeded in this session.
  bool get isRegistered => _registered;

  @override
  void sessionChanged() => _registered = false;

  @override
  Future<UploadOutcome> upload(
    List<ResultEvent> events, {
    int? pendingAfter,
  }) async {
    if (events.isEmpty) return UploadOutcome();
    var token = await _tokens.accessToken();
    if (token == null) {
      throw const RemoteUploadException(UploadErrorCategory.auth);
    }
    final deviceId = await _device.id();
    if (!_registered) token = await _register(deviceId, token);

    final (outcome, unknownDevice, t) = await _ingest(
      deviceId,
      events,
      pendingAfter,
      token,
    );
    token = t;
    if (unknownDevice.isEmpty) return outcome;

    // The row is gone or was never there: register again, resend those.
    _registered = false;
    token = await _register(deviceId, token);
    final again = [
      for (final e in events)
        if (unknownDevice.contains(e.eventId)) e,
    ];
    final (second, stillUnknown, _) = await _ingest(
      deviceId,
      again,
      pendingAfter,
      token,
    );
    return UploadOutcome(
      stored: {...outcome.stored, ...second.stored},
      rejected: {...outcome.rejected, ...second.rejected},
      retryable: {...outcome.retryable, ...second.retryable, ...stillUnknown},
    );
  }

  /// Calls `register_device`; returns the (maybe refreshed) token.
  Future<String> _register(String deviceId, String token) async {
    final d = _description;
    final (response, t) = await _call('register_device', {
      'p_device_id': deviceId,
      'p_platform': d.platform,
      'p_app_version': d.appVersion,
      'p_kind': d.kind,
      'p_center': d.centerId,
    }, token);
    _throwUnlessSuccess(response);
    final body = response.body;
    final status = body is Map ? body['status'] : null;
    if (status == 'revoked') {
      // A revoked device must not upload; a person has to act (sign in on
      // a new installation or ask the center), as for an expired session.
      throw const RemoteUploadException(UploadErrorCategory.auth);
    }
    if (status is! String) {
      throw const RemoteUploadException(UploadErrorCategory.server);
    }
    _registered = true;
    return t;
  }

  /// Calls `ingest_events`; returns the outcome, the IDs answered with
  /// `unknown_device` and the (maybe refreshed) token.
  Future<(UploadOutcome, Set<String>, String)> _ingest(
    String deviceId,
    List<ResultEvent> events,
    int? pendingAfter,
    String token,
  ) async {
    final (response, t) = await _call('ingest_events', {
      'p_device_id': deviceId,
      'p_events': [for (final e in events) e.toJson()],
      'p_pending_after': pendingAfter,
    }, token);
    _throwUnlessSuccess(response);
    final (outcome, unknown) = parseIngestReply(response.body, events);
    return (outcome, unknown, t);
  }

  /// One RPC call; on 401 refreshes the session once and retries.
  Future<(RpcResponse, String)> _call(
    String function,
    Map<String, Object?> params,
    String token,
  ) async {
    var response = await _send(function, params, token);
    if (response.statusCode == 401) {
      final fresh = await _tokens.refresh();
      if (fresh == null) {
        throw const RemoteUploadException(UploadErrorCategory.auth);
      }
      token = fresh;
      response = await _send(function, params, token);
    }
    return (response, token);
  }

  Future<RpcResponse> _send(
    String function,
    Map<String, Object?> params,
    String token,
  ) async {
    try {
      return await _rpc.call(function, params, accessToken: token);
    } on RpcTransportException catch (e) {
      throw RemoteUploadException(switch (e.failure) {
        RpcFailure.offline => UploadErrorCategory.offline,
        RpcFailure.timeout => UploadErrorCategory.timeout,
      });
    } on RemoteUploadException {
      rethrow;
    } on Object {
      throw const RemoteUploadException(UploadErrorCategory.unknown);
    }
  }

  static void _throwUnlessSuccess(RpcResponse r) {
    if (r.isSuccess) return;
    throw RemoteUploadException(categoryForStatus(r.statusCode));
  }

  /// Category of a failed HTTP status.
  static UploadErrorCategory categoryForStatus(int status) => switch (status) {
    401 || 403 => UploadErrorCategory.auth,
    408 || 429 => UploadErrorCategory.server,
    >= 500 => UploadErrorCategory.server,
    _ => UploadErrorCategory.unknown,
  };

  /// Turns the `ingest_events` reply into an [UploadOutcome] for [sent].
  /// Returns also the IDs answered `unknown_device`. Throws
  /// [RemoteUploadException] (server) when the reply is malformed.
  static (UploadOutcome, Set<String>) parseIngestReply(
    Object? body,
    List<ResultEvent> sent,
  ) {
    final results = body is Map ? body['results'] : null;
    if (results is! List) {
      throw const RemoteUploadException(UploadErrorCategory.server);
    }
    final ids = {for (final e in sent) e.eventId};
    final stored = <String>{};
    final rejected = <String, String>{};
    final retryable = <String>{};
    final unknownDevice = <String>{};
    for (final r in results) {
      if (r is! Map) continue;
      final id = r['eventId'];
      if (id is! String || !ids.contains(id)) continue;
      switch (r['status']) {
        case 'accepted' || 'duplicate':
          stored.add(id);
        case 'rejected':
          final reason = r['reason'];
          if (reason == 'unknown_device') {
            unknownDevice.add(id);
          } else {
            rejected[id] = reason is String ? reason : 'rejected';
          }
        default:
          retryable.add(id);
      }
    }
    // IDs missing from the reply are retried by the worker.
    return (
      UploadOutcome(stored: stored, rejected: rejected, retryable: retryable),
      unknownDevice,
    );
  }
}
