import 'dart:math';

import 'package:binaa_engine_recall/binaa_engine_recall.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'recall_helpers.dart';

const _repeat = 'ACT-REPEAT_SEQUENCE-0001';
const _missing = 'ACT-WHAT_IS_MISSING-0001';

/// Play areas in landscape: 360x800 phone (with the character, and at full
/// width), iPhone, tablets.
const _playAreas = <String, Size>{
  '360x800 phone': Size(556, 141),
  '360x800 phone, full width': Size(730, 141),
  'iPhone': Size(527, 159),
  'Android tablet': Size(927, 433),
  'iPad 11': Size(862, 471),
};

/// All [parts] lie inside the play area and do not cover each other; the
/// buttons keep their 64 dp.
void _expectInside(WidgetTester tester, Size size, List<Finder> parts) {
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  final area = Rect.fromCenter(
    center: screen.center(Offset.zero),
    width: size.width,
    height: size.height,
  ).inflate(0.01);
  final rects = [for (final p in parts) tester.getRect(p)];
  for (var i = 0; i < rects.length; i++) {
    expect(area.contains(rects[i].topLeft), isTrue, reason: '${parts[i]}');
    expect(area.contains(rects[i].bottomRight), isTrue, reason: '${parts[i]}');
    for (var k = i + 1; k < rects.length; k++) {
      expect(rects[i].deflate(0.1).overlaps(rects[k]), isFalse);
    }
  }
  final button = find.byType(RecallActionButton);
  expect(tester.getRect(button).height, greaterThanOrEqualTo(63.9));
}

const _tick = Duration(milliseconds: 100);

void main() {
  final objects = contentSet('CS-OBJECTS-01');

  test('registry: both presets resolve their demo activity', () {
    final registry = EngineRegistry();
    registerRecallFamily(registry);
    expect(registry.engineIds, [
      RepeatSequencePreset.id,
      WhatIsMissingPreset.id,
    ]);
    expect(
      registry.resolve(activity(_repeat), objects),
      isA<RepeatSequencePreset>(),
    );
    expect(
      registry.resolve(activity(_missing), objects),
      isA<WhatIsMissingPreset>(),
    );
    expect(const RepeatSequencePreset().familyId, 'F6_RECALL');
    for (final id in [_repeat, _missing]) {
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        expect(strings(id, l).has('instruction'), isTrue);
      }
    }
  });

  group('ENG.REPEAT_SEQUENCE', () {
    const preset = RepeatSequencePreset();

    test('params errors: other modalities are not supported yet', () {
      expect(
        () => preset.validate(
          withParams(_repeat, {'modality': 'auditory'}),
          objects,
        ),
        dataError('engineParams.modality'),
      );
      expect(
        () => preset.validate(
          withParams(_repeat, {'direction': 'backward'}),
          objects,
        ),
        dataError('engineParams.direction'),
      );
      expect(
        () => preset.validate(
          withParams(_repeat, {'growWithinActivity': true}),
          objects,
        ),
        dataError('engineParams.growWithinActivity'),
      );
      expect(
        () => preset.validate(
          withParams(_repeat, {'playbackIntervalMs': 100}),
          objects,
        ),
        dataError('engineParams.playbackIntervalMs'),
      );
      expect(
        () => preset.validate(withParams(_repeat, {'padCount': 7}), objects),
        dataError('engineParams.padCount'),
      );
    });

    test('planTrials: deterministic, same pads, no pad twice in a row', () {
      final config = activity(_repeat);
      final a = preset.planTrials(config, objects, Random(3));
      final b = preset.planTrials(config, objects, Random(3));
      expect(a.length, config.questionCount);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].sequence, b[i].sequence);
        expect(a[i].padItems, a.first.padItems);
        expect(a[i].padItems, hasLength(4));
        expect(a[i].sequence, hasLength(3));
        for (var k = 1; k < a[i].sequence.length; k++) {
          expect(a[i].sequence[k], isNot(a[i].sequence[k - 1]));
        }
        for (final id in a[i].padItems) {
          expect(objects.item(id).tags['group'], 'animal');
        }
      }
    });

    test('evaluate: wrong_item_at, order_swap, omission', () {
      final t = RepeatSequenceTrial(
        padItems: const ['a', 'b', 'c', 'd'],
        sequence: const [0, 2, 1, 3],
        intervalMs: 1000,
      );
      expect(preset.answerOf(t), 'p1>p3>p2>p4');
      expect(preset.evaluate(t, 'p1>p3>p2>p4').correct, isTrue);
      expect(preset.evaluate(t, 'p1>p2>p3>p4').errorType, 'order_swap');
      final omit = preset.evaluate(t, 'p1>p2>p4>p1');
      expect(omit.errorType, 'omission');
      expect(omit.errorDetail, '2');
      final wrong = preset.evaluate(t, 'p1>p3>p1>p4');
      expect(wrong.errorType, 'wrong_item_at');
      expect(wrong.errorDetail, '3');
    });

    group('play area', () {
      final trial = RepeatSequenceTrial(
        padItems: const [
          'animal_cat',
          'animal_dog',
          'animal_fish',
          'animal_cow',
        ],
        sequence: const [2, 0, 3],
        intervalMs: 1000,
      );

      Widget area(
        List<String> chosen, {
        RunnerPhase phase = RunnerPhase.play,
        int hint = 0,
        bool rtl = false,
        bool hold = false,
      }) => Builder(
        builder: (context) => preset.buildPlayArea(
          context,
          playProps(
            trial: trial,
            content: objects,
            strings: strings(
              _repeat,
              rtl ? ContentLocale.ar : ContentLocale.en,
            ),
            phase: phase,
            hint: hint,
            hold: hold,
            onChoose: chosen.add,
          ),
        ),
      );

      Finder pad(int i) => find.byKey(Key('pad_p${i + 1}'));

      // BK-145 (C70): listen first, then watch.
      testWidgets('the demonstration waits while the question is said', (
        tester,
      ) async {
        Iterable<AnswerCard> lit() => tester
            .widgetList<AnswerCard>(find.byType(AnswerCard))
            .where((c) => c.state == AnswerCardState.modelled);
        Future<bool> lights(Duration time) async {
          for (var t = Duration.zero; t < time; t += _tick) {
            await tester.pump(_tick);
            if (lit().isNotEmpty) return true;
          }
          return false;
        }

        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen, hold: true));
        expect(await lights(const Duration(seconds: 6)), isFalse);
        await tester.tap(pad(trial.sequence.first), warnIfMissed: false);
        expect(chosen, isEmpty);
        await pumpArea(tester, (_) => area(chosen));
        expect(await lights(const Duration(seconds: 2)), isTrue);
        // A pause in the middle: dark, then from the beginning.
        await pumpArea(tester, (_) => area(chosen, hold: true));
        await tester.pump(_tick);
        expect(await lights(const Duration(seconds: 6)), isFalse);
        await pumpArea(tester, (_) => area(chosen));
        expect(await lights(const Duration(seconds: 2)), isTrue);
        expect(lit().single.key, Key('pad_p${trial.sequence.first + 1}'));
        await tester.pumpWidget(const SizedBox());
      });

      AnswerCard card(WidgetTester tester, int i) =>
          tester.widget<AnswerCard>(pad(i));

      Future<void> watchAll(WidgetTester tester, {double factor = 1}) async {
        await tester.pump(Duration(milliseconds: (4000 * factor).round()));
        await tester.pump();
      }

      testWidgets('watch, then your turn; taps reported once as one option', (
        tester,
      ) async {
        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen));
        expect(find.byKey(const Key('recallWatch')), findsOneWidget);
        expect(find.text('Watch'), findsOneWidget);
        // The first pad lights after a short pause; taps are closed.
        await tester.pump(const Duration(milliseconds: 350));
        expect(card(tester, 2).state, AnswerCardState.modelled);
        await tester.tap(pad(1), warnIfMissed: false);
        await watchAll(tester);
        expect(find.byKey(const Key('recallYourTurn')), findsOneWidget);
        for (var i = 0; i < 4; i++) {
          expect(tester.getSize(pad(i)).width, greaterThanOrEqualTo(64));
        }
        for (final p in [2, 0, 3]) {
          await tester.tap(pad(p));
          await tester.pump();
        }
        expect(chosen, ['p3>p1>p4']);
        expect(tester.takeException(), isNull);
      });

      for (final MapEntry(key: name, value: size) in _playAreas.entries) {
        testWidgets('$name: everything fits without scrolling (U16)', (
          tester,
        ) async {
          for (final rtl in [true, false]) {
            await tester.pumpWidget(const SizedBox());
            await pumpArea(
              tester,
              (_) => area([], rtl: rtl),
              rtl: rtl,
              size: size,
            );
            await watchAll(tester);
            expect(tester.takeException(), isNull);
            expect(find.byType(Scrollable), findsNothing);
            _expectInside(tester, size, [
              find.byKey(const Key('recallYourTurn')),
              find.byKey(const Key('recallReplay')),
              for (var i = 0; i < 4; i++) pad(i),
            ]);
            for (var i = 0; i < 4; i++) {
              expect(tester.getRect(pad(i)).width, greaterThanOrEqualTo(63.9));
            }
          }
        });
      }

      testWidgets('show me again replays and clears the taps', (tester) async {
        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen));
        await watchAll(tester);
        await tester.tap(pad(2));
        await tester.pump();
        final replay = find.byKey(const Key('recallReplay'));
        expect(find.text('Show me again'), findsOneWidget);
        expect(tester.getSize(replay).height, greaterThanOrEqualTo(64));
        await tester.tap(replay);
        await tester.pump();
        expect(find.byKey(const Key('recallWatch')), findsOneWidget);
        await watchAll(tester);
        for (final p in [2, 0, 3]) {
          await tester.tap(pad(p));
          await tester.pump();
        }
        expect(chosen, ['p3>p1>p4']);
      });

      testWidgets('try again resets the taps and shows the sequence again', (
        tester,
      ) async {
        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen));
        await watchAll(tester);
        for (final p in [0, 1, 2]) {
          await tester.tap(pad(p));
          await tester.pump();
        }
        expect(chosen, ['p1>p2>p3']);
        await pumpArea(
          tester,
          (_) => area(chosen, phase: RunnerPhase.feedbackTryAgain),
        );
        await pumpArea(tester, (_) => area(chosen));
        expect(find.byKey(const Key('recallWatch')), findsOneWidget);
        await watchAll(tester);
        for (final p in [2, 0, 3]) {
          await tester.tap(pad(p));
          await tester.pump();
        }
        expect(chosen, ['p1>p2>p3', 'p3>p1>p4']);
      });

      testWidgets('hints: first pad at 2, slower replay at 3, model at 4', (
        tester,
      ) async {
        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen, hint: 2));
        await watchAll(tester);
        expect(card(tester, 2).state, AnswerCardState.modelled);
        expect(card(tester, 0).state, AnswerCardState.normal);

        await pumpArea(tester, (_) => area(chosen, hint: 3));
        expect(find.byKey(const Key('recallWatch')), findsOneWidget);
        // 1.5 × slower: still watching after the normal length.
        await tester.pump(const Duration(milliseconds: 3600));
        expect(find.byKey(const Key('recallWatch')), findsOneWidget);
        await watchAll(tester, factor: 1.5);
        expect(find.byKey(const Key('recallYourTurn')), findsOneWidget);

        await pumpArea(
          tester,
          (_) => area(chosen, phase: RunnerPhase.modelling, hint: 4),
        );
        await watchAll(tester, factor: 1.5);
        expect(card(tester, 2).state, AnswerCardState.modelled);
        expect(card(tester, 1).state, AnswerCardState.dimmed);
        await tester.tap(pad(1));
        await tester.pump();
        for (final p in [2, 0, 3]) {
          await tester.tap(pad(p));
          await tester.pump();
        }
        expect(chosen, ['p3>p1>p4']);
      });

      testWidgets('RTL: the first pad is on the right; Arabic chips', (
        tester,
      ) async {
        await pumpArea(tester, (_) => area([], rtl: true), rtl: true);
        expect(
          tester.getCenter(pad(0)).dx,
          greaterThan(tester.getCenter(pad(3)).dx),
        );
        expect(find.text('انظر'), findsOneWidget);
        await watchAll(tester);
        expect(find.text('دورك'), findsOneWidget);
      });
    });
  });

  group('ENG.WHAT_IS_MISSING', () {
    const preset = WhatIsMissingPreset();

    test('params errors', () {
      expect(
        () =>
            preset.validate(withParams(_missing, {'removedCount': 2}), objects),
        dataError('engineParams.removedCount'),
      );
      expect(
        () => preset.validate(
          withParams(_missing, {'answerMode': 'tapEmptyPlace'}),
          objects,
        ),
        dataError('engineParams.answerMode'),
      );
      expect(
        () => preset.validate(
          withParams(_missing, {'shuffleAfter': true}),
          objects,
        ),
        dataError('engineParams.shuffleAfter'),
      );
      expect(
        () => preset.validate(withParams(_missing, {'itemsShown': 7}), objects),
        dataError('engineParams.itemsShown'),
      );
      expect(
        () =>
            preset.validate(withParams(_missing, {'studySeconds': 1}), objects),
        dataError('engineParams.studySeconds'),
      );
    });

    test('planTrials: one missing item, options and error codes', () {
      final config = activity(_missing);
      final a = preset.planTrials(config, objects, Random(4));
      final b = preset.planTrials(config, objects, Random(4));
      expect(a.length, config.questionCount);
      for (var i = 0; i < a.length; i++) {
        final t = a[i];
        expect(t.shown, b[i].shown);
        expect(t.shown, hasLength(4));
        expect(t.options, hasLength(3));
        expect(t.itemId, t.shown[t.missingIndex]);
        expect(t.stimulus[t.missingIndex], isA<CoveredFace>());
        expect(preset.evaluate(t, t.answerOptionId).correct, isTrue);
        for (final d in t.distractors) {
          final id = (d.face as ItemFace).itemId;
          expect(
            preset.evaluate(t, d.optionId).errorType,
            t.shown.contains(id) ? 'chose_present_item' : 'unrelated',
          );
        }
        // The first distractor slot is a never-shown item.
        expect(
          t.distractors.any(
            (d) => !t.shown.contains((d.face as ItemFace).itemId),
          ),
          isTrue,
        );
        if (i > 0) expect(t.itemId, isNot(a[i - 1].itemId));
      }
    });

    group('play area', () {
      final trial = preset
          .planTrials(activity(_missing), objects, Random(1))
          .first;

      Widget area(
        List<String> chosen, {
        WhatIsMissingTrial? of,
        RunnerPhase phase = RunnerPhase.play,
        int hint = 0,
        bool rtl = false,
      }) => Builder(
        builder: (context) => preset.buildPlayArea(
          context,
          playProps(
            trial: of ?? trial,
            content: objects,
            strings: strings(
              _missing,
              rtl ? ContentLocale.ar : ContentLocale.en,
            ),
            phase: phase,
            hint: hint,
            addressee: rtl ? Addressee.girl : Addressee.boy,
            onChoose: chosen.add,
          ),
        ),
      );

      final ready = find.byKey(const Key('recallReady'));

      testWidgets('study, I am ready, then choose (no countdown)', (
        tester,
      ) async {
        final chosen = <String>[];
        await pumpArea(tester, (_) => area(chosen));
        expect(find.byKey(const Key('recallStudy')), findsOneWidget);
        expect(find.byKey(const Key('choiceCovered')), findsNothing);
        expect(find.text("I'm ready"), findsOneWidget);
        expect(tester.getSize(ready).height, greaterThanOrEqualTo(64));
        // No time limit: still studying a minute later.
        await tester.pump(const Duration(minutes: 1));
        expect(find.byKey(const Key('recallStudy')), findsOneWidget);
        await tester.tap(ready);
        await tester.pump();
        expect(find.byKey(const Key('choiceCovered')), findsOneWidget);
        final card = find.byKey(Key('answerCard_${trial.answerOptionId}'));
        expect(tester.getSize(card).width, greaterThanOrEqualTo(64));
        await tester.tap(card);
        expect(chosen, [trial.answerOptionId]);
        expect(tester.takeException(), isNull);
      });

      for (final MapEntry(key: name, value: size) in _playAreas.entries) {
        testWidgets('$name: pictures and button fit (U16)', (tester) async {
          await pumpArea(tester, (_) => area([]), size: size);
          expect(tester.takeException(), isNull);
          _expectInside(tester, size, [
            find.byKey(const Key('recallStudy')),
            ready,
          ]);
        });
      }

      testWidgets('studySeconds moves on by itself', (tester) async {
        final timed = preset
            .planTrials(
              withParams(_missing, {'studySeconds': 5}),
              objects,
              Random(1),
            )
            .first;
        await pumpArea(tester, (_) => area([], of: timed));
        await tester.pump(const Duration(seconds: 4));
        expect(find.byKey(const Key('recallStudy')), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.byKey(const Key('choiceCovered')), findsOneWidget);
      });

      testWidgets('hint level 2 shows the original again', (tester) async {
        await pumpArea(tester, (_) => area([]));
        await tester.tap(ready);
        await tester.pump();
        expect(find.byKey(const Key('recallStudy')), findsNothing);
        await pumpArea(tester, (_) => area([], hint: 2));
        expect(find.byKey(const Key('recallStudy')), findsOneWidget);
        await tester.tap(ready);
        await tester.pump();
        // The board's own ladder: one wrong card faded.
        final first = trial.distractors.first.optionId;
        expect(
          tester.widget<AnswerCard>(find.byKey(Key('answerCard_$first'))).state,
          AnswerCardState.dimmed,
        );
      });

      testWidgets('RTL: the study row starts on the right; Arabic button', (
        tester,
      ) async {
        await pumpArea(tester, (_) => area([], rtl: true), rtl: true);
        expect(find.text('أنا جاهزة'), findsOneWidget);
        await tester.tap(ready);
        await tester.pump();
        final covered = tester
            .getCenter(find.byKey(const Key('choiceCovered')))
            .dx;
        final stimulus = find.byKey(const Key('choiceStimulus'));
        final rect = tester.getRect(stimulus);
        final share = (rect.right - covered) / rect.width;
        // Place i of n sits at share ≈ (i + 0.5) / n from the right edge.
        expect(share, closeTo((trial.missingIndex + 0.5) / 4, 0.12));
      });
    });
  });
}
