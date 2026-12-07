// Golden screenshots of BK-102 (CLAUDE.md section 6): the splash A01 with
// the loading bar at 60 % (fixed animation time):
// - splash: 2 languages x 5 devices x portrait = 10 (phones portrait, D53)
// - splash on tablets in landscape (free, D53): tablet_android, ipad13,
//   2 languages = 4
// - splash in low-stimulation and high-contrast mode: iphone portrait,
//   2 languages = 4
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk102_golden_test.dart
import 'package:benaa_app/src/splash/splash_screen.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

/// Animation time of the screenshots: the bar at 60 %.
final Duration _at60 = SplashScreen.fillDuration * 0.6;

void main() {
  setUpAll(loadTestFonts);

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required Orientation orientation,
    required String languageCode,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
  }) async {
    setDevice(tester, device, orientation);
    await pumpSplash(
      tester,
      Locale(languageCode),
      themeMode: themeMode,
      elapsed: _at60,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('splashScreen')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      final name = 'BK-102_splash_${languageCode}_${device.id}_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: device,
          orientation: Orientation.portrait,
          languageCode: languageCode,
        ),
      );
    }
    for (final id in ['tablet_android', 'ipad13']) {
      final device = testDevices.firstWhere((d) => d.id == id);
      final name = 'BK-102_splash_${languageCode}_${id}_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: device,
          orientation: Orientation.landscape,
          languageCode: languageCode,
        ),
      );
    }
  }

  final iphone = testDevices.firstWhere((d) => d.id == 'iphone');
  const modes = {
    'lowstim': BenaaThemeMode.lowStimulation,
    'highcontrast': BenaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    for (final languageCode in ['ar', 'en']) {
      final name = 'BK-102_splash_${modeName}_${languageCode}_iphone_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: iphone,
          orientation: Orientation.portrait,
          languageCode: languageCode,
          themeMode: mode,
        ),
      );
    }
  }
}
