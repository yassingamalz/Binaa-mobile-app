import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Reply of one RPC call: HTTP status and the decoded JSON body (null when
/// the body is empty or not JSON).
final class RpcResponse {
  const RpcResponse(this.statusCode, this.body);

  final int statusCode;
  final Object? body;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

/// Why an RPC call did not get any reply.
enum RpcFailure {
  /// No connection (DNS, socket, TLS handshake).
  offline,

  /// No reply in time.
  timeout,
}

/// Thrown by an [RpcTransport] when no HTTP reply arrived.
class RpcTransportException implements Exception {
  const RpcTransportException(this.failure);

  final RpcFailure failure;

  @override
  String toString() => 'RpcTransportException(${failure.name})';
}

/// Calls a Postgres function exposed by the backend (Supabase / PostgREST
/// `POST /rest/v1/rpc/<function>`). Tests use a fake.
abstract interface class RpcTransport {
  /// Calls [function] with the named [params] as the signed-in user whose
  /// JWT is [accessToken]. Throws [RpcTransportException] when no reply
  /// arrived; any HTTP reply (also 4xx / 5xx) is returned.
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  });
}

/// [RpcTransport] over `dart:io` [HttpClient] against a Supabase project
/// (PostgREST RPC endpoint). No extra package needed.
///
/// [baseUrl] and [anonKey] come from the build configuration (the public
/// project URL and anon key, safe to ship because RLS protects every
/// table, docs/12 §7.2); nothing is hard-coded here. Nothing is logged:
/// request and reply bodies may hold result data.
class HttpRpcTransport implements RpcTransport {
  HttpRpcTransport({
    required Uri baseUrl,
    required this._anonKey,
    HttpClient? client,
    this.timeout = const Duration(seconds: 30),
  }) : _base = baseUrl,
       _client = client ?? HttpClient();

  final Uri _base;
  final String _anonKey;
  final HttpClient _client;

  /// Limit for the whole call (connect, send, reply).
  final Duration timeout;

  /// The endpoint URL of [function].
  Uri endpointFor(String function) {
    final path = _base.path.endsWith('/')
        ? _base.path.substring(0, _base.path.length - 1)
        : _base.path;
    return _base.replace(path: '$path/rest/v1/rpc/$function');
  }

  @override
  Future<RpcResponse> call(
    String function,
    Map<String, Object?> params, {
    required String accessToken,
  }) async {
    try {
      return await _send(function, params, accessToken).timeout(timeout);
    } on TimeoutException {
      throw const RpcTransportException(RpcFailure.timeout);
    } on SocketException {
      throw const RpcTransportException(RpcFailure.offline);
    } on HandshakeException {
      throw const RpcTransportException(RpcFailure.offline);
    } on HttpException {
      throw const RpcTransportException(RpcFailure.offline);
    }
  }

  Future<RpcResponse> _send(
    String function,
    Map<String, Object?> params,
    String accessToken,
  ) async {
    final request = await _client.postUrl(endpointFor(function));
    request.headers
      ..contentType = ContentType.json
      ..set('apikey', _anonKey)
      ..set(HttpHeaders.authorizationHeader, 'Bearer $accessToken')
      ..set(HttpHeaders.acceptHeader, 'application/json');
    request.add(utf8.encode(jsonEncode(params)));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    Object? body;
    if (text.isNotEmpty) {
      try {
        body = jsonDecode(text);
      } on FormatException {
        body = null;
      }
    }
    return RpcResponse(response.statusCode, body);
  }

  /// Closes the underlying client.
  void close() => _client.close(force: true);
}
