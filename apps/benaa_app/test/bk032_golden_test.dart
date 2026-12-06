// Golden screenshots of BK-032 (CLAUDE.md section 6):
// - welcome: 2 languages x 5 devices x 2 orientations = 20 (free, D8)
// - child_home, skills_world: 2 languages x 5 devices x landscape = 20 (D8)
// Files in test/goldens/. Regenerate with: flutter test --update-goldens
import 'package:benaa_app/src/app.dart';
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

  for (final MapEntry(key: screen, value: startScreen) in screens.entries) {
    final orientations = startScreen == BenaaStartScreen.welcome
        ? Orientation.values
        : const [Orientation.landscape];
    for (final languageCode in ['ar', 'en']) {
      for (final device in testDevices) {
        for (final orientation in orientations) {
          final name =
              'BK-032_${screen}_${languageCode}_${device.id}_${orientation.name}';
          testWidgets(name, (tester) async {
            setDevice(tester, device, orientation);
            await pumpBenaaApp(
              tester,
              Locale(languageCode),
              startScreen: startScreen,
            );
            expect(tester.takeException(), isNull);
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$name.png'),
            );
          });
        }
      }
    }
  }
}
