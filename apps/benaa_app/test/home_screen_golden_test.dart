// Golden screenshots of the home screen (BK-029, CLAUDE.md section 6):
// 2 languages x 5 devices x 2 orientations = 20 files in test/goldens/.
// Regenerate with: flutter test --update-goldens
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      for (final orientation in Orientation.values) {
        final name =
            'BK-029_home_${languageCode}_${device.id}_${orientation.name}';
        testWidgets(name, (tester) async {
          setDevice(tester, device, orientation);
          await pumpBenaaApp(tester, Locale(languageCode));
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
  }
}
