// "Recognize facial emotions" in the app player (BK-083,
// ENG.EMOTION_FACES, demo activity ACT-EMOTION_FACE-0001, word → face):
// behaviour and golden screenshots (CLAUDE.md section 6), landscape (D8),
// trials fixed (seed 3).
// - start: 2 languages x 5 devices = 10
// - correct, try again, hint, answer shown, completed: iphone and ipad11,
//   2 languages = 20
// - girl, low-stimulation and high-contrast: iphone, 2 languages = 6
// Files in test/goldens/. The goldens are generated on CI (Linux):
//   flutter test --update-goldens test/bk083_emotion_faces_test.dart
// Behaviour only (no goldens):
//   flutter test test/bk083_emotion_faces_test.dart --plain-name "BK-083 behaviour"
import 'dart:io';
import 'dart:math';

import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

const _activity = 'ACT-EMOTION_FACE-0001';
const _bk = 'BK-083';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

Finder _key(String key) => find.byKey(Key(key));

/// The trial on screen.
EmotionFacesTrial _trial(WidgetTester tester) =>
    tester
            .widget<EmotionFacesPlayArea>(find.byType(EmotionFacesPlayArea))
            .props
            .trial
        as EmotionFacesTrial;

/// The text of the emotion word chip.
String _word(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: _key('emotionWord'), matching: find.byType(Text)),
    )
    .data!;

AnswerCardState _state(WidgetTester tester, String optionId) =>
    tester.widget<AnswerCard>(answerCard(optionId)).state;

List<TrialResultPayload> _results(PlayerHarness h) => [
  for (final e in h.sink.events)
    if (e.eventType == ResultEventType.trialResult)
      TrialResultPayload.fromJson(e.payload),
];

Future<void> _tapRight(WidgetTester tester) async {
  await tester.tap(answerCard(_trial(tester).answerOptionId));
  await tester.pump();
}

Future<void> _tapWrong(WidgetTester tester, [int index = 0]) async {
  await tester.tap(answerCard(_trial(tester).distractors[index].optionId));
  await tester.pump();
}

Future<void> _finish(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await _tapRight(tester);
    await waitFeedback(tester);
  }
  await precacheAll(tester);
  await tester.pump(const Duration(seconds: 1));
}

/// Arabic word of [emotion] for [character] (content strings).
const Map<String, Map<String, String>> _arWords = {
  'happy': {'boy': 'سعيد', 'girl': 'سعيدة'},
  'sad': {'boy': 'حزين', 'girl': 'حزينة'},
  'angry': {'boy': 'غاضب', 'girl': 'غاضبة'},
  'scared': {'boy': 'خائف', 'girl': 'خائفة'},
  'surprised': {'boy': 'متفاجئ', 'girl': 'متفاجئة'},
  'calm': {'boy': 'هادئ', 'girl': 'هادئة'},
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
    await _tapRight(tester);
    await precacheAll(tester);
  },
  'try_again': (tester) async {
    await _tapWrong(tester);
    await tester.pump(const Duration(milliseconds: 700));
  },
  'hint': (tester) async {
    for (var i = 0; i < 2; i++) {
      await tester.tap(_key('playerHint'));
      await tester.pump();
    }
    // The fade starts on the first frame after the hint.
    await tester.pump(const Duration(milliseconds: 600));
  },
  'model': (tester) async {
    for (var i = 0; i < 3; i++) {
      await _tapWrong(tester, i % 2);
      await tester.pump(const Duration(milliseconds: 1600));
    }
    await tester.pump(const Duration(milliseconds: 600));
  },
  'completed': _finish,
};

void main() {
  setUpAll(loadTestFonts);

  group('$_bk behaviour', () {
    test('the activity loads and passes the engine checks', () async {
      final container = ProviderContainer(
        overrides: [
          contentReaderProvider.overrideWithValue(
            (path) async => File('$contentAssetRoot$path').readAsStringSync(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final loaded = await container.read(activityProvider(_activity).future);
      expect(loaded.preset, isA<EmotionFacesPreset>());
      expect(loaded.config.engineId, EmotionFacesPreset.id);
      expect(demoActivityIds, contains(_activity));
      expect(loaded.config.questionCount, 6);
      expect(loaded.content.items, hasLength(12));
      // Six trials of three faces of one character; no target twice in a
      // row.
      final trials = const EmotionFacesPreset().planTrials(
        loaded.config,
        loaded.content,
        Random(3),
      );
      expect(trials, hasLength(6));
      for (var i = 0; i < trials.length; i++) {
        final t = trials[i];
        expect(t.options, hasLength(3));
        expect(t.optionEmotions.values.toSet(), hasLength(3));
        expect(t.optionEmotions[t.answerOptionId], t.targetEmotion);
        if (i > 0) {
          expect(t.targetEmotion, isNot(trials[i - 1].targetEmotion));
        }
      }
      expect({for (final t in trials) t.character}, {'boy', 'girl'});
    });

    testWidgets('instruction and word in Arabic, both spoken', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      expect(find.text('اختر الوجه المناسب'), findsOneWidget);
      expect(find.byType(EmotionFacesPlayArea), findsOneWidget);
      expect(find.byType(AnswerCard), findsNWidgets(3));
      expect(_key('emotionWord'), findsOneWidget);
      expect(h.voice.played.where((p) => p.startsWith('assets/content/')), [
        'assets/content/ar/audio/instr/instr_emotion_face.mp3',
        startsWith('assets/content/ar/audio/words/emotion_'),
      ], reason: 'BK-119: the instruction, then the word of the question');
    });

    testWidgets('a girl child reads the feminine instruction', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
        gender: ChildGender.girl,
      );
      expect(find.text('اختاري الوجه المناسب'), findsOneWidget);
    });

    testWidgets('the Arabic word follows the character of each trial', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('ar'), activityId: _activity);
      final seen = <String>{};
      for (var i = 0; i < 6; i++) {
        final t = _trial(tester);
        seen.add(t.character);
        expect(_word(tester), _arWords[t.targetEmotion]![t.character]);
        // Every face of a trial is the same character.
        for (final o in t.options) {
          expect(o.itemId, startsWith('face_${t.character}_'));
        }
        await _tapRight(tester);
        await waitFeedback(tester);
      }
      expect(seen, {'boy', 'girl'});
    });

    testWidgets('English instruction and word', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('en'), activityId: _activity);
      expect(find.text('Pick the matching face'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        expect(_word(tester), _trial(tester).targetEmotion);
        await _tapRight(tester);
        await waitFeedback(tester);
      }
    });

    testWidgets('the right face: praise and a correct result', (tester) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      final t = _trial(tester);
      await _tapRight(tester);
      expect(_state(tester, t.answerOptionId), AnswerCardState.correct);
      expect(_key('feedbackPraise'), findsOneWidget);
      final r = _results(h).single;
      expect(r.attempts, 1);
      expect(r.itemId, t.targetItemId);
      await waitFeedback(tester);
      expect(_key('feedbackPraise'), findsNothing);
    });

    testWidgets('a wrong face: calm "try again", then "confused_with"', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('en'),
        activityId: _activity,
      );
      final t = _trial(tester);
      final wrong = t.distractors.first.optionId;
      await _tapWrong(tester);
      expect(_state(tester, wrong), AnswerCardState.tryAgain);
      expect(_key('feedbackTryAgain'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(
        EmotionFacesPreset.chosenEmotion(t, wrong),
        isNot(t.targetEmotion),
      );
      await tester.pump(const Duration(milliseconds: 1600));
      expect(_key('feedbackTryAgain'), findsNothing);
      expect(_trial(tester).answerOptionId, t.answerOptionId);
      await _tapRight(tester);
      final r = _results(h).single;
      expect(r.attempts, 2);
      expect(r.errorType, EmotionFacesPreset.confusedWith);
      expect(r.errorType, 'confused_with');
      // Which emotion the child chose instead (BK-083 follow-up).
      expect(r.errorDetail, EmotionFacesPreset.chosenEmotion(t, wrong));
      expect(r.chosenOptionId, t.answerOptionId);
      await waitFeedback(tester);
    });

    testWidgets('currentAnswer knows the emotion faces play area', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('ar'), activityId: _activity);
      final t = _trial(tester);
      final a = currentAnswer(tester);
      expect(a.right, t.answerOptionId);
      expect(a.wrong.toSet(), {for (final d in t.distractors) d.optionId});
    });

    testWidgets('the hint button steps the ladder to the answer shown', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      final t = _trial(tester);
      final d0 = t.distractors[0].optionId;
      final d1 = t.distractors[1].optionId;
      Future<void> hint() async {
        await tester.tap(_key('playerHint'));
        await tester.pump();
      }

      // Level 1: replay only (no audio yet), cards unchanged.
      await hint();
      expect(tester.takeException(), isNull);
      expect(_state(tester, d0), AnswerCardState.normal);
      expect(_state(tester, d1), AnswerCardState.normal);
      // Level 2: one wrong face fades.
      await hint();
      expect(_state(tester, d0), AnswerCardState.dimmed);
      expect(_state(tester, d1), AnswerCardState.normal);
      // Level 3: it goes, the other fades.
      await hint();
      expect(_state(tester, d0), AnswerCardState.hidden);
      expect(_state(tester, d1), AnswerCardState.dimmed);
      // Level 4: the answer is shown.
      await hint();
      expect(_state(tester, t.answerOptionId), AnswerCardState.modelled);
      expect(
        h.sink.events.where((e) => e.eventType == ResultEventType.hintShown),
        hasLength(4),
      );
      await _tapRight(tester);
      final r = _results(h).single;
      expect(r.outcome, TrialOutcome.modelled);
      expect(r.assisted, isTrue);
      await waitFeedback(tester);
    });

    testWidgets('after the configured wrong attempts the answer is shown', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      await pumpPlayer(tester, const Locale('ar'), activityId: _activity);
      final t = _trial(tester);
      for (var i = 0; i < 3; i++) {
        await _tapWrong(tester, i % 2);
        await tester.pump(const Duration(milliseconds: 1600));
      }
      expect(_state(tester, t.answerOptionId), AnswerCardState.modelled);
    });

    testWidgets('all six trials through to the completed screen', (
      tester,
    ) async {
      setDevice(tester, _device('iphone'), Orientation.landscape);
      final h = await pumpPlayer(
        tester,
        const Locale('ar'),
        activityId: _activity,
      );
      await _finish(tester);
      expect(_key('completedView'), findsOneWidget);
      final results = _results(h);
      expect(results, hasLength(6));
      expect(results.map((r) => r.attempts), everyElement(1));
      expect(
        h.sink.events.every((e) => e.engineId.value == 'ENG.EMOTION_FACES'),
        isTrue,
      );
      expect(h.sink.events.last.eventType, ResultEventType.activityEnded);
      expect(h.sink.events.last.payload['completed'], isTrue);
      expect(h.sink.events.last.payload['correct'], 6);
    });

    for (final lang in ['ar', 'en']) {
      for (final device in testDevices) {
        testWidgets('layout fits, faces ≥ 64 dp on ${device.id} ($lang)', (
          tester,
        ) async {
          setDevice(tester, device, Orientation.landscape);
          await pumpPlayer(tester, Locale(lang), activityId: _activity);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
          for (final o in _trial(tester).options) {
            expect(
              tester.getSize(answerCard(o.optionId)).shortestSide,
              greaterThanOrEqualTo(64),
            );
          }
          expect(tester.getSize(_key('emotionWord')).height, greaterThan(0));
          await _finish(tester);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty);
        });
      }
    }
  });

  group('$_bk goldens', () {
    for (final lang in ['ar', 'en']) {
      for (final device in testDevices) {
        final name = '${_bk}_start_${lang}_${device.id}_landscape';
        testWidgets(name, (tester) async {
          setDevice(tester, device, Orientation.landscape);
          await pumpPlayer(tester, Locale(lang), activityId: _activity);
          await _shot(tester, name);
        });
      }
      for (final id in ['iphone', 'ipad11']) {
        for (final entry in _states.entries) {
          final name = '${_bk}_${entry.key}_${lang}_${id}_landscape';
          testWidgets(name, (tester) async {
            setDevice(tester, _device(id), Orientation.landscape);
            await pumpPlayer(tester, Locale(lang), activityId: _activity);
            await entry.value(tester);
            await _shot(tester, name);
          });
        }
      }
      final girl = '${_bk}_start_girl_${lang}_iphone_landscape';
      testWidgets(girl, (tester) async {
        setDevice(tester, _device('iphone'), Orientation.landscape);
        await pumpPlayer(
          tester,
          Locale(lang),
          activityId: _activity,
          gender: ChildGender.girl,
        );
        await _shot(tester, girl);
      });
      for (final (mode, label) in [
        (BinaaThemeMode.lowStimulation, 'low_stim'),
        (BinaaThemeMode.highContrast, 'high_contrast'),
      ]) {
        final name = '${_bk}_try_again_${label}_${lang}_iphone_landscape';
        testWidgets(name, (tester) async {
          setDevice(tester, _device('iphone'), Orientation.landscape);
          await pumpPlayer(
            tester,
            Locale(lang),
            activityId: _activity,
            mode: mode,
          );
          await _states['try_again']!(tester);
          await _shot(tester, name);
        });
      }
    }
  });
}
