// The second and third games in the app player (BK-057 "Match identical
// objects", BK-059 "Sort objects into categories"): behaviour and golden
// screenshots (CLAUDE.md section 6), landscape (D8), questions fixed
// (seed 3).
// - first question: 2 games x 2 languages x 5 devices = 20
// - right answer, try again, help, answer shown: iphone and ipad11,
//   2 games x 2 languages = 32
// - girl, low-stimulation and high-contrast: iphone, 2 games x 2
//   languages = 12
// Files in test/goldens/. Regenerate with:
//   flutter test --update-goldens test/bk057_059_engines_test.dart
import 'package:benaa_app/src/choice/child_gender.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

const _games = {
  'BK-057': (
    activity: 'ACT-MATCH_SHAPE-0001',
    ar: 'اختر الشكل المطابق',
    arGirl: 'اختاري الشكل المطابق',
    en: 'Find the same one',
    audio: 'instr_match_identical',
  ),
  'BK-059': (
    activity: 'ACT-SORT_COLOR-0001',
    ar: 'ضع كل شكل في سلة لونه',
    arGirl: 'ضعي كل شكل في سلة لونه',
    en: 'Put each shape in the basket of its colour',
    audio: 'instr_sort_color',
  ),
};

Future<void> _shot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

typedef _Step = Future<void> Function(WidgetTester tester);

final Map<String, _Step> _states = {
  'correct': (tester) async {
    await tester.tap(answerCard(currentAnswer(tester).right));
    await tester.pump();
    await precacheAll(tester);
  },
  'try_again': (tester) async {
    await tester.tap(answerCard(currentAnswer(tester).wrong.first));
    await tester.pump(const Duration(milliseconds: 700));
  },
  'hint': (tester) async {
    await tester.tap(find.byKey(const Key('playerHint')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('playerHint')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  },
  'model': (tester) async {
    for (var i = 0; i < 3; i++) {
      final wrong = currentAnswer(tester).wrong;
      final visible = wrong.where(
        (id) =>
            tester.widget<AnswerCard>(answerCard(id)).state !=
            AnswerCardState.hidden,
      );
      await tester.tap(answerCard(visible.first), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 1600));
    }
    await tester.pump(const Duration(milliseconds: 600));
  },
};

void main() {
  setUpAll(loadTestFonts);

  for (final MapEntry(key: bk, value: g) in _games.entries) {
    group(bk, () {
      testWidgets('instruction text and voice, boy and girl', (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        final boy = await pumpPlayer(
          tester,
          const Locale('ar'),
          activityId: g.activity,
        );
        expect(find.text(g.ar), findsOneWidget);
        expect(
          boy.voice.played.first,
          'assets/content/ar/audio/instr/${g.audio}.mp3',
        );
      });

      testWidgets('girl hears the feminine form', (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        final girl = await pumpPlayer(
          tester,
          const Locale('ar'),
          activityId: g.activity,
          gender: ChildGender.girl,
        );
        expect(find.text(g.arGirl), findsOneWidget);
        expect(
          girl.voice.played.first,
          'assets/content/ar/audio/instr/${g.audio}_girl.mp3',
        );
      });

      testWidgets('English text and voice', (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        final h = await pumpPlayer(
          tester,
          const Locale('en'),
          activityId: g.activity,
        );
        expect(find.text(g.en), findsOneWidget);
        expect(
          h.voice.played.first,
          'assets/content/en/audio/instr/${g.audio}.mp3',
        );
      });

      testWidgets('wrong then right, through to the end screen', (
        tester,
      ) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        final h = await pumpPlayer(
          tester,
          const Locale('ar'),
          activityId: g.activity,
        );
        final first = currentAnswer(tester);
        await tester.tap(answerCard(first.wrong.first));
        await tester.pump();
        expect(find.byKey(const Key('feedbackTryAgain')), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1600));
        for (var i = 0; i < 6; i++) {
          await tester.tap(answerCard(currentAnswer(tester).right));
          await waitFeedback(tester);
        }
        expect(find.byKey(const Key('completedView')), findsOneWidget);
        final results = [
          for (final e in h.sink.events)
            if (e.eventType == ResultEventType.trialResult)
              TrialResultPayload.fromJson(e.payload),
        ];
        expect(results, hasLength(6));
        expect(results.first.attempts, 2);
        expect(h.sink.events.last.payload['completed'], isTrue);
      });

      for (final device in testDevices) {
        testWidgets('layout fits, targets ≥ 64 dp on ${device.id}', (
          tester,
        ) async {
          setDevice(tester, device, Orientation.landscape);
          await pumpPlayer(tester, const Locale('ar'), activityId: g.activity);
          expect(layoutProblems(tester), isEmpty);
          for (final e in find.byType(AnswerCard).evaluate()) {
            final size = tester.getSize(find.byWidget(e.widget));
            expect(size.shortestSide, greaterThanOrEqualTo(64));
          }
        });
      }

      for (final lang in ['ar', 'en']) {
        for (final device in testDevices) {
          final name = '${bk}_play_${lang}_${device.id}_landscape';
          testWidgets(name, (tester) async {
            setDevice(tester, device, Orientation.landscape);
            await pumpPlayer(tester, Locale(lang), activityId: g.activity);
            await _shot(tester, name);
          });
        }
        for (final id in ['iphone', 'ipad11']) {
          for (final entry in _states.entries) {
            final name = '${bk}_${entry.key}_${lang}_${id}_landscape';
            testWidgets(name, (tester) async {
              setDevice(tester, _device(id), Orientation.landscape);
              await pumpPlayer(tester, Locale(lang), activityId: g.activity);
              await entry.value(tester);
              await _shot(tester, name);
            });
          }
        }
        final girl = '${bk}_play_girl_${lang}_iphone_landscape';
        testWidgets(girl, (tester) async {
          setDevice(tester, _device('iphone'), Orientation.landscape);
          await pumpPlayer(
            tester,
            Locale(lang),
            activityId: g.activity,
            gender: ChildGender.girl,
          );
          await _shot(tester, girl);
        });
        for (final (mode, label) in [
          (BenaaThemeMode.lowStimulation, 'low_stim'),
          (BenaaThemeMode.highContrast, 'high_contrast'),
        ]) {
          final name = '${bk}_play_${label}_${lang}_iphone_landscape';
          testWidgets(name, (tester) async {
            setDevice(tester, _device('iphone'), Orientation.landscape);
            await pumpPlayer(
              tester,
              Locale(lang),
              activityId: g.activity,
              mode: mode,
            );
            await _shot(tester, name);
          });
        }
      }
    });
  }
}
