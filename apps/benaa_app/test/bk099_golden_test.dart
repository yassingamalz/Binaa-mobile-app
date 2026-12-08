// Golden screenshots of BK-099 (CLAUDE.md section 6), replacing BK-095:
// C01 and C02 rebuilt on the new references, rail D68 B.
// - child_home, skills_world: 2 languages x 5 devices x landscape = 20 (D8)
// - both screens in low-stimulation and high-contrast mode: ipad11 and
//   iphone landscape, 2 languages = 16
// Files in test/goldens/. Regenerate with: flutter test --update-goldens
import 'package:benaa_app/src/app.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  const screens = {
    'child_home': BenaaStartScreen.childHome,
    'skills_world': BenaaStartScreen.skillsWorld,
  };

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required Orientation orientation,
    required String languageCode,
    required BenaaStartScreen startScreen,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
  }) async {
    setDevice(tester, device, orientation);
    await pumpBenaaApp(
      tester,
      Locale(languageCode),
      startScreen: startScreen,
      themeMode: themeMode,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final MapEntry(key: screen, value: startScreen) in screens.entries) {
    const orientations = [Orientation.landscape];
    for (final languageCode in ['ar', 'en']) {
      for (final device in testDevices) {
        for (final orientation in orientations) {
          final name =
              'BK-099_${screen}_${languageCode}_${device.id}_${orientation.name}';
          testWidgets(
            name,
            (tester) => golden(
              tester,
              name: name,
              device: device,
              orientation: orientation,
              languageCode: languageCode,
              startScreen: startScreen,
            ),
          );
        }
      }
    }
  }

  final modeDevices = testDevices.where(
    (d) => d.id == 'ipad11' || d.id == 'iphone',
  );
  const modes = {
    'lowstim': BenaaThemeMode.lowStimulation,
    'highcontrast': BenaaThemeMode.highContrast,
  };
  for (final MapEntry(key: screen, value: startScreen) in screens.entries) {
    for (final MapEntry(key: modeName, value: mode) in modes.entries) {
      for (final languageCode in ['ar', 'en']) {
        for (final device in modeDevices) {
          final name =
              'BK-099_${screen}_${modeName}_${languageCode}_${device.id}_landscape';
          testWidgets(
            name,
            (tester) => golden(
              tester,
              name: name,
              device: device,
              orientation: Orientation.landscape,
              languageCode: languageCode,
              startScreen: startScreen,
              themeMode: mode,
            ),
          );
        }
      }
    }
  }
}
