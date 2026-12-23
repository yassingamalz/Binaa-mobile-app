// Golden screenshots of BK-064 (CLAUDE.md section 6): a skill world opened
// from C02, inside the child shell (rail D68 B).
// - world_list (shapes & colours, a row of twelve games) and world_empty
//   (focus, with a plan of one shape game): 2 languages x 5 devices x landscape = 20 (D8)
// - world_list in low-stimulation and high-contrast mode: ipad11 and
//   iphone landscape, 2 languages = 8
// - world_list_played: the "played today" check on one card (user
//   decision 2026-12-19): ipad11 and iphone landscape, 2 languages = 4
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk064_golden_test.dart
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  const screens = {
    'world_list': SkillWorld.shapesColours,
    'world_empty': SkillWorld.focus,
  };

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required String languageCode,
    required SkillWorld world,
    BinaaThemeMode themeMode = BinaaThemeMode.standard,
  }) async {
    setDevice(tester, device, Orientation.landscape);
    await openWorld(
      tester,
      Locale(languageCode),
      world,
      themeMode: themeMode,
      assigned: world == SkillWorld.focus ? onlyShapes : manyVisIds,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final MapEntry(key: screen, value: world) in screens.entries) {
    for (final languageCode in ['ar', 'en']) {
      for (final device in testDevices) {
        final name = 'BK-064_${screen}_${languageCode}_${device.id}_landscape';
        testWidgets(
          name,
          (tester) => golden(
            tester,
            name: name,
            device: device,
            languageCode: languageCode,
            world: world,
          ),
        );
      }
    }
  }

  final modeDevices = testDevices.where(
    (d) => d.id == 'ipad11' || d.id == 'iphone',
  );
  const modes = {
    'lowstim': BinaaThemeMode.lowStimulation,
    'highcontrast': BinaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    for (final languageCode in ['ar', 'en']) {
      for (final device in modeDevices) {
        final name =
            'BK-064_world_list_${modeName}_${languageCode}_${device.id}_landscape';
        testWidgets(
          name,
          (tester) => golden(
            tester,
            name: name,
            device: device,
            languageCode: languageCode,
            world: SkillWorld.shapesColours,
            themeMode: mode,
          ),
        );
      }
    }
  }

  for (final languageCode in ['ar', 'en']) {
    for (final device in modeDevices) {
      final name =
          'BK-064_world_list_played_${languageCode}_${device.id}_landscape';
      testWidgets(name, (tester) async {
        setDevice(tester, device, Orientation.landscape);
        await openWorldWithResults(tester, Locale(languageCode), [
          finishedGame('ACT-MATCH_SHAPE-0001', playedTodayNow),
        ]);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });
    }
  }
}
