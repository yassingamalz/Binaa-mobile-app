// Golden screenshots of the wave-B2 child pages (CLAUDE.md section 6):
// - C03 today, C07 achievements, C08 rewards, C09 my progress: 2
//   languages x iphone and ipad11 landscape (D8) = 16
// - C03 done for today, C04 details: Arabic, iphone and ipad11 = 4
// - C08 in low-stimulation and high-contrast mode: Arabic ipad11 = 2
// Files in test/goldens/ (generated on CI, never on Windows). Regenerate
// with: flutter test --update-goldens test/bk063_067_golden_test.dart
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk063_helpers.dart';
import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  String at(AppRoute route) =>
      route.location(childRef: demoChildProfile.childRef);

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required String languageCode,
    required String location,
    required String screenKey,
    BinaaThemeMode themeMode = BinaaThemeMode.standard,
    bool allDone = false,
  }) async {
    setDevice(tester, device, Orientation.landscape);
    await pumpChildApp(
      tester,
      locale: Locale(languageCode),
      location: location,
      themeMode: themeMode,
      stored: [
        if (allDone)
          for (final id in todayIds) finishedGame(id, playedTodayNow),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(Key(screenKey)), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  final devices = [
    for (final id in ['iphone', 'ipad11'])
      testDevices.firstWhere((d) => d.id == id),
  ];
  final pages = {
    'C03_today': (AppRoute.todayActivities, 'todayActivitiesScreen'),
    'C07_achievements': (AppRoute.achievements, 'achievementsScreen'),
    'C08_rewards': (AppRoute.rewards, 'rewardsScreen'),
    'C09_progress': (AppRoute.progress, 'progressScreen'),
  };
  for (final MapEntry(key: page, value: (route, screenKey)) in pages.entries) {
    for (final languageCode in ['ar', 'en']) {
      for (final device in devices) {
        final name = 'BK-067_${page}_${languageCode}_${device.id}_landscape';
        testWidgets(
          name,
          (tester) => golden(
            tester,
            name: name,
            device: device,
            languageCode: languageCode,
            location: at(route),
            screenKey: screenKey,
          ),
        );
      }
    }
  }

  for (final device in devices) {
    final done = 'BK-063_C03_done_ar_${device.id}_landscape';
    testWidgets(
      done,
      (tester) => golden(
        tester,
        name: done,
        device: device,
        languageCode: 'ar',
        location: at(AppRoute.todayActivities),
        screenKey: 'todayAllDone',
        allDone: true,
      ),
    );
    final details = 'BK-065_C04_details_ar_${device.id}_landscape';
    testWidgets(
      details,
      (tester) => golden(
        tester,
        name: details,
        device: device,
        languageCode: 'ar',
        location: AppRoute.activityDetails
            .location(childRef: demoChildProfile.childRef)
            .replaceFirst(':activityId', todayIds.first),
        screenKey: 'activityDetailsScreen',
      ),
    );
  }

  const modes = {
    'lowstim': BinaaThemeMode.lowStimulation,
    'highcontrast': BinaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    final name = 'BK-067_C08_rewards_${modeName}_ar_ipad11_landscape';
    testWidgets(
      name,
      (tester) => golden(
        tester,
        name: name,
        device: devices.last,
        languageCode: 'ar',
        location: at(AppRoute.rewards),
        screenKey: 'rewardsScreen',
        themeMode: mode,
      ),
    );
  }
}
