// Golden screenshots of BK-103 part 2 (CLAUDE.md section 6): the picker
// A04 in portrait (reference BK-103_02, three cards, D57) and the portrait
// coming-soon page of the parent and specialist cards, waves at a fixed
// phase:
// - picker: 2 languages x 5 devices x portrait = 10 (phones portrait, D53)
// - picker page 2 (Specialist card, free slot below): iphone and ipad11
//   portrait, 2 languages = 4
// - picker on tablets in landscape (free, D53): tablet_android, ipad13,
//   2 languages = 4
// - picker in low-stimulation and high-contrast mode: iphone portrait,
//   2 languages = 4
// - portrait coming-soon page: iphone portrait, 2 languages = 2
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk103_picker_golden_test.dart
import 'package:benaa_app/src/app.dart';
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
    required Orientation orientation,
    required String languageCode,
    BenaaThemeMode themeMode = BenaaThemeMode.standard,
    bool secondPage = false,
  }) async {
    setDevice(tester, device, orientation);
    await pumpBenaaApp(
      tester,
      Locale(languageCode),
      startScreen: BenaaStartScreen.picker,
      themeMode: themeMode,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
    if (secondPage) {
      await showPickerCard(tester, 'specialist');
      expect(tester.takeException(), isNull);
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in testDevices) {
      final name = 'BK-103_picker_${languageCode}_${device.id}_portrait';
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
      final name = 'BK-103_picker_${languageCode}_${id}_landscape';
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
  for (final languageCode in ['ar', 'en']) {
    for (final id in ['iphone', 'ipad11']) {
      final name = 'BK-103_picker_page2_${languageCode}_${id}_portrait';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: testDevices.firstWhere((d) => d.id == id),
          orientation: Orientation.portrait,
          languageCode: languageCode,
          secondPage: true,
        ),
      );
    }
  }
  const modes = {
    'lowstim': BenaaThemeMode.lowStimulation,
    'highcontrast': BenaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    for (final languageCode in ['ar', 'en']) {
      final name = 'BK-103_picker_${modeName}_${languageCode}_iphone_portrait';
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

  for (final languageCode in ['ar', 'en']) {
    final name = 'BK-103_coming_soon_portrait_${languageCode}_iphone_portrait';
    testWidgets(name, (tester) async {
      setDevice(tester, iphone, Orientation.portrait);
      await pumpPortraitComingSoon(tester, Locale(languageCode));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('portraitComingSoonScreen')), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }
}
