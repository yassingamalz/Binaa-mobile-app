import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _emotions = ['happy', 'sad', 'angry', 'scared', 'surprised', 'calm'];
const _shapes = DrawnShape.values;

/// Test content: one face per character and emotion (drawn shapes stand
/// in for the pictures).
ContentSet _faces({
  List<String> characters = const ['boy', 'girl'],
  List<String> emotions = _emotions,
}) => ContentSet.fromJson({
  'contentSetId': 'CS-EMOTIONS-99',
  'version': 1,
  'items': [
    for (final c in characters)
      for (var i = 0; i < emotions.length; i++)
        {
          'itemId': 'face_${c}_${emotions[i]}',
          'visual': {
            'kind': 'shape',
            'shape': _shapes[i % _shapes.length].name,
            'color': 'purple',
          },
          'label': 'face_${c}_${emotions[i]}',
          'tags': {'emotion': emotions[i], 'character': c},
        },
  ],
});

Map<String, Object?> _activityJson({
  Map<String, Object?>? params,
  int questionCount = 8,
  Map<String, String> itemTags = const {},
}) => {
  'schemaVersion': 1,
  'activityId': 'ACT-EMOTION_WORD-0001',
  'version': 1,
  'engineId': 'ENG.EMOTION_FACES',
  'locales': ['ar', 'en'],
  'domain': 'SOC',
  'targetSkills': {'primary': 'SOC.EMR', 'secondary': <String>[]},
  'instructions': {
    'ar': {'text': 'instruction'},
    'en': {'text': 'instruction'},
  },
  'questionCount': questionCount,
  'engineParams':
      params ??
      {'taskMode': 'word_to_face', 'optionsCount': 3, 'emotionSet': _emotions},
  'contentRef': {'contentSetId': 'CS-EMOTIONS-99', 'itemTags': itemTags},
};

ActivityConfig _activity({
  Map<String, Object?>? params,
  int questionCount = 8,
  Map<String, String> itemTags = const {},
}) => ActivityConfig.fromJson(
  _activityJson(
    params: params,
    questionCount: questionCount,
    itemTags: itemTags,
  ),
);

final ContentStrings _ar = ContentStrings(ContentLocale.ar, {
  'emotion_happy': {'boy': 'سعيد', 'girl': 'سعيدة'},
  'emotion_sad': {'boy': 'حزين', 'girl': 'حزينة'},
  'emotion_angry': {'boy': 'غاضب', 'girl': 'غاضبة'},
  'emotion_scared': {'boy': 'خائف', 'girl': 'خائفة'},
  'emotion_surprised': {'boy': 'متفاجئ', 'girl': 'متفاجئة'},
  'emotion_calm': {'boy': 'هادئ', 'girl': 'هادئة'},
  for (final c in ['boy', 'girl'])
    for (final e in _emotions) 'face_${c}_$e': '$c $e',
});

Matcher _dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = EmotionFacesPreset();

  test('the registry resolves the preset', () {
    final registry = EngineRegistry();
    registerChoiceFamily(registry);
    expect(registry.resolve(_activity(), _faces()), same(preset));
    expect(preset.familyId, 'F1_CHOICE');
  });

  group('params', () {
    test('an unsupported task mode is refused with a clear message', () {
      final config = _activity(
        params: {
          'taskMode': 'face_to_word',
          'optionsCount': 3,
          'emotionSet': _emotions,
        },
      );
      expect(
        () => preset.validate(config, _faces()),
        throwsA(
          isA<ActivityDataException>()
              .having((e) => e.path, 'path', 'engineParams.taskMode')
              .having((e) => e.message, 'message', contains('face_to_word')),
        ),
      );
    });

    test('optionsCount is 2–4', () {
      for (final n in [1, 5]) {
        final config = _activity(
          params: {
            'taskMode': 'word_to_face',
            'optionsCount': n,
            'emotionSet': _emotions,
          },
        );
        expect(
          () => preset.validate(config, _faces()),
          _dataError('engineParams.optionsCount'),
        );
      }
    });

    test('emotionSet needs optionsCount distinct strings', () {
      Map<String, Object?> p(Object? set) => {
        'taskMode': 'word_to_face',
        'optionsCount': 3,
        'emotionSet': set,
      };
      expect(
        () => preset.validate(_activity(params: p(['happy', 'sad'])), _faces()),
        _dataError('engineParams.emotionSet'),
      );
      expect(
        () => preset.validate(_activity(params: p('happy')), _faces()),
        _dataError('engineParams.emotionSet'),
      );
      expect(
        () => preset.validate(
          _activity(params: p(['happy', 'sad', 'happy'])),
          _faces(),
        ),
        _dataError('engineParams.emotionSet[2]'),
      );
      expect(
        () => preset.validate(
          _activity(params: p(['happy', 7, 'sad'])),
          _faces(),
        ),
        _dataError('engineParams.emotionSet[1]'),
      );
    });

    test('a character with too few emotions is refused', () {
      final content = ContentSet.fromJson({
        'contentSetId': 'CS-EMOTIONS-99',
        'version': 1,
        'items': [
          for (final e in _emotions)
            {
              'itemId': 'b_$e',
              'visual': {'kind': 'shape', 'shape': 'circle', 'color': 'blue'},
              'label': 'b_$e',
              'tags': {'emotion': e, 'character': 'boy'},
            },
          for (final e in ['happy', 'sad'])
            {
              'itemId': 'g_$e',
              'visual': {'kind': 'shape', 'shape': 'circle', 'color': 'blue'},
              'label': 'g_$e',
              'tags': {'emotion': e, 'character': 'girl'},
            },
        ],
      });
      expect(
        () => preset.validate(_activity(), content),
        _dataError('contentRef'),
      );
      expect(
        () => preset.validate(_activity(), _faces(emotions: ['happy', 'sad'])),
        _dataError('contentRef'),
      );
      expect(
        () => preset.validate(_activity(itemTags: {'emotion': 'x'}), _faces()),
        _dataError('contentRef'),
      );
    });

    test('the JSON shape is read back', () {
      final p = EmotionFacesPreset.params(_activity());
      expect(p.taskMode, 'word_to_face');
      expect(p.optionsCount, 3);
      expect(p.emotionSet, _emotions);
    });
  });

  group('planTrials', () {
    for (final count in [2, 3, 4]) {
      test('invariants with $count options over many seeds', () {
        final config = _activity(
          params: {
            'taskMode': 'word_to_face',
            'optionsCount': count,
            'emotionSet': _emotions,
          },
          questionCount: 10,
        );
        final content = _faces();
        for (var seed = 0; seed < 60; seed++) {
          final trials = preset.planTrials(config, content, Random(seed));
          expect(trials, hasLength(10));
          EmotionFacesTrial? last;
          for (final t in trials) {
            expect(t.options, hasLength(count));
            final items = [for (final o in t.options) content.item(o.itemId)];
            expect(
              items.map((i) => i.tags['character']),
              everyElement(t.character),
              reason: 'same character in a trial',
            );
            final emotions = items.map((i) => i.tags['emotion']!).toList();
            expect(emotions.toSet(), hasLength(count));
            expect(emotions.where((e) => e == t.targetEmotion), hasLength(1));
            final answer = t.options.singleWhere(
              (o) => o.optionId == t.answerOptionId,
            );
            expect(answer.itemId, t.itemId);
            expect(content.item(t.itemId).tags['emotion'], t.targetEmotion);
            for (final o in t.options) {
              expect(
                EmotionFacesPreset.chosenEmotion(t, o.optionId),
                content.item(o.itemId).tags['emotion'],
              );
            }
            if (last != null) {
              expect(t.targetEmotion, isNot(last.targetEmotion));
              expect(t.character, isNot(last.character), reason: 'alternate');
              int index(EmotionFacesTrial x) =>
                  x.options.indexWhere((o) => o.optionId == x.answerOptionId);
              expect(index(t), isNot(index(last)));
            }
            last = t;
          }
        }
      });
    }

    test('both characters can start', () {
      final starts = {
        for (var seed = 0; seed < 30; seed++)
          preset
              .planTrials(_activity(), _faces(), Random(seed))
              .first
              .character,
      };
      expect(starts, {'boy', 'girl'});
    });

    test('one qualifying character plays every trial', () {
      final trials = preset.planTrials(
        _activity(itemTags: {'character': 'girl'}),
        _faces(),
        Random(3),
      );
      expect(trials.map((t) => t.character), everyElement('girl'));
      expect(trials.first.addressee, Addressee.girl);
    });

    test('only emotions of the emotionSet are used', () {
      final set = ['happy', 'sad', 'calm'];
      final trials = preset.planTrials(
        _activity(
          params: {
            'taskMode': 'word_to_face',
            'optionsCount': 3,
            'emotionSet': set,
          },
        ),
        _faces(),
        Random(5),
      );
      for (final t in trials) {
        expect(t.optionEmotions.values.toSet(), set.toSet());
      }
    });
  });

  test('judging: the target face is right, another is "confused_with"', () {
    final t = preset.planTrials(_activity(), _faces(), Random(1)).first;
    expect(preset.evaluate(t, t.answerOptionId).correct, isTrue);
    final other = t.distractors.first.optionId;
    final wrong = preset.evaluate(t, other);
    expect(wrong.correct, isFalse);
    expect(wrong.errorType, 'confused_with');
    expect(wrong.errorDetail, t.optionEmotions[other]);
    expect(preset.evaluate(t, t.answerOptionId).errorDetail, isNull);
    expect(EmotionFacesPreset.confusedWith, 'confused_with');
    expect(EmotionFacesPreset.chosenEmotion(t, other), isNot(t.targetEmotion));
    expect(EmotionFacesPreset.chosenEmotion(t, 'nope'), isNull);
    expect(preset.answerOf(t), t.answerOptionId);
  });

  group('play area', () {
    final content = _faces();
    final config = _activity(
      params: {
        'taskMode': 'word_to_face',
        'optionsCount': 4,
        'emotionSet': _emotions,
      },
    );
    final trials = preset.planTrials(config, content, Random(2));
    final girl = trials.firstWhere((t) => t.character == 'girl');
    final boy = trials.firstWhere((t) => t.character == 'boy');

    Future<List<String>> pump(
      WidgetTester tester, {
      required EmotionFacesTrial trial,
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
      Size size = const Size(700, 260),
      double target = 140,
    }) async {
      final chosen = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: BinaaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: trial,
                      phase: phase,
                      hintLevel: hint,
                      wrongOptionId: wrong,
                      content: content,
                      strings: _ar,
                      addressee: Addressee.boy,
                      onChoose: chosen.add,
                      targetSize: target,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return chosen;
    }

    AnswerCardState stateOf(WidgetTester tester, String optionId) => tester
        .widget<AnswerCard>(find.byKey(Key('answerCard_$optionId')))
        .state;

    String wordOf(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(const Key('emotionWord')),
            matching: find.byType(Text),
          ),
        )
        .data!;

    testWidgets('the word follows the character, taps are reported', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final chosen = await pump(tester, trial: girl);
      expect(
        wordOf(tester),
        _ar.text('emotion_${girl.targetEmotion}', addressee: Addressee.girl),
      );
      expect(wordOf(tester), endsWith('ة'));
      expect(find.byType(AnswerCard), findsNWidgets(4));
      await tester.tap(find.byKey(Key('answerCard_${girl.answerOptionId}')));
      expect(chosen, [girl.answerOptionId]);
      expect(
        find.bySemanticsLabel(_ar.text(content.item(girl.itemId).labelKey)),
        findsOneWidget,
      );

      await pump(tester, trial: boy);
      expect(
        wordOf(tester),
        _ar.text('emotion_${boy.targetEmotion}', addressee: Addressee.boy),
      );
    });

    testWidgets('states: right, try again, hints, model', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final trial = girl;
      final others = trial.distractors;
      await pump(tester, trial: trial, phase: RunnerPhase.feedbackCorrect);
      expect(stateOf(tester, trial.answerOptionId), AnswerCardState.correct);

      final chosen = await pump(
        tester,
        trial: trial,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: others[1].optionId,
      );
      expect(stateOf(tester, others[1].optionId), AnswerCardState.tryAgain);
      await tester.tap(
        find.byKey(Key('answerCard_${trial.answerOptionId}')),
        warnIfMissed: false,
      );
      expect(chosen, isEmpty, reason: 'closed during feedback');

      await pump(tester, trial: trial, hint: 2);
      expect(stateOf(tester, others[0].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, others[1].optionId), AnswerCardState.normal);

      await pump(tester, trial: trial, hint: 3);
      expect(stateOf(tester, others[0].optionId), AnswerCardState.hidden);
      expect(stateOf(tester, others[1].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, others[2].optionId), AnswerCardState.normal);

      await pump(tester, trial: trial, phase: RunnerPhase.modelling, hint: 4);
      expect(stateOf(tester, trial.answerOptionId), AnswerCardState.modelled);
      expect([
        for (final o in others.skip(1)) stateOf(tester, o.optionId),
      ], everyElement(AnswerCardState.dimmed));
    });

    // Play areas of the player (C05) on a 360×800 phone in landscape and
    // on a 1376×1032 tablet, and the whole screen as a worst case.
    const cases = <(String, Size, double)>[
      ('phone play area', Size(578, 154), 140),
      ('phone short play area', Size(560, 110), 140),
      ('phone whole screen', Size(800, 360), 160),
      ('tablet play area', Size(1000, 720), 240),
      ('tablet whole screen', Size(1376, 1032), 240),
    ];
    for (final (name, size, target) in cases) {
      testWidgets('no overflow, cards ≥ 64 dp: $name', (tester) async {
        tester.view.physicalSize = const Size(1376, 1032);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(const SizedBox());
        await pump(tester, trial: girl, size: size, target: target);
        expect(tester.takeException(), isNull);
        final area = tester.getRect(find.byType(EmotionFacesPlayArea));
        final word = tester.getRect(find.byKey(const Key('emotionWord')));
        expect(area.contains(word.topLeft), isTrue);
        for (final o in girl.options) {
          final card = find.byKey(Key('answerCard_${o.optionId}'));
          expect(
            tester.widget<AnswerCard>(card).size,
            greaterThanOrEqualTo(OddOneOutPlayArea.minCard),
          );
          final rect = tester.getRect(card);
          expect(rect.top, greaterThanOrEqualTo(word.bottom));
          expect(rect.bottom, lessThanOrEqualTo(area.bottom + 0.01));
          expect(rect.left, greaterThanOrEqualTo(area.left - 0.01));
          expect(rect.right, lessThanOrEqualTo(area.right + 0.01));
        }
      });
    }
  });
}
