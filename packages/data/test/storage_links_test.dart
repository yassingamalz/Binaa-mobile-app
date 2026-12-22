import 'dart:convert';
import 'dart:io';

import 'package:binaa_data/binaa_data.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late HttpStorageLinks links;
  late Object? reply;
  var status = 200;
  HttpRequest? seen;
  Object? sentBody;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      seen = r;
      sentBody = jsonDecode(await utf8.decoder.bind(r).join());
      r.response.statusCode = status;
      r.response.write(jsonEncode(reply));
      await r.response.close();
    });
    links = HttpStorageLinks(
      baseUrl: Uri.parse('http://127.0.0.1:${server.port}/'),
      anonKey: 'anon',
    );
  });

  tearDown(() async {
    links.close();
    await server.close(force: true);
  });

  test('asks as the signed-in user and gives an absolute link', () async {
    status = 200;
    reply = {'signedURL': '/object/sign/docs/c/d/file.pdf?token=t'};
    final r = await links.sign('docs', 'c/d/file.pdf', accessToken: 'jwt');
    expect(seen!.uri.path, '/storage/v1/object/sign/docs/c/d/file.pdf');
    expect(seen!.headers.value('authorization'), 'Bearer jwt');
    expect(sentBody, {'expiresIn': 60});
    expect(
      '${r.body}',
      'http://127.0.0.1:${server.port}/storage/v1/object/sign/docs/c/d/file.pdf?token=t',
    );
  });

  test('refused or without a link: no success', () async {
    status = 400;
    reply = {'error': 'not_found'};
    expect(
      (await links.sign('docs', 'x', accessToken: 'j')).isSuccess,
      isFalse,
    );
    status = 200;
    reply = {'other': 1};
    expect(
      (await links.sign('docs', 'x', accessToken: 'j')).isSuccess,
      isFalse,
    );
  });

  test('no reply: offline', () async {
    await server.close(force: true);
    await expectLater(
      links.sign('docs', 'x', accessToken: 'j'),
      throwsA(isA<RpcTransportException>()),
    );
  });
}
