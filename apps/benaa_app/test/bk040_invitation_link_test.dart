// BK-040 / BK-046: invitation links of the platform (binaa://invite?token=…)
// and accepting an invitation that has only the center's token. FICTIONAL
// accounts and a local fake server; no real data.
import 'dart:convert';
import 'dart:io';

import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/features/auth/auth_models.dart';
import 'package:benaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:benaa_app/src/features/auth/session.dart';
import 'package:benaa_app/src/features/auth/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

final _phone = testDevices.firstWhere((d) => d.id == 'iphone');
const _link = 'binaa://invite?token=${FakeAuthRepository.validInvitation}';

Future<void> _open(WidgetTester tester, String link) async {
  GoRouterLocation.router(tester.element(find.byType(Navigator).first))
      .go(link);
  await settle(tester);
}

class _MemoryStore implements SessionStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String session) async => value = session;

  @override
  Future<void> delete() async => value = null;
}

/// A small fake of Supabase Auth and PostgREST.
class _FakeSupabase {
  _FakeSupabase(this._server, {required this.userExists, this.refuse}) {
    _server.listen(_handle);
  }

  final HttpServer _server;
  final bool userExists;

  /// PostgREST error code of `accept_invitation`, or null to accept.
  final String? refuse;
  final List<String> calls = [];
  Map<String, dynamic>? acceptParams;

  String get url => 'http://127.0.0.1:${_server.port}';

  static String _part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

  Map<String, dynamic> get _session {
    final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    return {
      'access_token':
          '${_part({'alg': 'HS256', 'typ': 'JWT'})}.'
          '${_part({'sub': 'u-1', 'exp': exp})}.c2ln',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': exp,
      'refresh_token': 'fictional-refresh',
      'user': {
        'id': 'u-1',
        'aud': 'authenticated',
        'email': 'new.guardian@example.test',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-12-22T00:00:00Z',
      },
    };
  }

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    final body = await utf8.decoder.bind(request).join();
    calls.add(path);
    var status = 200;
    Object reply = <String, dynamic>{};
    if (path.endsWith('/signup')) {
      if (userExists) {
        status = 422;
        reply = {'code': 'user_already_exists', 'msg': 'exists'};
      } else {
        reply = _session;
      }
    } else if (path.endsWith('/token')) {
      reply = _session;
    } else if (path.endsWith('/rpc/accept_invitation')) {
      acceptParams = jsonDecode(body) as Map<String, dynamic>;
      if (refuse != null) {
        status = 400;
        reply = {'code': refuse, 'message': 'refused'};
      }
    } else if (path.endsWith('/rpc/my_app_context')) {
      reply = {
        'displayName': 'Fictional Guardian',
        'roles': ['guardian'],
        'guardianChildren': <Object>[],
        'specialistChildren': <Object>[],
      };
    }
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(reply));
    await request.response.close();
  }
}

void main() {
  group('InvitationLink.fromAppLink', () {
    test('reads the token and optional values', () {
      final link = InvitationLink.fromAppLink(
        Uri.parse('binaa://invite?token=abc&email=a%40example.test'),
      );
      expect(link?.token, 'abc');
      expect(link?.toQuery(), {'invite': 'abc', 'email': 'a@example.test'});
    });

    test('refuses other hosts, other schemes and an empty token', () {
      for (final uri in [
        'binaa://settings?token=abc',
        'https://invite?token=abc',
        'binaa://invite?token=',
        'binaa://invite',
      ]) {
        expect(InvitationLink.fromAppLink(Uri.parse(uri)), isNull, reason: uri);
      }
    });

    test('the platforms register the same scheme and host', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(
        manifest,
        contains(
          'android:scheme="${InvitationLink.scheme}" '
          'android:host="${InvitationLink.host}"',
        ),
      );
      expect(
        manifest,
        contains('android.permission.INTERNET'),
        reason: 'release builds reach the backend',
      );
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        contains('<string>${InvitationLink.scheme}</string>'),
      );
    });
  });

  group('link opened in the app', () {
    testWidgets('signed out: the invitation form with the code', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester, location: '/welcome');
      await _open(tester, _link);
      expect(find.byKey(const Key('invitationCodeField')), findsOneWidget);
      expect(find.text(FakeAuthRepository.validInvitation), findsOneWidget);
    });

    testWidgets('signed in: the session stays, nothing is accepted', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'guardian@example.test');
      final before = h.container.read(sessionProvider).account;
      expect(before, isNotNull);
      await _open(tester, _link);
      expect(find.byKey(const Key('signInScreen')), findsNothing);
      expect(h.container.read(sessionProvider).account?.userId, before!.userId);
      expect(
        h.repository.invitations[FakeAuthRepository.validInvitation]!.used,
        isFalse,
      );
    });

    testWidgets('another binaa:// link only opens the welcome screen', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      await _open(tester, 'binaa://settings');
      expect(location(tester), AppRoute.welcome.path);
    });

    testWidgets('demo build without accounts: welcome', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpBenaaApp(tester, const Locale('en'));
      await _open(tester, _link);
      expect(location(tester), AppRoute.welcome.path);
    });
  });

  group('Supabase: invitation with only the token of the dashboard', () {
    Future<(_FakeSupabase, _MemoryStore, SupabaseAuthRepository)> start({
      bool userExists = false,
      String? refuse,
    }) async {
      HttpOverrides.global = null;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final backend = _FakeSupabase(
        server,
        userExists: userExists,
        refuse: refuse,
      );
      final store = _MemoryStore();
      final repo = SupabaseAuthRepository(
        url: backend.url,
        anonKey: 'fictional-anon-key',
        sessionStore: store,
      );
      return (backend, store, repo);
    }

    Future<AuthAccount> accept(SupabaseAuthRepository repo) =>
        repo.acceptInvitation(
          link: const InvitationLink(token: 'center-token'),
          email: 'new.guardian@example.test',
          password: 'new-pass-123',
        );

    test('new person: creates the account, then accepts the token', () async {
      final (backend, _, repo) = await start();
      final account = await accept(repo);
      expect(account.roles, {AdultRole.guardian});
      expect(backend.acceptParams, {'p_token': 'center-token'});
      expect(backend.calls.first, endsWith('/signup'));
      expect(backend.calls.where((c) => c.endsWith('/token')), isEmpty);
    });

    test('existing person: signs in, then accepts the token', () async {
      final (backend, _, repo) = await start(userExists: true);
      final account = await accept(repo);
      expect(account.roles, {AdultRole.guardian});
      expect(backend.calls.where((c) => c.endsWith('/token')), hasLength(1));
    });

    test('password recovery reaches the server', () async {
      final (backend, _, repo) = await start();
      await repo.requestPasswordReset('new.guardian@example.test');
      expect(backend.calls.single, endsWith('/recover'));
    });

    test('refused invitation: clear reason and signed out again', () async {
      final (_, store, repo) = await start(refuse: 'BNI02');
      await expectLater(
        accept(repo),
        throwsA(
          isA<AuthException>().having(
            (e) => e.failure,
            'failure',
            AuthFailure.invitationUsed,
          ),
        ),
      );
      expect(await repo.accessToken(), isNull);
      expect(store.value, isNull);
    });
  });
}
