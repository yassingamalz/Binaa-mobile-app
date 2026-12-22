// BK-040: sign-in by invitation and the role-based picker (FR-ID-01 –
// FR-ID-05, FR-ID-11; D22). FICTIONAL accounts of FakeAuthRepository.
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

final _phone = testDevices.firstWhere((d) => d.id == 'iphone');

Future<void> _invite(
  WidgetTester tester, {
  required String email,
  required String code,
  String password = 'new-pass-123',
}) async {
  await tapVisible(tester, find.byKey(const Key('invitationLink')));
  await tester.enterText(find.byKey(const Key('emailField')), email);
  await tester.enterText(find.byKey(const Key('invitationCodeField')), code);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
  await tester.enterText(
    find.byKey(const Key('confirmPasswordField')),
    password,
  );
  await tapVisible(tester, find.byKey(const Key('signInSubmit')));
}

void main() {
  // Real fonts: the layout checks on small phones need their widths.
  setUpAll(loadTestFonts);

  group('auth mode per build', () {
    test('no backend and no request: demo flow without accounts', () {
      expect(
        AppConfig.authModeFor(flavor: BinaaFlavor.dev, backendUrl: ''),
        BinaaAuthMode.demo,
      );
      expect(AppConfig.dev().authMode, BinaaAuthMode.demo);
    });
    test('BINAA_AUTH=fake works in dev only', () {
      expect(
        AppConfig.authModeFor(
          flavor: BinaaFlavor.dev,
          backendUrl: '',
          requested: 'fake',
        ),
        BinaaAuthMode.fake,
      );
      expect(
        AppConfig.authModeFor(
          flavor: BinaaFlavor.prod,
          backendUrl: '',
          requested: 'fake',
        ),
        BinaaAuthMode.demo,
      );
    });
    test('a backend URL means Supabase sign-in', () {
      expect(
        AppConfig.authModeFor(
          flavor: BinaaFlavor.staging,
          backendUrl: 'https://project.example.test',
        ),
        BinaaAuthMode.supabase,
      );
    });
  });

  testWidgets('demo build: welcome "get started" still opens the picker '
      'without sign-in', (tester) async {
    setDevice(tester, _phone, Orientation.portrait);
    await pumpBinaaApp(tester, const Locale('en'));
    await tester.tap(find.byKey(const Key('getStartedButton')));
    await settle(tester);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
  });

  group('with accounts', () {
    testWidgets('signed out: welcome and child routes lead to sign-in', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester, location: '/child/c-demo-0001/home');
      expect(find.byKey(const Key('signInScreen')), findsOneWidget);
      expect(find.byKey(const Key('childHomeScreen')), findsNothing);
    });

    testWidgets('wrong password shows a non-revealing error', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      await tester.enterText(
        find.byKey(const Key('emailField')),
        'guardian@example.test',
      );
      await tester.enterText(find.byKey(const Key('passwordField')), 'nope');
      await tapVisible(tester, find.byKey(const Key('signInSubmit')));
      expect(
        find.text('The email or password is not correct.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('signInScreen')), findsOneWidget);
    });

    testWidgets('there is no sign-up form without an invitation', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      expect(find.byKey(const Key('confirmPasswordField')), findsNothing);
      expect(
        find.text(
          'Accounts are created only with an invitation from the center.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('password recovery never says whether the account exists', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await tapVisible(tester, find.byKey(const Key('forgotPasswordLink')));
      await tester.enterText(
        find.byKey(const Key('emailField')),
        'nobody@example.test',
      );
      await tapVisible(tester, find.byKey(const Key('signInSubmit')));
      expect(find.byKey(const Key('signInInfo')), findsOneWidget);
      expect(h.repository.resetRequests, ['nobody@example.test']);
    });

    testWidgets('a valid invitation creates the account once; used and '
        'expired invitations are rejected', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await _invite(
        tester,
        email: 'used@example.test',
        code: FakeAuthRepository.usedInvitation,
      );
      expect(
        find.text(
          'This invitation was already used. Sign in, or ask the center for a new invitation.',
        ),
        findsOneWidget,
      );

      await tapVisible(tester, find.byKey(const Key('backToSignInLink')));
      await _invite(
        tester,
        email: 'late@example.test',
        code: FakeAuthRepository.expiredInvitation,
      );
      expect(
        find.text('This invitation has expired. Ask the center for a new one.'),
        findsOneWidget,
      );

      await tapVisible(tester, find.byKey(const Key('backToSignInLink')));
      await _invite(
        tester,
        email: 'new.guardian@example.test',
        code: FakeAuthRepository.validInvitation,
      );
      final session = h.container.read(sessionProvider);
      expect(session.account?.roles, {AdultRole.guardian});
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      expect(
        h.repository.invitations[FakeAuthRepository.validInvitation]!.used,
        isTrue,
      );
    });

    testWidgets('an invitation link opens the invitation form pre-filled', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(
        tester,
        location:
            '/sign-in?invite=${FakeAuthRepository.validInvitation}'
            '&email=new.guardian@example.test',
      );
      expect(find.byKey(const Key('invitationCodeField')), findsOneWidget);
      expect(find.text(FakeAuthRepository.validInvitation), findsOneWidget);
    });

    testWidgets('guardian: picker shows only the guardian cards (D22)', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      // Consent for the second child first, so sign-in opens the picker.
      await signInAs(tester, 'guardian@example.test');
      expect(find.byKey(const Key('consentScreen')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('consentDone')));
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      expect(find.byKey(const Key('pickerCard_skillBuilding')), findsOneWidget);
      expect(
        find.byKey(const Key('pickerCard_specialist'), skipOffstage: false),
        findsNothing,
      );
      // Skill Building lists only the linked children.
      await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
      await settle(tester);
      expect(find.byKey(const Key('guardianChildrenScreen')), findsOneWidget);
      expect(find.byKey(const Key('child_c-demo-0001')), findsOneWidget);
      expect(find.byKey(const Key('child_c-demo-0002')), findsOneWidget);
      expect(find.byKey(const Key('child_c-demo-0003')), findsNothing);
      expect(h.container.read(sessionProvider).activeChild, isNull);
    });

    testWidgets('specialist only: straight to S01 (one role, FR-ID-04)', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      await signInAs(tester, 'specialist@example.test');
      expect(find.byKey(const Key('specialistScreen')), findsOneWidget);
    });

    testWidgets('two roles: one picker card per role (FR-ID-04)', (
      tester,
    ) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == 'ipad13'),
        Orientation.landscape,
      );
      await pumpIdentityApp(tester);
      await signInAs(tester, 'both@example.test');
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
      for (final area in ['skillBuilding', 'parent', 'specialist']) {
        expect(
          find.byKey(Key('pickerCard_$area'), skipOffstage: false),
          findsOneWidget,
        );
      }
    });

    testWidgets('admin only: "use the web dashboard" and sign out; no child '
        'or specialist route (FR-ID-05)', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'admin@example.test');
      expect(find.byKey(const Key('adminOnlyScreen')), findsOneWidget);
      expect(find.text('Use the web dashboard'), findsOneWidget);

      h.container.read(routerProvider).go('/specialist');
      await settle(tester);
      expect(find.byKey(const Key('adminOnlyScreen')), findsOneWidget);
      h.container.read(routerProvider).go('/picker');
      await settle(tester);
      expect(find.byKey(const Key('adminOnlyScreen')), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('signOutButton')));
      await tester.tap(find.byKey(const Key('signOutConfirm')));
      await settle(tester);
      expect(h.container.read(sessionProvider).signedIn, isFalse);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    });

    for (final (device, orientation) in [
      ('phone_small', Orientation.portrait),
      ('iphone', Orientation.portrait),
      ('ipad11', Orientation.portrait),
      ('ipad11', Orientation.landscape),
    ]) {
      for (final code in ['ar', 'en']) {
        testWidgets('specialist and admin: picker with an Admin card that only '
            'explains the web dashboard ($device ${orientation.name} $code)', (
          tester,
        ) async {
          setDevice(
            tester,
            testDevices.firstWhere((d) => d.id == device),
            orientation,
          );
          final h = await pumpIdentityApp(tester, locale: Locale(code));
          await signInAs(tester, 'lead@example.test');
          expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
          expect(
            find.byKey(const Key('pickerCard_specialist')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const Key('pickerCard_skillBuilding'),
              skipOffstage: false,
            ),
            findsNothing,
          );
          // The icon keeps clear of the title.
          expect(
            tester
                .getRect(find.byKey(const Key('pickerIcon_admin')))
                .overlaps(
                  tester.getRect(
                    find.byKey(const Key('pickerCardTitle_admin')),
                  ),
                ),
            isFalse,
          );

          await tester.tap(find.byKey(const Key('pickerCard_admin')));
          await settle(tester);
          expect(find.byKey(const Key('adminOnlyScreen')), findsOneWidget);
          expect(find.byKey(const Key('signOutButton')), findsNothing);
          expect(h.container.read(sessionProvider).activeChild, isNull);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('adultBackButton')));
          await settle(tester);
          expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
        });
      }
    }

    testWidgets('the admin role opens no child or parent route', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'lead@example.test');
      for (final path in [
        '/children',
        '/parent',
        '/choose',
        '/child/c-demo-0001/home',
      ]) {
        h.container.read(routerProvider).go(path);
        await settle(tester);
        expect(location(tester), '/picker', reason: path);
      }
    });

    test('Admin card only for accounts with the admin role', () {
      AuthAccount account(Set<AdultRole> roles) =>
          AuthAccount(userId: 'u', displayName: '', email: '', roles: roles);
      List<String> cards(Set<AdultRole> roles) => [
        for (final e in pickerEntriesFor(account(roles))) e.area.name,
      ];
      expect(cards({AdultRole.guardian, AdultRole.specialist}), [
        'skillBuilding',
        'parent',
        'specialist',
      ]);
      expect(cards({AdultRole.guardian, AdultRole.admin}), [
        'skillBuilding',
        'parent',
        'admin',
      ]);
      expect(cards(AdultRole.values.toSet()), [
        'skillBuilding',
        'parent',
        'specialist',
        'admin',
      ]);
    });

    testWidgets('without the admin role the dashboard page is closed', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'both@example.test');
      h.container.read(routerProvider).go('/dashboard-only');
      await settle(tester);
      expect(find.byKey(const Key('adminOnlyScreen')), findsNothing);
      expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    });

    testWidgets('session restore at start skips sign-in (FR-ID-11)', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      final h = IdentityHarness(
        repository: FakeAuthRepository(
          restoredEmail: 'specialist@example.test',
        ),
      );
      await pumpIdentityApp(tester, harness: h, location: '/splash');
      // The splash runs its loading bar, then restores the session.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await settle(tester);
      expect(find.byKey(const Key('specialistScreen')), findsOneWidget);
    });

    testWidgets('no stored session: the splash goes to the welcome', (
      tester,
    ) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester, location: '/splash');
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await settle(tester);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
      // "Get started" asks for sign-in first.
      await tester.tap(find.byKey(const Key('getStartedButton')));
      await settle(tester);
      expect(find.byKey(const Key('signInScreen')), findsOneWidget);
    });
  });

  test('BinaaStartScreen is unchanged for the demo flow', () {
    expect(BinaaStartScreen.values.first, BinaaStartScreen.splash);
  });

  group('orientation (D53)', () {
    late List<MethodCall> calls;
    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    List<Object?> orientations() => [
      for (final c in calls)
        if (c.method == 'SystemChrome.setPreferredOrientations') c.arguments,
    ];

    testWidgets('adult pages hold a phone in portrait', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      expect(orientations(), isNotEmpty);
      expect(orientations().last, ['DeviceOrientation.portraitUp']);
    });

    testWidgets('tablets stay free on adult pages', (tester) async {
      setDevice(
        tester,
        testDevices.firstWhere((d) => d.id == 'ipad11'),
        Orientation.landscape,
      );
      await pumpIdentityApp(tester);
      expect(orientations(), isEmpty);
    });
  });
}
