import 'dart:math';

import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'c3b_helpers.dart';

const _routine = 'ACT-ROUTINE_ORDER-0001';
const _sentence = 'ACT-SENTENCE_BUILDER-0001';

void main() {
  final objects = contentSet('CS-OBJECTS-01');
  final sentenceSet = contentSet('CS-C3B_SENTENCE-01');

  group('ENG.ROUTINE_ORDER', () {
    const preset = RoutineOrderPreset();
    final steps = [
      'household_bed',
      'household_toothbrush',
      'clothes_tshirt',
      'food_bread',
      'vehicle_bus',
    ];

    test('the demo activity passes the registry checks', () {
      final registry = EngineRegistry();
      registerSlotsFamily(registry);
      expect(
        registry.resolve(activity(_routine), objects),
        isA<RoutineOrderPreset>(),
      );
      expect(preset.familyId, 'F3_SLOTS');
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        final s = strings(_routine, l);
        expect(s.has('title'), isTrue);
        for (final id in steps) {
          expect(s.has(objects.item(id).labelKey), isTrue);
        }
      }
    });

    test('params errors', () {
      expect(
        () => preset.validate(
          withParams(_routine, {
            'steps': ['household_bed'],
          }),
          objects,
        ),
        dataError('engineParams.steps'),
      );
      expect(
        () => preset.validate(
          withParams(_routine, {
            'steps': ['household_bed', 'household_bed'],
          }),
          objects,
        ),
        dataError('engineParams.steps[1]'),
      );
      expect(
        () => preset.validate(
          withParams(_routine, {
            'steps': ['household_bed', 'nope'],
            'prefilledSteps': 0,
          }),
          objects,
        ),
        dataError('engineParams.steps[1]'),
      );
      expect(
        () => preset.validate(
          withParams(_routine, {'prefilledSteps': 5}),
          objects,
        ),
        dataError('engineParams.prefilledSteps'),
      );
      expect(
        () => preset.validate(
          withParams(_routine, {'layout': 'column'}),
          objects,
        ),
        dataError('engineParams.layout'),
      );
    });

    test('planTrials: deterministic, prefilled first step, never in order', () {
      final config = activity(_routine);
      final a = preset.planTrials(config, objects, Random(5));
      final b = preset.planTrials(config, objects, Random(5));
      expect(a.length, config.questionCount);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].tray.map((c) => c.cardId), b[i].tray.map((c) => c.cardId));
        expect(a[i].prefilled, {0: 'household_bed'});
        expect(a[i].slotCount, 5);
        expect(a[i].tray.length, 4);
        expect(a[i].tray.map((c) => c.cardId), isNot(steps.sublist(1)));
        expect(preset.answerOf(a[i]), steps.join('>'));
      }
    });

    test('evaluate: correct, order_swap, order_wrong', () {
      final t = preset.planTrials(activity(_routine), objects, Random(1)).first;
      expect(preset.evaluate(t, steps.join('>')).correct, isTrue);
      final swap = [...steps]
        ..[2] = steps[3]
        ..[3] = steps[2];
      expect(preset.evaluate(t, swap.join('>')).errorType, 'order_swap');
      final wrong = steps.reversed.toList();
      expect(preset.evaluate(t, wrong.join('>')).errorType, 'order_wrong');
    });

    group('play area', () {
      final trial = preset
          .planTrials(activity(_routine), objects, Random(3))
          .first;

      Future<List<String>> pump(
        WidgetTester tester, {
        bool rtl = false,
        RunnerPhase phase = RunnerPhase.play,
        int hint = 0,
      }) async {
        final chosen = <String>[];
        await pumpArea(
          tester,
          (context) => preset.buildPlayArea(
            context,
            playProps(
              trial: trial,
              content: objects,
              strings: strings(
                _routine,
                rtl ? ContentLocale.ar : ContentLocale.en,
              ),
              phase: phase,
              hint: hint,
              onChoose: chosen.add,
            ),
          ),
          rtl: rtl,
        );
        return chosen;
      }

      Finder card(String id) => find.byKey(Key('slotCard_$id'));
      Finder slot(int i) => find.byKey(Key('slot_$i'));

      testWidgets('tap-to-place fills from the start and reports once', (
        tester,
      ) async {
        final chosen = await pump(tester);
        for (var i = 0; i < 5; i++) {
          expect(tester.getSize(slot(i)).width, greaterThanOrEqualTo(64));
        }
        for (final c in trial.tray) {
          expect(
            tester.getSize(card(c.cardId)).width,
            greaterThanOrEqualTo(64),
          );
        }
        // Wrong order on purpose: tray order.
        for (final c in trial.tray) {
          await tester.tap(card(c.cardId));
          await tester.pump();
        }
        expect(chosen, [
          ['household_bed', ...trial.tray.map((c) => c.cardId)].join('>'),
        ]);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a placed card goes back to the tray on tap', (tester) async {
        final chosen = await pump(tester);
        await tester.tap(card(trial.tray.first.cardId));
        await tester.pump();
        await tester.tap(slot(1));
        await tester.pump();
        // Slot 1 is empty again: the next tap goes there.
        await tester.tap(card(trial.tray.last.cardId));
        await tester.pump();
        expect(chosen, isEmpty);
        expect(
          find.descendant(of: slot(1), matching: find.byType(ItemPicture)),
          findsOneWidget,
        );
      });

      testWidgets('drag onto a slot', (tester) async {
        await pump(tester);
        final id = trial.tray.first.cardId;
        await tester.drag(
          card(id),
          tester.getCenter(slot(3)) - tester.getCenter(card(id)),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: slot(3), matching: find.byType(ItemPicture)),
          findsOneWidget,
        );
      });

      testWidgets('RTL: the first slot is on the right', (tester) async {
        await pump(tester, rtl: true);
        expect(
          tester.getCenter(slot(0)).dx,
          greaterThan(tester.getCenter(slot(4)).dx),
        );
        await pump(tester);
        expect(
          tester.getCenter(slot(0)).dx,
          lessThan(tester.getCenter(slot(4)).dx),
        );
      });

      testWidgets('hint states: next card at 2, others dimmed at 3, model 4', (
        tester,
      ) async {
        PlayAreaProps p(RunnerPhase phase, int hint) => playProps(
          trial: trial,
          content: objects,
          strings: strings(_routine, ContentLocale.en),
          phase: phase,
          hint: hint,
        );
        final next = trial.card('household_toothbrush');
        final other = trial.card('vehicle_bus');
        expect(
          trayCardState(p(RunnerPhase.play, 1), next, next.cardId),
          AnswerCardState.normal,
        );
        expect(
          trayCardState(p(RunnerPhase.play, 2), next, next.cardId),
          AnswerCardState.modelled,
        );
        expect(
          trayCardState(p(RunnerPhase.play, 2), other, next.cardId),
          AnswerCardState.normal,
        );
        expect(
          trayCardState(p(RunnerPhase.play, 3), other, next.cardId),
          AnswerCardState.dimmed,
        );
        expect(
          trayCardState(p(RunnerPhase.modelling, 4), other, next.cardId),
          AnswerCardState.dimmed,
        );

        // While modelling only the next right card can be placed.
        final chosen = await pump(
          tester,
          phase: RunnerPhase.modelling,
          hint: 4,
        );
        await tester.tap(card('vehicle_bus'));
        await tester.pump();
        expect(
          find.descendant(of: slot(1), matching: find.byType(ItemPicture)),
          findsNothing,
        );
        for (final id in [
          'household_toothbrush',
          'clothes_tshirt',
          'food_bread',
          'vehicle_bus',
        ]) {
          await tester.tap(card(id));
          await tester.pump();
        }
        expect(chosen, [steps.join('>')]);
      });

      testWidgets('try again empties the slots, prefilled stays', (
        tester,
      ) async {
        final chosen = <String>[];
        Widget area(RunnerPhase phase) => Builder(
          builder: (context) => preset.buildPlayArea(
            context,
            playProps(
              trial: trial,
              content: objects,
              strings: strings(_routine, ContentLocale.en),
              phase: phase,
              onChoose: chosen.add,
            ),
          ),
        );
        await pumpArea(tester, (_) => area(RunnerPhase.play));
        for (final c in trial.tray) {
          await tester.tap(card(c.cardId));
          await tester.pump();
        }
        expect(chosen, hasLength(1));
        await pumpArea(tester, (_) => area(RunnerPhase.feedbackTryAgain));
        await pumpArea(tester, (_) => area(RunnerPhase.play));
        expect(
          find.descendant(of: slot(0), matching: find.byType(ItemPicture)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: slot(1), matching: find.byType(ItemPicture)),
          findsNothing,
        );
        await tester.tap(card(trial.tray.first.cardId));
        await tester.pump();
        expect(chosen, hasLength(1));
      });
    });
  });

  group('ENG.SENTENCE_BUILDER', () {
    const preset = SentenceBuilderPreset();

    test('the demo activity passes the registry checks', () {
      final registry = EngineRegistry();
      registerSlotsFamily(registry);
      expect(
        registry.resolve(activity(_sentence), sentenceSet),
        isA<SentenceBuilderPreset>(),
      );
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        final s = strings(_sentence, l);
        for (final k in [
          'card_girl',
          'card_drinks',
          'card_milk',
          'card_bread',
        ]) {
          expect(s.has(k), isTrue, reason: '$k ${l.wire}');
        }
      }
    });

    test('params errors', () {
      expect(
        () => preset.validate(
          withParams(_sentence, {
            'sentence': [
              {'text': 'card_girl'},
            ],
          }),
          sentenceSet,
        ),
        dataError('engineParams.sentence'),
      );
      expect(
        () => preset.validate(
          withParams(_sentence, {
            'acceptedOrders': ['c1>c1>c2'],
          }),
          sentenceSet,
        ),
        dataError('engineParams.acceptedOrders[0]'),
      );
      expect(
        () => preset.validate(
          withParams(_sentence, {'readBack': true}),
          sentenceSet,
        ),
        dataError('engineParams.readBack'),
      );
      expect(
        () => preset.validate(
          withParams(_sentence, {
            'localeOrders': <String, Object?>{},
            'sentence': [
              {'text': 'card_girl', 'item': 'nope'},
              {'text': 'card_milk'},
            ],
          }),
          sentenceSet,
        ),
        dataError('engineParams.sentence[0].item'),
      );
    });

    test(
      'planTrials and evaluate: accepted orders, wrong_card, order_wrong',
      () {
        final config = withParams(_sentence, {
          'acceptedOrders': ['c3>c2>c1'],
        });
        final a = preset.planTrials(config, sentenceSet, Random(9));
        final b = preset.planTrials(config, sentenceSet, Random(9));
        expect(a.length, config.questionCount);
        for (var i = 0; i < a.length; i++) {
          expect(
            a[i].tray.map((c) => c.cardId),
            b[i].tray.map((c) => c.cardId),
          );
          expect(a[i].tray.map((c) => c.cardId).toSet(), {
            'c1',
            'c2',
            'c3',
            'd1',
          });
          expect(a[i].slotCount, 3);
        }
        final t = a.first;
        expect(preset.answerOf(t), 'c1>c2>c3');
        expect(preset.evaluate(t, 'c1>c2>c3').correct, isTrue);
        expect(preset.evaluate(t, 'c3>c2>c1').correct, isTrue);
        final card = preset.evaluate(t, 'c1>d1>c3');
        expect(card.errorType, 'wrong_card');
        expect(card.errorDetail, '2');
        expect(preset.evaluate(t, 'c2>c1>c3').errorType, 'order_wrong');
      },
    );

    testWidgets('Arabic: the sentence fills from the right with words', (
      tester,
    ) async {
      final trial = preset
          .planTrials(activity(_sentence), sentenceSet, Random(2))
          .first;
      final chosen = <String>[];
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          playProps(
            trial: trial,
            content: sentenceSet,
            strings: strings(_sentence, ContentLocale.ar),
            addressee: Addressee.girl,
            onChoose: chosen.add,
          ),
        ),
        rtl: true,
      );
      expect(find.text('تشرب'), findsOneWidget);
      for (final id in ['c1', 'c2', 'c3']) {
        await tester.tap(find.byKey(Key('slotCard_$id')));
        await tester.pump();
      }
      expect(chosen, ['c1>c2>c3']);
      final first = tester.getCenter(find.byKey(const Key('slot_0'))).dx;
      final last = tester.getCenter(find.byKey(const Key('slot_2'))).dx;
      expect(first, greaterThan(last));
      expect(
        tester.getSize(find.byKey(const Key('slotCard_d1'))).width,
        greaterThanOrEqualTo(64),
      );
      expect(tester.takeException(), isNull);
    });

    // BK-146 (C69): in Arabic the verb may come first; not in English.
    for (final (id, taps) in [
      (_sentence, ['c2', 'c1', 'c3']),
      ('ACT-SENTENCE_BUILDER-0002', ['c2', 'c1', 'c3', 'c4']),
    ]) {
      for (final locale in ContentLocale.values) {
        testWidgets('$id verb first, ${locale.wire}', (tester) async {
          final trial = preset
              .planTrials(activity(id), sentenceSet, Random(2))
              .first;
          final chosen = <String>[];
          await pumpArea(
            tester,
            (context) => preset.buildPlayArea(
              context,
              playProps(
                trial: trial,
                content: sentenceSet,
                strings: strings(id, locale),
                onChoose: chosen.add,
              ),
            ),
            rtl: locale == ContentLocale.ar,
          );
          for (final card in taps) {
            await tester.tap(find.byKey(Key('slotCard_$card')));
            await tester.pump();
          }
          expect(
            preset.evaluate(trial, chosen.single).correct,
            locale == ContentLocale.ar,
          );
        });
      }
    }

    test('orders of one language are checked', () {
      for (final (orders, path) in [
        (
          {
            'ar': ['c1>c3'],
          },
          'engineParams.localeOrders.ar[0]',
        ),
        (
          {
            'fr': ['c2>c1>c3'],
          },
          'engineParams.localeOrders.fr',
        ),
      ]) {
        expect(
          () => preset.validate(
            withParams(_sentence, {'localeOrders': orders}),
            sentenceSet,
          ),
          dataError(path),
        );
      }
    });
  });
}
