import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'rpc_transport.dart';

/// Short-lived links to private files of the backend's storage (BK-030:
/// documents shared with a family). Tests use a fake.
abstract interface class StorageLinks {
  /// Asks, as the signed-in user of [accessToken], for a link to [path] in
  /// [bucket] that works for [validFor]. The answer's body is the [Uri] on
  /// success. Throws [RpcTransportException] when no reply arrived.
  Future<RpcResponse> sign(
    String bucket,
    String path, {
    required String accessToken,
    Duration validFor,
  });
}

/// [StorageLinks] over `dart:io` against Supabase Storage
/// (`POST /storage/v1/object/sign/<bucket>/<path>`)
/// **[Unverified]**: no live project exists until D7. Who may open the file
/// is decided by the storage policies; nothing is logged.
class HttpStorageLinks implements StorageLinks {
  HttpStorageLinks({
    required Uri baseUrl,
    required this._anonKey,
    HttpClient? client,
    this.timeout = const Duration(seconds: 30),
  }) : _base = baseUrl.toString().replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? HttpClient();

  final String _base;
  final String _anonKey;
  final HttpClient _client;
  final Duration timeout;

  @override
  Future<RpcResponse> sign(
    String bucket,
    String path, {
    required String accessToken,
    Duration validFor = const Duration(minutes: 1),
  }) async {
    try {
      return await _sign(bucket, path, accessToken, validFor).timeout(timeout);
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

  Future<RpcResponse> _sign(
    String bucket,
    String path,
    String accessToken,
    Duration validFor,
  ) async {
    final object = [
      bucket,
      ...path.split('/'),
    ].map(Uri.encodeComponent).join('/');
    final request = await _client.postUrl(
      Uri.parse('$_base/storage/v1/object/sign/$object'),
    );
    request.headers
      ..contentType = ContentType.json
      ..set('apikey', _anonKey)
      ..set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
    request.add(utf8.encode(jsonEncode({'expiresIn': validFor.inSeconds})));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    Object? body;
    try {
      body = jsonDecode(text);
    } on FormatException {
      body = null;
    }
    final link = body is Map ? body['signedURL'] : null;
    if (link is String && link.startsWith('/')) {
      return RpcResponse(
        response.statusCode,
        Uri.parse('$_base/storage/v1$link'),
      );
    }
    // A success without a link is a failure for the caller.
    final code = response.statusCode;
    return RpcResponse(code >= 200 && code < 300 ? 502 : code, null);
  }

  /// Closes the underlying client.
  void close() => _client.close(force: true);
}
