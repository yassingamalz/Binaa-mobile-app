// BK-130: the games with another gesture (bubbles, colouring, build in
// steps) in the app player: start in ar and en on phone_small and ipad11,
// the calm mode, and one moment of play. Files in test/goldens/:
//   flutter test --update-goldens test/bk130_golden_test.dart
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const _activities = [
  'ACT-BUBBLES-0001',
  'ACT-BUBBLES-0002',
  'ACT-COLORING-0001',
  'ACT-COLORING-0002',
  'ACT-COLORING-0003',
  'ACT-BUILD_STEPS-0001',
  'ACT-BUILD_STEPS-0002',
  'ACT-BUILD_STEPS-0003',
];

/// One activity of each engine in the calm mode.
const _calm = ['ACT-BUBBLES-0002', 'ACT-COLORING-0002', 'ACT-BUILD_STEPS-0002'];

String _name(String id) => id.substring(4).toLowerCase().replaceAll('-', '_');

Future<void> _open(
  WidgetTester tester,
  String id,
  String device,
  String lang, {
  BinaaThemeMode mode = BinaaThemeMode.standard,
}) async {
  setDevice(
    tester,
    testDevices.firstWhere((d) => d.id == device),
    Orientation.landscape,
  );
  await pumpPlayer(tester, Locale(lang), activityId: id, mode: mode);
  expect(tester.takeException(), isNull);
  expect(layoutProblems(tester), isEmpty, reason: id);
}

Future<void> _golden(String name) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/BK-130_$name.png'),
);

/// Lets a part land or a bubble open.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadTestFonts);

  for (final id in _activities) {
    for (final device in ['phone_small', 'ipad11']) {
      for (final lang in ['ar', 'en']) {
        testWidgets('$id start ($device, $lang)', (tester) async {
          await _open(tester, id, device, lang);
          await _golden('${_name(id)}_${lang}_${device}_landscape');
        });
      }
    }
  }

  for (final id in _calm) {
    for (final device in ['phone_small', 'ipad11']) {
      testWidgets('$id calm mode ($device)', (tester) async {
        await _open(
          tester,
          id,
          device,
          'ar',
          mode: BinaaThemeMode.lowStimulation,
        );
        await _golden('${_name(id)}_calm_ar_${device}_landscape');
      });
    }
  }

  for (final (lang, device) in [('ar', 'phone_small'), ('en', 'ipad11')]) {
    testWidgets('during play ($device, $lang)', (tester) async {
      Future<void> tapKey(String key) async {
        await tester.tap(find.byKey(Key(key)), warnIfMissed: false);
        await _settle(tester);
      }

      await _open(tester, 'ACT-COLORING-0003', device, lang);
      final pots = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('coloringPot_'),
      );
      final parts = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('coloringPart_'),
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(pots.at(i + 1));
        await tester.pump();
        await tester.tap(parts.at(i), warnIfMissed: false);
        await _settle(tester);
      }
      await _golden('coloring_play_${lang}_${device}_landscape');

      await _open(tester, 'ACT-BUILD_STEPS-0002', device, lang);
      await tapKey('buildPart_pot');
      await tapKey('buildPart_soil');
      await _golden('build_steps_play_${lang}_${device}_landscape');
      await tapKey('buildPart_stem');
      await tapKey('buildPart_flower');
      await precacheAll(tester);
      await _golden('build_steps_done_${lang}_${device}_landscape');
      await waitFeedback(tester);
    });
  }
}
