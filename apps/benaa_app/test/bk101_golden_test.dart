// Golden screenshots of BK-101 (CLAUDE.md section 6): the generic
// coming-soon page (C-COMING) inside the child shell, with the restyled
// rail (floating panel, the tapped destination highlighted):
// - coming_soon: 2 languages x 5 devices x landscape = 10 (D8)
// - coming_soon in low-stimulation and high-contrast mode: ipad11
//   landscape, 2 languages = 4
// The page is opened by tapping "My progress" in the rail.
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk101_golden_test.dart
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required String languageCode,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
  }) async {
    setDevice(tester, device, Orientation.landscape);
    await pumpComingSoon(tester, Locale(languageCode), themeMode: themeMode);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('comingSoonScreen')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      final name = 'BK-101_coming_soon_${languageCode}_${device.id}_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: device,
          languageCode: languageCode,
        ),
      );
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
          'BK-101_coming_soon_${modeName}_${languageCode}_ipad11_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: ipad11,
          languageCode: languageCode,
          themeMode: mode,
        ),
      );
    }
  }
}
