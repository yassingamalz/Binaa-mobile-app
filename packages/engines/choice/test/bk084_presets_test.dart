import 'dart:math';

import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _objects = 'CS-C3A_OBJECTS-01';

void main() {
  final objects = contentSet(_objects);

  test('the BK-084 demo activities pass the registry checks', () {
    final registry = EngineRegistry();
    registerChoiceFamily(registry);
    final cases = {
      'ACT-MISSING_PART-0001': (const MissingPartPreset(), _objects),
      'ACT-COMPARE_SIZE-0001': (const ComparePreset(), _objects),
      'ACT-SOCIAL_CHOICE-0001': (const SocialChoicePreset(), 'CS-C3A_FACES-01'),
      'ACT-OBJECT_FUNCTION-0001': (const ObjectFunctionPreset(), _objects),
      'ACT-COLOR_FIND-0001': (const ColorsShapesPreset(), 'CS-C3A_SHAPES-01'),
      'ACT-COUNTING-0001': (const CountingPreset(), _objects),
    };
    for (final MapEntry(key: id, value: (preset, set)) in cases.entries) {
      expect(
        registry.resolve(activity(id), contentSet(set)).engineId,
        preset.engineId,
        reason: id,
      );
    }
  });

  test('gap drafts are registered only on request (D29)', () {
    final child = EngineRegistry();
    registerChoiceFamily(child);
    expect(
      () => child.resolve(activity('ACT-TAP_ONLY-0001'), contentSet(_objects)),
      throwsA(anything),
    );
    final preview = EngineRegistry();
    registerChoiceFamily(preview, gapDrafts: true);
    expect(
      preview
          .resolve(activity('ACT-TAP_ONLY-0001'), contentSet(_objects))
          .engineId,
      TapOnlyPreset.id,
    );
  });

  group('ENG.MISSING_PART', () {
    const preset = MissingPartPreset();
    final config = activity('ACT-MISSING_PART-0001');

    test('the right piece is the hole of the stimulus picture', () {
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, objects, Random(seed));
        expect(trials, hasLength(config.questionCount));
        expectWellFormed(trials);
        String? last;
        for (final t in trials) {
          expect(t.options, hasLength(3));
          final hole = t.stimulus.single as HoleFace;
          final right =
              t.options.firstWhere((o) => o.optionId == t.answerOptionId).face
                  as PartFace;
          expect(right.itemId, hole.itemId);
          expect(right.part, hole.part);
          final others = [
            for (final o in t.distractors) (o.face as PartFace).itemId,
          ];
          expect(others, isNot(contains(hole.itemId)));
          expect(others.toSet(), hasLength(others.length));
          expect(hole.itemId, isNot(last));
          last = hole.itemId;
        }
      }
    });

    test('wrong pieces look alike: the same category first (U03)', () {
      final size = <String?, int>{};
      for (final i in objects.items) {
        if (!i.matches(config.contentRef.itemTags)) continue;
        size.update(i.tags['category'], (n) => n + 1, ifAbsent: () => 1);
      }
      for (var seed = 0; seed < 30; seed++) {
        for (final t in preset.planTrials(config, objects, Random(seed))) {
          final category = objects.item(t.itemId).tags['category'];
          final same = t.distractors
              .map((o) => objects.item((o.face as PartFace).itemId))
              .where((i) => i.tags['category'] == category);
          expect(same.length, min(2, size[category]! - 1), reason: t.itemId);
        }
      }
    });

    test('no picture with an empty quarter (nothing to look at, U03)', () {
      for (final id in [
        'fruit_banana',
        'household_spoon',
        'household_toothbrush',
      ]) {
        expect(
          objects.item(id).matches(config.contentRef.itemTags),
          isFalse,
          reason: id,
        );
      }
    });

    test('a piece of another picture is a content_lure', () {
      final t = preset.planTrials(config, objects, Random(3)).first;
      final r = preset.evaluate(t, t.distractors.first.optionId);
      expect(r.correct, isFalse);
      expect(r.errorType, MissingPartPreset.contentLure);
      expect(r.errorDetail, (t.distractors.first.face as PartFace).itemId);
      expect(preset.evaluate(t, t.answerOptionId).correct, isTrue);
    });

    test('other answer modes are not supported yet', () {
      expect(
        () => preset.validate(
          withParams('ACT-MISSING_PART-0001', {
            'answerMode': 'drag',
            'optionsCount': 3,
          }),
          objects,
        ),
        throwsAt('engineParams.answerMode'),
      );
      expect(
        () => preset.validate(
          withParams('ACT-MISSING_PART-0001', {'optionsCount': 5}),
          objects,
        ),
        throwsAt('engineParams.optionsCount'),
      );
    });

    testWidgets('draws the picture with a hole and three pieces', (
      tester,
    ) async {
      final t = preset.planTrials(config, objects, Random(1)).first;
      final s = strings(ContentLocale.en, _objects, 'ACT-MISSING_PART-0001');
      final chosen = await pumpBoard(tester, preset, t, objects, s);
      expect(find.byKey(const Key('choiceStimulus')), findsOneWidget);
      expect(find.byType(AnswerCard), findsNWidgets(3));
      await tester.tap(find.byKey(Key('answerCard_${t.answerOptionId}')));
      expect(chosen, [t.answerOptionId]);
    });
  });

  group('ENG.COMPARE', () {
    const preset = ComparePreset();

    test('size: the biggest picture is the answer, the smallest reversed', () {
      final config = activity('ACT-COMPARE_SIZE-0001');
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, objects, Random(seed));
        expectWellFormed(trials);
        for (final t in trials) {
          final scales = {
            for (final o in t.options) o.optionId: (o.face as ItemFace).scale,
          };
          final max = scales.values.reduce((a, b) => a > b ? a : b);
          final min = scales.values.reduce((a, b) => a < b ? a : b);
          expect(scales[t.answerOptionId], max);
          expect(scales.values.toSet(), hasLength(3));
          for (final o in t.distractors) {
            final r = preset.evaluate(t, o.optionId);
            expect(
              r.errorType,
              scales[o.optionId] == min
                  ? ComparePreset.reversed
                  : ComparePreset.notExtreme,
            );
          }
          expect(objects.item(t.itemId).tags['category'], 'fruit');
        }
      }
    });

    test('quantity: the smallest group is the answer for "less"', () {
      final config = withParams('ACT-COMPARE_SIZE-0001', {
        'dimension': 'quantity',
        'question': 'less',
        'itemsCount': 2,
        'maxCount': 4,
      });
      preset.validate(config, objects);
      for (var seed = 0; seed < 20; seed++) {
        for (final t in preset.planTrials(config, objects, Random(seed))) {
          final counts = {
            for (final o in t.options) o.optionId: (o.face as GroupFace).count,
          };
          final least = counts.values.reduce(min);
          expect(counts[t.answerOptionId], least);
          expect(counts.values.every((c) => c >= 1 && c <= 4), isTrue);
          expect(
            preset.evaluate(t, t.distractors.single.optionId).errorType,
            ComparePreset.reversed,
          );
        }
      }
    });

    test('params: question must fit the dimension; ordering refused', () {
      expect(
        () => preset.validate(
          withParams('ACT-COMPARE_SIZE-0001', {
            'question': 'more',
            'itemsCount': 3,
          }),
          objects,
        ),
        throwsAt('engineParams.question'),
      );
      expect(
        () => preset.validate(
          withParams('ACT-COMPARE_SIZE-0001', {
            'mode': 'order',
            'question': 'bigger',
            'itemsCount': 3,
          }),
          objects,
        ),
        throwsAt('engineParams.mode'),
      );
    });
  });

  group('ENG.SOCIAL_CHOICE', () {
    const preset = SocialChoicePreset();
    const id = 'ACT-SOCIAL_CHOICE-0001';
    final faces = contentSet('CS-C3A_FACES-01');
    final config = activity(id);

    test('every scenario once, fitting responses accepted, tag logged', () {
      for (var seed = 0; seed < 20; seed++) {
        final trials = preset.planTrials(config, faces, Random(seed));
        expectWellFormed(trials);
        expect({for (final t in trials) t.itemId}, hasLength(3));
        for (final t in trials) {
          expect(t.stimulus.single, isA<ItemFace>());
          expect(t.promptKey, isNotNull);
          for (final o in t.distractors) {
            final r = preset.evaluate(t, o.optionId);
            expect(r.errorType, SocialChoicePreset.choseOption);
            expect(r.errorDetail, isIn(['unkind', 'ignores', 'unhelpful']));
          }
        }
      }
    });

    test('a scenario needs a fitting and a non-fitting response', () {
      Map<String, Object?> scenario(List<bool> fits) => {
        'picture': 'face_boy_sad',
        'prompt': 'social_sad_prompt',
        'options': [
          for (var i = 0; i < fits.length; i++)
            {'text': 'social_sad_ask', 'fitting': fits[i]},
        ],
      };
      for (final fits in [
        [false, false],
        [true, true],
      ]) {
        expect(
          () => preset.validate(
            withParams(id, {
              'scenarios': [scenario(fits)],
            }),
            faces,
          ),
          throwsAt('engineParams.scenarios[0].options'),
        );
      }
      expect(
        () => preset.validate(
          withParams(id, {
            'scenarios': [
              {
                ...scenario([true, false]),
                'picture': 'nobody',
              },
            ],
          }),
          faces,
        ),
        throwsAt('engineParams.scenarios[0].picture'),
      );
    });

    test(
      'a picture for every response or none, from the content set (U08)',
      () {
        Map<String, Object?> scenario(List<String?> pictures) => {
          'picture': config.engineParams['scenarios'] is List
              ? ((config.engineParams['scenarios']! as List).first
                    as Map)['picture']
              : null,
          'prompt': 'social_sad_prompt',
          'options': [
            for (var i = 0; i < pictures.length; i++)
              {
                'text': 'social_sad_ask',
                'fitting': i == 0,
                'picture': ?pictures[i],
              },
          ],
        };
        void check(List<String?> pictures) => preset.validate(
          withParams(id, {
            'scenarios': [scenario(pictures)],
          }),
          faces,
        );
        check(['answer_sad_ask', 'answer_sad_laugh']);
        check([null, null]);
        expect(
          () => check(['answer_sad_ask', null]),
          throwsAt('engineParams.scenarios[0].options'),
        );
        expect(
          () => check(['answer_sad_ask', 'nothing']),
          throwsAt('engineParams.scenarios[0].options[1].picture'),
        );
      },
    );

    // Play areas: 360x800 phone (with the character, full width), iPhone,
    // tablets, and a tall area.
    for (final size in const [
      Size(556, 141),
      Size(730, 141),
      Size(527, 159),
      Size(927, 433),
      Size(862, 471),
      Size(700, 900),
    ]) {
      testWidgets('$size: the friend is the largest, answers are pictures with '
          'words of one size (U08)', (tester) async {
        tester.view.physicalSize = const Size(1000, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final locale in [ContentLocale.ar, ContentLocale.en]) {
          final s = strings(locale, 'CS-C3A_FACES-01', id);
          for (final t in preset.planTrials(config, faces, Random(3))) {
            await pumpBoard(
              tester,
              preset,
              t,
              faces,
              s,
              size: size,
              direction: locale == ContentLocale.ar
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              locale: Locale(locale.name),
            );
            expect(tester.takeException(), isNull);
            final area = Rect.fromCenter(
              center: const Offset(500, 500),
              width: size.width,
              height: size.height,
            ).inflate(0.01);
            final friend = tester.getRect(
              find.byKey(const Key('choiceStimulus')),
            );
            expect(area.contains(friend.topLeft), isTrue);
            expect(area.contains(friend.bottomRight), isTrue);
            final question = tester.getRect(
              find.byKey(const Key('choicePrompt')),
            );
            expect(area.contains(question.topLeft), isTrue);
            expect(area.contains(question.bottomRight), isTrue);
            final sizes = <double?>{};
            for (final o in t.options) {
              final card = tester.getRect(
                find.byKey(Key('answerCard_${o.optionId}')),
              );
              expect(area.contains(card.topLeft), isTrue);
              expect(area.contains(card.bottomRight), isTrue);
              expect(card.overlaps(friend), isFalse);
              expect(card.shortestSide, greaterThanOrEqualTo(64));
              expect(friend.shortestSide, greaterThan(card.longestSide));
              final words = find.byKey(Key('answerWords_${o.optionId}'));
              sizes.add(tester.widget<Text>(words).style!.fontSize);
              final shown = tester.renderObject<RenderParagraph>(words);
              expect(shown.didExceedMaxLines, isFalse);
              expect(
                shown.getMaxIntrinsicWidth(double.infinity),
                lessThanOrEqualTo(card.width * 0.901),
              );
            }
            expect(sizes, hasLength(1));
          }
        }
      });
    }

    testWidgets('Arabic: question follows the child, responses have words', (
      tester,
    ) async {
      final t = preset.planTrials(config, faces, Random(2)).first;
      final s = strings(ContentLocale.ar, 'CS-C3A_FACES-01', id);
      final chosen = await pumpBoard(
        tester,
        preset,
        t,
        faces,
        s,
        direction: TextDirection.rtl,
        locale: const Locale('ar'),
      );
      expect(find.byKey(const Key('choicePrompt')), findsOneWidget);
      expect(find.text(s.text(t.promptKey!)), findsOneWidget);
      expect(find.byType(AnswerCard), findsNWidgets(3));
      await tester.tap(find.byKey(Key('answerCard_${t.answerOptionId}')));
      expect(chosen, [t.answerOptionId]);
    });
  });

  group('ENG.OBJECT_FUNCTION', () {
    const preset = ObjectFunctionPreset();

    // BK-146 (C80): a bathtub full of water also washes hands.
    test('soap and the bathtub never answer the same question', () {
      const id = 'ACT-OBJECT_FUNCTION-0201';
      final home = contentSet('CS-HOME-01');
      for (var seed = 0; seed < 60; seed++) {
        for (final t in preset.planTrials(activity(id), home, Random(seed))) {
          final items = {t.itemId, ...t.errorDetails.values};
          expect(items, hasLength(3));
          // Asked for one of the two, the other is not there.
          if (t.itemId == 'home_soap' || t.itemId == 'home_bathtub') {
            expect(items.containsAll(['home_soap', 'home_bathtub']), isFalse);
          }
        }
      }
      for (final pairs in [
        [
          ['wash_hands', 'fly'],
        ],
        [
          ['wash_hands', 'bathe'],
          ['wash_hands', 'dry_hands'],
          ['wash_hands', 'comb_hair'],
        ],
      ]) {
        expect(
          () => preset.validate(withParams(id, {'notTogether': pairs}), home),
          throwsA(isA<ActivityDataException>()),
        );
      }
    });
    final config = activity('ACT-OBJECT_FUNCTION-0001');

    test('one object per function; a same-room object is a related_lure', () {
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, objects, Random(seed));
        expectWellFormed(trials);
        String? lastPrompt;
        for (final t in trials) {
          final target = objects.item(t.itemId);
          expect(
            t.promptKey,
            ObjectFunctionPreset.questionKey(target.tags['function']!),
          );
          final functions = [
            for (final o in t.options)
              objects.item((o.face as ItemFace).itemId).tags['function'],
          ];
          expect(functions.toSet(), hasLength(3));
          for (final o in t.distractors) {
            final item = objects.item((o.face as ItemFace).itemId);
            expect(
              preset.evaluate(t, o.optionId).errorType,
              item.tags['group'] == target.tags['group']
                  ? ObjectFunctionPreset.relatedLure
                  : ObjectFunctionPreset.unrelated,
            );
          }
          expect(t.promptKey, isNot(lastPrompt));
          lastPrompt = t.promptKey;
        }
      }
    });

    test('functions must exist in the content', () {
      expect(
        () => preset.validate(
          withParams('ACT-OBJECT_FUNCTION-0001', {
            'optionsCount': 2,
            'functions': ['drink', 'fly'],
          }),
          objects,
        ),
        throwsAt('engineParams.functions[1]'),
      );
    });
  });

  group('ENG.COLORS_SHAPES', () {
    const preset = ColorsShapesPreset();
    const id = 'ACT-COLOR_FIND-0001';
    final shapes = contentSet('CS-C3A_SHAPES-01');

    test('find_colour: one shape, different colours, colour named', () {
      final config = activity(id);
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, shapes, Random(seed));
        expectWellFormed(trials);
        for (final t in trials) {
          final items = [
            for (final o in t.options) shapes.item((o.face as ItemFace).itemId),
          ];
          expect({for (final i in items) i.tags['shape']}, hasLength(1));
          expect({for (final i in items) i.tags['color']}, hasLength(3));
          expect(t.promptKey, 'colour_${shapes.item(t.itemId).tags['color']}');
          final r = preset.evaluate(t, t.distractors.first.optionId);
          expect(r.errorType, ColorsShapesPreset.colourConfusion);
        }
      }
    });

    test('find_shape: one colour, different shapes', () {
      final config = withParams(id, {
        'taskMode': 'find_shape',
        'optionsCount': 4,
        'shapes': ['circle', 'square', 'triangle', 'star'],
      });
      preset.validate(config, shapes);
      final t = preset.planTrials(config, shapes, Random(4)).first;
      final items = [
        for (final o in t.options) shapes.item((o.face as ItemFace).itemId),
      ];
      expect({for (final i in items) i.tags['color']}, hasLength(1));
      expect({for (final i in items) i.tags['shape']}, hasLength(4));
      expect(
        preset.evaluate(t, t.distractors.first.optionId).errorType,
        ColorsShapesPreset.shapeConfusion,
      );
    });

    test('"both" is not supported yet', () {
      expect(
        () => preset.validate(
          withParams(id, {
            'taskMode': 'both',
            'optionsCount': 3,
            'colours': ['purple', 'green', 'blue'],
          }),
          shapes,
        ),
        throwsAt('engineParams.taskMode'),
      );
    });

    testWidgets('the colour name is shown in the prompt chip', (tester) async {
      final t = preset.planTrials(activity(id), shapes, Random(5)).first;
      final s = strings(ContentLocale.en, 'CS-C3A_SHAPES-01', id);
      await pumpBoard(tester, preset, t, shapes, s);
      expect(find.text(s.text(t.promptKey!)), findsOneWidget);
      await pumpBoard(tester, preset, t, shapes, s, hint: 3);
      expect(
        cardStateOf(tester, t.distractors.first.optionId),
        AnswerCardState.hidden,
      );
    });
  });

  group('ENG.COUNTING', () {
    const preset = CountingPreset();
    final config = activity('ACT-COUNTING-0001');

    test('the group size is the answer; neighbours are off_by_one', () {
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, objects, Random(seed));
        expectWellFormed(trials);
        int? last;
        for (final t in trials) {
          final n = (t.stimulus.single as GroupFace).count;
          expect(n, inInclusiveRange(1, 5));
          final values = [
            for (final o in t.options) (o.face as NumeralFace).value,
          ];
          expect(values.toSet(), hasLength(3));
          expect(values, everyElement(greaterThanOrEqualTo(1)));
          final answer =
              t.options.firstWhere((o) => o.optionId == t.answerOptionId).face
                  as NumeralFace;
          expect(answer.value, n);
          for (final o in t.distractors) {
            final v = (o.face as NumeralFace).value;
            final r = preset.evaluate(t, o.optionId);
            expect(
              r.errorType,
              (v - n).abs() == 1
                  ? CountingPreset.offByOne
                  : CountingPreset.numeralConfusion,
            );
            expect(r.errorDetail, '$v');
          }
          expect(n, isNot(last));
          last = n;
        }
      }
    });

    test('maxCount must not be below minCount', () {
      expect(
        () => preset.validate(
          withParams('ACT-COUNTING-0001', {
            'minCount': 5,
            'maxCount': 3,
            'optionsCount': 3,
          }),
          objects,
        ),
        throwsAt('engineParams.maxCount'),
      );
    });

    testWidgets('numerals follow the child\'s style (D16)', (tester) async {
      final t = preset.planTrials(config, objects, Random(6)).first;
      final s = strings(ContentLocale.ar, _objects, 'ACT-COUNTING-0001');
      final answer =
          t.options.firstWhere((o) => o.optionId == t.answerOptionId).face
              as NumeralFace;
      await pumpBoard(tester, preset, t, objects, s, eastern: true);
      expect(
        find.text(formatNumeral(answer.value, eastern: true)),
        findsOneWidget,
      );
      expect(find.byType(AnswerCard), findsNWidgets(3));
    });
  });
}
