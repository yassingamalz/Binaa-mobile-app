// Golden screenshots of the first game (D71, CLAUDE.md section 6): the
// activity player C05 with the "Find the odd one out" engine (BK-055,
// shared play components BK-054) and the completed screen C06
// (references C05_01, C05_01b, C06_01). Child mode is landscape (D8).
// - first question: 2 languages x 5 devices = 10
// - completed: 2 languages x 5 devices = 10
// - right answer, try again, help (card faded), answer shown, pause:
//   iphone and ipad11, 2 languages = 20
// - girl: first question and completed, iphone, 2 languages = 4
// - low-stimulation and high-contrast mode: iphone, 2 languages = 4
// - the colour activity: iphone, 2 languages = 2
// The questions and the card order are fixed (seed 3).
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk055_golden_test.dart
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Future<void> _shot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

Future<void> _finish(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.tap(answerCard(currentOptions(tester).odd));
    await waitFeedback(tester);
  }
  await precacheAll(tester);
  await tester.pump(const Duration(seconds: 1));
}

typedef _Step = Future<void> Function(WidgetTester tester);

final Map<String, _Step> _states = {
  'correct': (tester) async {
    await tester.tap(answerCard(currentOptions(tester).odd));
    await tester.pump();
    await precacheAll(tester);
  },
  'try_again': (tester) async {
    await tester.tap(answerCard(currentOptions(tester).members.first));
    await tester.pump(const Duration(milliseconds: 700));
  },
  'hint': (tester) async {
    await tester.tap(find.byKey(const Key('playerHint')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('playerHint')));
    await tester.pump();
    // The fade starts on the first frame after the hint.
    await tester.pump(const Duration(milliseconds: 600));
  },
  'model': (tester) async {
    final o = currentOptions(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(answerCard(o.members[i % o.members.length]));
      await tester.pump(const Duration(milliseconds: 1600));
    }
    await tester.pump(const Duration(milliseconds: 600));
  },
  'pause': (tester) async {
    await tester.tap(find.byKey(const Key('playerPause')));
    await tester.pump(const Duration(milliseconds: 400));
  },
};

void main() {
  setUpAll(loadTestFonts);

  for (final lang in ['ar', 'en']) {
    for (final device in testDevices) {
      final play = 'BK-055_play_${lang}_${device.id}_landscape';
      testWidgets(play, (tester) async {
        setDevice(tester, device, Orientation.landscape);
        await pumpPlayer(tester, Locale(lang));
        await _shot(tester, play);
      });
      final done = 'BK-055_completed_${lang}_${device.id}_landscape';
      testWidgets(done, (tester) async {
        setDevice(tester, device, Orientation.landscape);
        await pumpPlayer(tester, Locale(lang));
        await _finish(tester);
        await _shot(tester, done);
      });
    }
    for (final id in ['iphone', 'ipad11']) {
      for (final entry in _states.entries) {
        final name = 'BK-055_${entry.key}_${lang}_${id}_landscape';
        testWidgets(name, (tester) async {
          setDevice(tester, _device(id), Orientation.landscape);
          await pumpPlayer(tester, Locale(lang));
          await entry.value(tester);
          await _shot(tester, name);
        });
      }
    }
    final girl = 'BK-055_play_girl_${lang}_iphone_landscape';
    testWidgets(girl, (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, Locale(lang), gender: ChildGender.girl);
      await _shot(tester, girl);
    });
    final girlDone = 'BK-055_completed_girl_${lang}_iphone_landscape';
    testWidgets(girlDone, (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, Locale(lang), gender: ChildGender.girl);
      await _finish(tester);
      await _shot(tester, girlDone);
    });
    for (final (mode, label) in [
      (BenaaThemeMode.lowStimulation, 'low_stim'),
      (BenaaThemeMode.highContrast, 'high_contrast'),
    ]) {
      final name = 'BK-055_play_${label}_${lang}_iphone_landscape';
      testWidgets(name, (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        await pumpPlayer(tester, Locale(lang), mode: mode);
        await _shot(tester, name);
      });
    }
    final colour = 'BK-055_play_colour_${lang}_iphone_landscape';
    testWidgets(colour, (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, Locale(lang), activityId: 'ACT-ODD_COLOR-0001');
      await _shot(tester, colour);
    });
  }
}
