import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:benaa_data/benaa_data.dart';
import 'package:test/test.dart';

/// HttpRpcTransport against a loopback HTTP server (no network needed).
void main() {
  late HttpServer server;
  late List<HttpRequest> seen;
  late List<String> bodies;
  late Future<void> Function(HttpRequest) handler;

  setUp(() async {
    seen = [];
    bodies = [];
    handler = (r) async {
      r.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'accepted': 0, 'results': <Object>[]}));
      await r.response.close();
    };
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      seen.add(r);
      bodies.add(await utf8.decoder.bind(r).join());
      await handler(r);
    });
  });
  tearDown(() => server.close(force: true));

  HttpRpcTransport transport({Duration timeout = const Duration(seconds: 5)}) =>
      HttpRpcTransport(
        baseUrl: Uri.parse('http://127.0.0.1:${server.port}/'),
        anonKey: 'anon-key-fictional',
        timeout: timeout,
      );

  test(
    'POSTs JSON to /rest/v1/rpc/<function> with apikey and bearer',
    () async {
      final t = transport();
      addTearDown(t.close);
      final r = await t.call('ingest_events', {
        'p_device_id': 'd',
        'p_events': [
          {'eventId': 'e1'},
        ],
        'p_pending_after': 0,
      }, accessToken: 'jwt-1');
      expect(r.statusCode, 200);
      expect((r.body! as Map)['accepted'], 0);
      final req = seen.single;
      expect(req.method, 'POST');
      expect(req.uri.path, '/rest/v1/rpc/ingest_events');
      expect(req.headers.value('apikey'), 'anon-key-fictional');
      expect(
        req.headers.value(HttpHeaders.authorizationHeader),
        'Bearer jwt-1',
      );
      expect(req.headers.contentType?.mimeType, 'application/json');
      expect(jsonDecode(bodies.single), {
        'p_device_id': 'd',
        'p_events': [
          {'eventId': 'e1'},
        ],
        'p_pending_after': 0,
      });
    },
  );

  test('error replies are returned with their status', () async {
    handler = (r) async {
      r.response
        ..statusCode = 401
        ..write('{"code":"PGRST301"}');
      await r.response.close();
    };
    final t = transport();
    addTearDown(t.close);
    final r = await t.call('ingest_events', {}, accessToken: 'x');
    expect(r.statusCode, 401);
    expect(r.isSuccess, isFalse);
  });

  test('non-JSON body gives a null body', () async {
    handler = (r) async {
      r.response
        ..statusCode = 502
        ..write('<html>bad gateway</html>');
      await r.response.close();
    };
    final t = transport();
    addTearDown(t.close);
    final r = await t.call('ingest_events', {}, accessToken: 'x');
    expect(r.statusCode, 502);
    expect(r.body, isNull);
  });

  test('slow server: timeout', () async {
    final release = Completer<void>();
    handler = (r) async {
      await release.future;
      await r.response.close();
    };
    final t = transport(timeout: const Duration(milliseconds: 200));
    addTearDown(t.close);
    addTearDown(() => release.isCompleted ? null : release.complete());
    await expectLater(
      t.call('ingest_events', {}, accessToken: 'x'),
      throwsA(
        isA<RpcTransportException>().having(
          (e) => e.failure,
          'failure',
          RpcFailure.timeout,
        ),
      ),
    );
  });

  test('nobody listening: offline', () async {
    final port = server.port;
    await server.close(force: true);
    final t = HttpRpcTransport(
      baseUrl: Uri.parse('http://127.0.0.1:$port'),
      anonKey: 'k',
      timeout: const Duration(seconds: 5),
    );
    addTearDown(t.close);
    await expectLater(
      t.call('ingest_events', {}, accessToken: 'x'),
      throwsA(
        isA<RpcTransportException>().having(
          (e) => e.failure,
          'failure',
          RpcFailure.offline,
        ),
      ),
    );
  });

  test('endpoint keeps a base path', () {
    final t = HttpRpcTransport(
      baseUrl: Uri.parse('https://example.invalid/sb/'),
      anonKey: 'k',
    );
    expect(
      t.endpointFor('ingest_events').toString(),
      'https://example.invalid/sb/rest/v1/rpc/ingest_events',
    );
    t.close();
  });
}
