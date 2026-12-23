// Helpers for the identity tests (BK-040 – BK-044): the app as BinaaApp
// builds it, in the build with FICTIONAL accounts (FakeAuthRepository), so
// sign-in, consent, the adult gate, the specialist PIN and the settings can
// be driven like a user would.
import 'dart:math';

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/adult_gate_dialog.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/data/sync.dart';
import 'package:binaa_app/src/features/auth/fake_auth_repository.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:binaa_app/src/features/settings/device_data.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'pump_app.dart';

/// Child data "on the device" in memory: [events] are result events by
/// child; [unsent] of them are not sent yet.
class MemoryDeviceChildData implements DeviceChildData {
  MemoryDeviceChildData({
    Map<String, int>? events,
    this.unsent = 0,
    this.onSend,
  }) : events = events ?? {};

  /// What "send now" does; null = this build cannot send.
  Future<SendUnsentResult> Function()? onSend;
  int sends = 0;

  final Map<String, int> events;
  int unsent;
  int purges = 0;

  @override
  Future<int> unsentCount() async => unsent;

  @override
  Future<SendUnsentResult> sendUnsent() async {
    sends++;
    final result =
        await (onSend?.call() ??
            Future.value(const SendUnsentResult.notPossible()));
    if (result.possible) unsent = result.waiting;
    return result;
  }

  @override
  Future<void> purge() async {
    purges++;
    events.clear();
    unsent = 0;
  }
}

/// Everything a test may want to look at after pumping.
class IdentityHarness {
  IdentityHarness({
    FakeAuthRepository? repository,
    MemoryDeviceChildData? deviceData,
    MemoryChildGenderStore? genderStore,
    this.syncStatus = const SyncStatus(phase: SyncPhase.localOnly),
  }) : repository = repository ?? FakeAuthRepository(),
       deviceData = deviceData ?? MemoryDeviceChildData(),
       genderStore = genderStore ?? MemoryChildGenderStore();

  final FakeAuthRepository repository;
  final MemoryDeviceChildData deviceData;
  final MemoryChildGenderStore genderStore;

  /// What the sync card of S01 and A06 shows (BK-051); no database.
  final SyncStatus syncStatus;

  /// The provider container of the pumped app.
  late ProviderContainer container;
}

/// Pumps the app with accounts (fake mode) at [location] in [locale].
Future<IdentityHarness> pumpIdentityApp(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  String location = '/sign-in',
  IdentityHarness? harness,
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  BinaaFlavor flavor = BinaaFlavor.dev,
}) async {
  final h = harness ?? IdentityHarness();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            flavor: flavor,
            features: FeatureFlags.defaultsFor(flavor),
            authMode: BinaaAuthMode.fake,
          ),
        ),
        authRepositoryProvider.overrideWithValue(h.repository),
        deviceChildDataProvider.overrideWithValue(h.deviceData),
        childGenderStoreProvider.overrideWithValue(h.genderStore),
        adultGateRandomProvider.overrideWithValue(Random(7)),
        syncStatusProvider.overrideWith((ref) => Stream.value(h.syncStatus)),
        initialLocaleProvider.overrideWithValue(locale),
        initialComfortSettingsProvider.overrideWithValue(
          ComfortSettings.forMode(themeMode),
        ),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const BinaaRouterApp(),
    ),
  );
  h.container = ProviderScope.containerOf(
    tester.element(find.byType(BinaaRouterApp)),
  );
  await precacheImages(tester);
  await settle(tester);
  return h;
}

/// Signs in on A03 with a fictional account.
Future<void> signInAs(WidgetTester tester, String email) async {
  await tester.enterText(find.byKey(const Key('emailField')), email);
  await tester.enterText(
    find.byKey(const Key('passwordField')),
    FakeAuthRepository.demoPassword,
  );
  await tapVisible(tester, find.byKey(const Key('signInSubmit')));
}

/// Scrolls [finder] into view, taps it and settles.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

/// Taps the digits of [value] on the keypad.
Future<void> typeDigits(WidgetTester tester, String value) async {
  for (final d in value.split('')) {
    await tester.tap(find.byKey(Key('keypad_$d')).last);
    await tester.pump();
  }
}

/// The answer of the parental gate's sum on screen.
String gateAnswer(WidgetTester tester) {
  final text = tester
      .widget<Text>(find.byKey(const Key('adultGateQuestion')))
      .data!;
  final numbers = RegExp(r'\d+').allMatches(text).map((m) => m.group(0)!);
  return '${numbers.map(int.parse).reduce((a, b) => a + b)}';
}

/// Current router location.
String location(WidgetTester tester) =>
    GoRouterLocation.of(tester.element(find.byType(Navigator).first));

/// Small wrapper so tests need not import go_router themselves.
abstract final class GoRouterLocation {
  static String of(BuildContext context) =>
      router(context).state.uri.toString();

  static GoRouter router(BuildContext context) =>
      ProviderScope.containerOf(context, listen: false).read(routerProvider);
}

/// Boy on A-GENDER, then C01 (tablet in landscape goes straight in).
Future<void> chooseBoy(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('choiceCard_boy')));
  await settle(tester);
}

/// Waits until child mode opened: boy or girl of the child is read from the
/// encrypted cache first (BK-147), which needs real time. The test clock
/// stands still meanwhile, so the moving waves are the same on a slow
/// machine; with [until] it waits up to 5 seconds for that widget.
Future<void> settleChildMode(WidgetTester tester, {Finder? until}) async {
  for (var i = 0; i < (until == null ? 30 : 500); i++) {
    if (until != null && until.evaluate().isNotEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// Decodes every image on screen (logo), so goldens show the real assets.
Future<void> precacheImages(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
}
