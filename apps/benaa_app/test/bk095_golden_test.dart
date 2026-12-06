// Golden screenshots of BK-095 (CLAUDE.md section 6), replacing BK-034:
// - welcome: 2 languages x 5 devices x 2 orientations = 20 (free, D8)
// - child_home, skills_world: 2 languages x 5 devices x landscape = 20 (D8)
// - child_home in low-stimulation and high-contrast mode: ipad11 landscape,
//   2 languages = 4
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
    'welcome': BenaaStartScreen.welcome,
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
    final orientations = startScreen == BenaaStartScreen.welcome
        ? Orientation.values
        : const [Orientation.landscape];
    for (final languageCode in ['ar', 'en']) {
      for (final device in testDevices) {
        for (final orientation in orientations) {
          final name =
              'BK-095_${screen}_${languageCode}_${device.id}_${orientation.name}';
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

  final ipad11 = testDevices.firstWhere((d) => d.id == 'ipad11');
  const modes = {
    'lowstim': BenaaThemeMode.lowStimulation,
    'highcontrast': BenaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    for (final languageCode in ['ar', 'en']) {
      final name =
          'BK-095_child_home_${modeName}_${languageCode}_ipad11_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: ipad11,
          orientation: Orientation.landscape,
          languageCode: languageCode,
          startScreen: BenaaStartScreen.childHome,
          themeMode: mode,
        ),
      );
    }
  }
}
