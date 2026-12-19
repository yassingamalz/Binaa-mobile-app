// BK-044: settings A06 (language, sound, animation, low stimulation, high
// contrast, profile, help, about, sign out), language switch without
// restart, sign-out purges the cached child data (FR-LC-01, FR-ID-10,
// NFR-OFF-10).
import 'package:benaa_app/src/app/config/app_config.dart';
import 'package:benaa_app/src/app/providers.dart';
import 'package:benaa_app/src/data/sync.dart';
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:benaa_app/src/features/auth/session.dart';
import 'package:benaa_app/src/features/settings/device_data.dart';
import 'package:benaa_app/src/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';

final _phone = testDevices.firstWhere((d) => d.id == 'iphone');

Future<IdentityHarness> _signedInSettings(
  WidgetTester tester, {
  IdentityHarness? harness,
  String email = 'guardian@example.test',
}) async {
  final h = await pumpIdentityApp(tester, harness: harness);
  await signInAs(tester, email);
  h.container.read(routerProvider).go('/settings');
  await settle(tester);
  expect(find.byKey(const Key('settingsScreen')), findsOneWidget);
  return h;
}

void main() {
  test('hooks for the sync service: purge and session tokens', () async {
    final data = MemoryDeviceChildData(unsent: 2);
    final container = ProviderContainer(
      overrides: [deviceChildDataProvider.overrideWithValue(data)],
    );
    addTearDown(container.dispose);
    await container.read(signOutPurgeProvider)();
    expect(data.purges, 1);
    expect(data.unsent, 0);

    final repo = FakeAuthRepository();
    expect(await repo.accessToken(), isNull);
    await repo.signIn(
      email: 'guardian@example.test',
      password: FakeAuthRepository.demoPassword,
    );
    expect(await repo.accessToken(), isNotNull);
    expect(await repo.refreshAccessToken(), isNotNull);
    final tokens = AuthSessionTokens(repo);
    expect(await tokens.accessToken(), await repo.accessToken());
    expect(await tokens.refresh(), isNotNull);
    await repo.signOut();
    expect(await repo.accessToken(), isNull);
    expect(await tokens.accessToken(), isNull);

    // The fake / demo session sends nothing to a backend.
    final fake = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.dev().copyWith(authMode: BenaaAuthMode.fake),
        ),
        authSessionTokensOverride,
      ],
    );
    addTearDown(fake.dispose);
    expect(fake.read(sessionTokensProvider), isNull);
  });

  testWidgets('A06 has every item of docs/07 §2.1', (tester) async {
    setDevice(tester, _phone, Orientation.portrait);
    await _signedInSettings(tester);
    for (final key in [
      'settingsSound',
      'settingsAnimation',
      'settingsLowStimulation',
      'settingsHighContrast',
      'settingsProfile',
      'settingsAbout',
      'signOutButton',
    ]) {
      await tester.scrollUntilVisible(find.byKey(Key(key)), 200);
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    expect(find.text('Help'), findsOneWidget);
    expect(find.text('guardian@example.test'), findsOneWidget);
  });

  testWidgets('language switch flips RTL/LTR at once, no restart', (
    tester,
  ) async {
    setDevice(tester, _phone, Orientation.portrait);
    await _signedInSettings(tester);
    final before = tester.element(find.byKey(const Key('settingsScreen')));
    expect(Directionality.of(before), TextDirection.ltr);
    await tester.tap(find.byKey(const Key('languageAr')).first);
    await settle(tester);
    final after = tester.element(find.byKey(const Key('settingsScreen')));
    expect(Directionality.of(after), TextDirection.rtl);
    expect(find.text('الإعدادات'), findsOneWidget);
    // Same screen, same session: nothing restarted.
    expect(location(tester), '/settings');
  });

  testWidgets('comfort and sound switches change the app settings', (
    tester,
  ) async {
    setDevice(tester, _phone, Orientation.portrait);
    final h = await _signedInSettings(tester);
    for (final key in [
      'settingsSound',
      'settingsAnimation',
      'settingsLowStimulation',
      'settingsHighContrast',
    ]) {
      await tester.scrollUntilVisible(find.byKey(Key(key)), 100);
      await tester.tap(find.byKey(Key(key)));
      await settle(tester);
    }
    expect(h.container.read(appPreferencesProvider).soundOn, isFalse);
    expect(h.container.read(appPreferencesProvider).animationsOn, isFalse);
    expect(h.container.read(comfortSettingsProvider).lowStimulation, isTrue);
    expect(h.container.read(comfortSettingsProvider).highContrast, isTrue);
    final context = tester.element(find.byKey(const Key('settingsScreen')));
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
  });

  testWidgets('sign out warns about unsent results and purges the cached '
      'child data', (tester) async {
    setDevice(tester, _phone, Orientation.portrait);
    final h = IdentityHarness(
      deviceData: MemoryDeviceChildData(events: {'c-demo-0001': 5}, unsent: 2),
      genderStore: MemoryChildGenderStore(ChildGender.girl),
    );
    await _signedInSettings(tester, harness: h);
    await tester.scrollUntilVisible(
      find.byKey(const Key('signOutButton')),
      200,
    );
    await tapVisible(tester, find.byKey(const Key('signOutButton')));
    expect(find.byKey(const Key('signOutUnsentWarning')), findsOneWidget);

    // Cancel keeps everything.
    await tester.tap(find.byKey(const Key('signOutCancel')));
    await settle(tester);
    expect(h.deviceData.events, isNotEmpty);
    expect(h.container.read(sessionProvider).signedIn, isTrue);

    await tapVisible(tester, find.byKey(const Key('signOutButton')));
    await tester.tap(find.byKey(const Key('signOutConfirm')));
    await settle(tester);
    expect(h.deviceData.purges, 1);
    expect(h.deviceData.events, isEmpty);
    expect(await h.genderStore.load(), isNull);
    expect(h.container.read(sessionProvider).signedIn, isFalse);
    expect(h.repository.signOuts, 1);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
  });

  testWidgets('demo build: settings show no account and no sign-out', (
    tester,
  ) async {
    setDevice(tester, _phone, Orientation.portrait);
    await pumpBenaaApp(tester, const Locale('en'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BenaaRouterApp)),
    );
    container.read(routerProvider).go('/settings');
    await settle(tester);
    expect(find.text('Demo version – no account'), findsOneWidget);
    expect(find.byKey(const Key('signOutButton')), findsNothing);
  });
}
