import 'dart:math';

import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// BK-086 gap drafts #27, #28 (D29: after the pilot, with clinical-owner
/// approval) [pending D6].
void main() {
  group('ENG.TAP_ONLY (#27, draft)', () {
    const preset = TapOnlyPreset();
    const id = 'ACT-TAP_ONLY-0001';
    final objects = contentSet('CS-C3A_OBJECTS-01');
    final config = activity(id);

    test('one picture per trial, half targets, "not this one" card', () {
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, objects, Random(seed));
        expect(trials, hasLength(8));
        expectWellFormed(trials);
        var go = 0;
        for (final t in trials) {
          expect(t.options, hasLength(2));
          expect(t.options.last.optionId, TapOnlyPreset.notThisOneId);
          expect(t.options.last.face, isA<IconFace>());
          final isGo = objects.item(t.itemId).tags['category'] == 'animal';
          if (isGo) go++;
          final item = t.options.first.optionId;
          expect(t.answerOptionId, isGo ? item : TapOnlyPreset.notThisOneId);
          final wrong = isGo ? TapOnlyPreset.notThisOneId : item;
          expect(
            preset.evaluate(t, wrong).errorType,
            isGo ? TapOnlyPreset.skippedGo : TapOnlyPreset.tappedNoGo,
          );
        }
        expect(go, 4);
      }
    });

    test('needs targets and non-targets', () {
      expect(
        () => preset.validate(
          withParams(id, {
            'goTag': 'category',
            'goValue': 'dinosaur',
            'goPercent': 50,
          }),
          objects,
        ),
        throwsAt('engineParams.goValue'),
      );
    });

    testWidgets('"not this one" is read from the app strings', (tester) async {
      final t = preset.planTrials(config, objects, Random(1)).first;
      final s = strings(ContentLocale.en, 'CS-C3A_OBJECTS-01', id);
      final chosen = await pumpBoard(tester, preset, t, objects, s);
      final card = tester.widget<AnswerCard>(
        find.byKey(const Key('answerCard_${TapOnlyPreset.notThisOneId}')),
      );
      expect(card.semanticLabel, isNotEmpty);
      expect(tester.getSize(find.byWidget(card)).width, greaterThan(63));
      await tester.tap(find.byWidget(card));
      expect(chosen, [TapOnlyPreset.notThisOneId]);
    });
  });

  group('ENG.CAUSE_EFFECT (#28, draft)', () {
    const preset = CauseEffectPreset();
    const id = 'ACT-CAUSE_EFFECT-0001';
    final content = contentSet('CS-C3A_CAUSE-01');
    final config = activity(id);
    final pairs = CauseEffectPreset.params(config).pairs;

    test('the cause is shown, its effect is the answer', () {
      for (var seed = 0; seed < 20; seed++) {
        final trials = preset.planTrials(config, content, Random(seed));
        expectWellFormed(trials);
        expect({for (final t in trials) t.itemId}, hasLength(4));
        for (final t in trials) {
          final pair = pairs.firstWhere((p) => p.causeItemId == t.itemId);
          expect((t.stimulus.single as ItemFace).itemId, pair.causeItemId);
          expect(t.promptKey, pair.promptKey);
          final answer =
              t.options.firstWhere((o) => o.optionId == t.answerOptionId).face
                  as ItemFace;
          expect(answer.itemId, pair.effectItemId);
          final effects = [
            for (final o in t.options) (o.face as ItemFace).itemId,
          ];
          expect(effects.toSet(), hasLength(3));
          final r = preset.evaluate(t, t.distractors.first.optionId);
          expect(r.errorType, CauseEffectPreset.wrongEffect);
        }
      }
    });

    test('unknown items are refused with their path', () {
      expect(
        () => preset.validate(
          withParams(id, {
            'optionsCount': 2,
            'pairs': [
              {'cause': 'household_bed', 'effect': 'face_boy_calm'},
              {'cause': 'nothing', 'effect': 'face_girl_happy'},
            ],
          }),
          content,
        ),
        throwsAt('engineParams.pairs[1].cause'),
      );
    });

    testWidgets('cause picture, question and effect cards', (tester) async {
      final t = preset.planTrials(config, content, Random(2)).first;
      final s = strings(ContentLocale.ar, 'CS-C3A_CAUSE-01', id);
      await pumpBoard(
        tester,
        preset,
        t,
        content,
        s,
        direction: TextDirection.rtl,
        locale: const Locale('ar'),
      );
      expect(find.byKey(const Key('choiceStimulus')), findsOneWidget);
      expect(find.byKey(const Key('choicePrompt')), findsOneWidget);
      expect(find.byType(AnswerCard), findsNWidgets(3));
    });
  });
}
