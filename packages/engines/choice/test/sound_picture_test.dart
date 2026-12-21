import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Test words: name → group.
const _words = {
  'apple': 'fruit',
  'banana': 'fruit',
  'orange': 'fruit',
  'grapes': 'fruit',
  'car': 'vehicle',
  'bus': 'vehicle',
  'cat': 'animal',
};
const _shapes = DrawnShape.values;

/// Test content: one item per word with audio in both locales (drawn
/// shapes stand in for the pictures), plus [extra] items.
ContentSet _content({
  Map<String, String> words = _words,
  List<Map<String, Object?>> extra = const [],
  bool withAudio = true,
}) {
  var i = 0;
  return ContentSet.fromJson({
    'contentSetId': 'CS-WORDS-99',
    'version': 1,
    'items': [
      for (final e in words.entries)
        {
          'itemId': '${e.value}_${e.key}',
          'visual': {
            'kind': 'shape',
            'shape': _shapes[i++ % _shapes.length].name,
            'color': 'purple',
          },
          'label': '${e.value}_${e.key}',
          'tags': {'group': e.value, 'name': e.key},
          if (withAudio)
            'audio': {
              'ar': 'ar/audio/words/${e.key}.mp3',
              'en': 'en/audio/words/${e.key}.mp3',
            },
        },
      ...extra,
    ],
  });
}

Map<String, Object?> _params({
  String soundType = 'spoken_word',
  int optionsCount = 3,
  Object? showTextLabel,
  Object? distractors,
}) => {
  'soundType': soundType,
  'optionsCount': optionsCount,
  'showTextLabel': ?showTextLabel,
  'distractors': ?distractors,
};

ActivityConfig _activity({
  Map<String, Object?>? params,
  int questionCount = 8,
  Map<String, String> itemTags = const {},
  List<String> locales = const ['ar', 'en'],
}) => ActivityConfig.fromJson({
  'schemaVersion': 1,
  'activityId': 'ACT-SOUND_WORD-0001',
  'version': 1,
  'engineId': 'ENG.SOUND_PICTURE',
  'locales': locales,
  'domain': 'LNG',
  'targetSkills': {'primary': 'LNG.REC', 'secondary': <String>[]},
  'instructions': {
    for (final l in locales) l: {'text': 'instruction'},
  },
  'questionCount': questionCount,
  'engineParams': params ?? _params(),
  'contentRef': {'contentSetId': 'CS-WORDS-99', 'itemTags': itemTags},
});

final ContentStrings _ar = ContentStrings(ContentLocale.ar, {
  for (final e in _words.entries) '${e.value}_${e.key}': 'كلمة ${e.key}',
});

Matcher _dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = SoundPicturePreset();

  test('the registry resolves the preset with each eligible skill', () {
    final registry = EngineRegistry();
    registerChoiceFamily(registry);
    expect(registry.resolve(_activity(), _content()), same(preset));
    expect(preset.familyId, 'F1_CHOICE');
    expect(preset.engineId.value, 'ENG.SOUND_PICTURE');
    expect(preset.eligibleSkills.map((s) => s.value).toSet(), {
      'AUD.REC',
      'AUD.ENV',
      'AUD.DSC',
      'LNG.REC',
      'LNG.VOC',
    });
  });

  test('other presets have no prompt sound', () {
    final odd = const OddOneOutPreset();
    final config = ActivityConfig.fromJson({..._activityJsonOdd()});
    final content = _content();
    final t = odd.planTrials(config, content, Random(1)).first;
    expect(odd.promptAudio(t, content, ContentLocale.ar), isNull);
  });

  group('params', () {
    test('an unsupported sound type is refused with a clear message', () {
      expect(
        () => preset.validate(
          _activity(params: _params(soundType: 'environmental')),
          _content(),
        ),
        throwsA(
          isA<ActivityDataException>()
              .having((e) => e.path, 'path', 'engineParams.soundType')
              .having((e) => e.message, 'message', contains('environmental')),
        ),
      );
    });

    test('optionsCount is 2–4', () {
      for (final n in [1, 5]) {
        expect(
          () => preset.validate(
            _activity(params: _params(optionsCount: n)),
            _content(),
          ),
          _dataError('engineParams.optionsCount'),
        );
      }
    });

    test('showTextLabel is a bool, distractors same_group | any', () {
      expect(
        () => preset.validate(
          _activity(params: _params(showTextLabel: 'yes')),
          _content(),
        ),
        _dataError('engineParams.showTextLabel'),
      );
      expect(
        () => preset.validate(
          _activity(params: _params(distractors: 'close')),
          _content(),
        ),
        _dataError('engineParams.distractors'),
      );
    });

    test('defaults and the JSON shape are read back', () {
      final d = SoundPicturePreset.params(_activity());
      expect(d.soundType, 'spoken_word');
      expect(d.optionsCount, 3);
      expect(d.showTextLabel, isFalse);
      expect(d.distractors, 'any');
      final p = SoundPicturePreset.params(
        _activity(
          params: _params(
            optionsCount: 4,
            showTextLabel: true,
            distractors: 'same_group',
          ),
        ),
      );
      expect(p.optionsCount, 4);
      expect(p.showTextLabel, isTrue);
      expect(p.distractors, 'same_group');
    });
  });

  group('validate', () {
    test('needs optionsCount different words with audio', () {
      expect(
        () => preset.validate(_activity(), _content(withAudio: false)),
        _dataError('contentRef'),
      );
      expect(
        () => preset.validate(
          _activity(params: _params(optionsCount: 3)),
          _content(words: {'apple': 'fruit', 'banana': 'fruit'}),
        ),
        _dataError('contentRef'),
      );
      expect(
        () => preset.validate(
          _activity(itemTags: {'group': 'vehicle'}),
          _content(),
        ),
        _dataError('contentRef'),
      );
      preset.validate(
        _activity(params: _params(optionsCount: 2)),
        _content(words: {'apple': 'fruit', 'banana': 'fruit'}),
      );
    });

    test('two pictures of one word count once', () {
      final content = _content(
        words: {'apple': 'fruit', 'banana': 'fruit'},
        extra: [
          {
            'itemId': 'fruit_apple_green',
            'visual': {'kind': 'shape', 'shape': 'star', 'color': 'green'},
            'label': 'fruit_apple',
            'tags': {'group': 'fruit', 'name': 'apple'},
            'audio': {'ar': 'ar/audio/words/apple.mp3'},
          },
        ],
      );
      expect(
        () => preset.validate(_activity(), content),
        _dataError('contentRef'),
      );
    });

    test('every locale of the activity needs enough recorded words', () {
      final content = ContentSet.fromJson({
        'contentSetId': 'CS-WORDS-99',
        'version': 1,
        'items': [
          for (final w in ['a', 'b', 'c'])
            {
              'itemId': w,
              'visual': {'kind': 'shape', 'shape': 'star', 'color': 'green'},
              'label': w,
              'audio': {
                'ar': 'ar/audio/words/$w.mp3',
                if (w != 'c') 'en': 'en/audio/words/$w.mp3',
              },
            },
        ],
      });
      expect(
        () => preset.validate(_activity(), content),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.message,
            'message',
            contains('audio.en'),
          ),
        ),
      );
      preset.validate(_activity(locales: ['ar']), content);
    });
  });

  group('planTrials', () {
    for (final count in [2, 3, 4]) {
      test('invariants with $count options over many seeds', () {
        final config = _activity(
          params: _params(optionsCount: count),
          questionCount: 12,
        );
        final content = _content();
        for (var seed = 0; seed < 60; seed++) {
          final trials = preset.planTrials(config, content, Random(seed));
          expect(trials, hasLength(12));
          SoundPictureTrial? last;
          for (final t in trials) {
            expect(t.options, hasLength(count));
            final names = [
              for (final o in t.options) content.item(o.itemId).tags['name'],
            ];
            expect(names.toSet(), hasLength(count), reason: 'distinct words');
            final answer = t.options.singleWhere(
              (o) => o.optionId == t.answerOptionId,
            );
            expect(answer.itemId, t.itemId);
            expect(t.targetGroup, content.item(t.itemId).tags['group']);
            if (last != null) {
              expect(t.itemId, isNot(last.itemId), reason: 'no repeat');
              int index(SoundPictureTrial x) =>
                  x.options.indexWhere((o) => o.optionId == x.answerOptionId);
              expect(index(t), isNot(index(last)));
            }
            last = t;
          }
        }
      });
    }

    test('the same seed plans the same trials', () {
      List<String> plan(int seed) => [
        for (final t in preset.planTrials(
          _activity(),
          _content(),
          Random(seed),
        ))
          '${t.itemId}:${t.options.map((o) => o.itemId).join(',')}',
      ];
      expect(plan(7), plan(7));
      expect(plan(7), isNot(plan(8)));
    });

    test('same_group picks distractors of the target group when it can', () {
      final config = _activity(
        params: _params(distractors: 'same_group'),
        questionCount: 20,
      );
      final content = _content();
      for (var seed = 0; seed < 20; seed++) {
        for (final t in preset.planTrials(config, content, Random(seed))) {
          final groups = [
            for (final d in t.distractors) content.item(d.itemId).tags['group'],
          ];
          if (t.targetGroup == 'fruit') {
            // Four fruits: the two distractors are fruits.
            expect(groups, everyElement('fruit'));
          } else if (t.targetGroup == 'vehicle') {
            // Two vehicles: one vehicle, then any other word.
            expect(groups.first, 'vehicle');
          }
        }
      }
    });

    test('showTextLabel goes into the trials', () {
      final t = preset
          .planTrials(
            _activity(params: _params(showTextLabel: true)),
            _content(),
            Random(1),
          )
          .first;
      expect(t.showTextLabel, isTrue);
    });

    test('items without audio are not used', () {
      final content = _content(
        extra: [
          {
            'itemId': 'silent',
            'visual': {'kind': 'shape', 'shape': 'star', 'color': 'green'},
            'label': 'silent',
            'tags': {'group': 'fruit', 'name': 'silent'},
          },
        ],
      );
      for (var seed = 0; seed < 20; seed++) {
        for (final t in preset.planTrials(_activity(), content, Random(seed))) {
          expect(t.options.map((o) => o.itemId), isNot(contains('silent')));
        }
      }
    });
  });

  test(
    'judging: target right, same group "semantic_lure", else "unrelated"',
    () {
      final content = _content();
      final trials = preset.planTrials(
        _activity(params: _params(optionsCount: 4), questionCount: 30),
        content,
        Random(4),
      );
      var lure = 0;
      var unrelated = 0;
      for (final t in trials) {
        final right = preset.evaluate(t, t.answerOptionId);
        expect(right.correct, isTrue);
        expect(right.errorDetail, isNull);
        expect(preset.answerOf(t), t.answerOptionId);
        for (final d in t.distractors) {
          final r = preset.evaluate(t, d.optionId);
          expect(r.correct, isFalse);
          expect(r.errorDetail, d.itemId);
          final same =
              content.item(d.itemId).tags['group'] ==
              content.item(t.itemId).tags['group'];
          expect(r.errorType, same ? 'semantic_lure' : 'unrelated');
          same ? lure++ : unrelated++;
        }
      }
      expect(lure, greaterThan(0));
      expect(unrelated, greaterThan(0));
      expect(SoundPicturePreset.chosenItemId(trials.first, 'nope'), isNull);
    },
  );

  test('promptAudio is the target word of the locale', () {
    final content = _content();
    final t = preset.planTrials(_activity(), content, Random(2)).first;
    final name = content.item(t.itemId).tags['name'];
    expect(
      preset.promptAudio(t, content, ContentLocale.ar),
      'ar/audio/words/$name.mp3',
    );
    expect(
      preset.promptAudio(t, content, ContentLocale.en),
      'en/audio/words/$name.mp3',
    );
  });

  group('play area', () {
    final content = _content();
    final trials = preset.planTrials(
      _activity(params: _params(optionsCount: 4)),
      content,
      Random(2),
    );
    final trial = trials.first;

    Future<({List<String> chosen, List<int> replays})> pump(
      WidgetTester tester, {
      SoundPictureTrial? shown,
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
      Size size = const Size(700, 260),
      double target = 140,
      bool soundOn = true,
    }) async {
      final chosen = <String>[];
      final replays = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: BenaaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: shown ?? trial,
                      phase: phase,
                      hintLevel: hint,
                      wrongOptionId: wrong,
                      content: content,
                      strings: _ar,
                      addressee: Addressee.boy,
                      onChoose: chosen.add,
                      targetSize: target,
                      onReplayPrompt: () => replays.add(1),
                      soundOn: soundOn,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return (chosen: chosen, replays: replays);
    }

    AnswerCardState stateOf(WidgetTester tester, String optionId) => tester
        .widget<AnswerCard>(find.byKey(Key('answerCard_$optionId')))
        .state;

    final targetWord = _ar.text(content.item(trial.itemId).labelKey);

    testWidgets('the listen button replays, taps are reported, no text', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final r = await pump(tester);
      expect(find.byKey(const Key('soundPrompt')), findsOneWidget);
      expect(find.byKey(const Key('soundPromptOn')), findsOneWidget);
      expect(find.byKey(const Key('soundPromptWord')), findsNothing);
      expect(find.text(targetWord), findsNothing, reason: 'pre-readers');
      expect(find.byType(AnswerCard), findsNWidgets(4));
      await tester.tap(find.byKey(const Key('soundPrompt')));
      expect(r.replays, [1]);
      await tester.tap(find.byKey(Key('answerCard_${trial.answerOptionId}')));
      expect(r.chosen, [trial.answerOptionId]);
      // The button is named with the word for screen readers.
      expect(find.bySemanticsLabel(targetWord), findsWidgets);
    });

    testWidgets('sound off: muted speaker and the word for the adult', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      await pump(tester, soundOn: false);
      expect(find.byKey(const Key('soundPromptOff')), findsOneWidget);
      expect(find.byKey(const Key('soundPromptOn')), findsNothing);
      expect(find.text(targetWord), findsOneWidget);
    });

    testWidgets('showTextLabel writes the word with the sound on', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final labelled = preset
          .planTrials(
            _activity(params: _params(optionsCount: 4, showTextLabel: true)),
            content,
            Random(2),
          )
          .first;
      await pump(tester, shown: labelled);
      expect(find.byKey(const Key('soundPromptOn')), findsOneWidget);
      expect(
        find.text(_ar.text(content.item(labelled.itemId).labelKey)),
        findsOneWidget,
      );
    });

    testWidgets('states: right, try again, hints, model', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final others = trial.distractors;
      await pump(tester, phase: RunnerPhase.feedbackCorrect);
      expect(stateOf(tester, trial.answerOptionId), AnswerCardState.correct);

      final r = await pump(
        tester,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: others[1].optionId,
      );
      expect(stateOf(tester, others[1].optionId), AnswerCardState.tryAgain);
      await tester.tap(
        find.byKey(Key('answerCard_${trial.answerOptionId}')),
        warnIfMissed: false,
      );
      expect(r.chosen, isEmpty, reason: 'closed during feedback');

      await pump(tester, hint: 2);
      expect(stateOf(tester, others[0].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, others[1].optionId), AnswerCardState.normal);

      await pump(tester, hint: 3);
      expect(stateOf(tester, others[0].optionId), AnswerCardState.hidden);
      expect(stateOf(tester, others[1].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, others[2].optionId), AnswerCardState.normal);

      await pump(tester, phase: RunnerPhase.modelling, hint: 4);
      expect(stateOf(tester, trial.answerOptionId), AnswerCardState.modelled);
      expect([
        for (final o in others.skip(1)) stateOf(tester, o.optionId),
      ], everyElement(AnswerCardState.dimmed));
    });

    // Play areas of the player (C05) on a 360×800 phone in landscape
    // (phone_small) and on a 1376×1032 tablet, and the whole screen.
    const cases = <(String, Size, double)>[
      ('phone_small play area', Size(578, 154), 140),
      ('phone_small short play area', Size(560, 110), 140),
      ('phone_small whole screen', Size(800, 360), 160),
      ('tablet play area', Size(1000, 720), 240),
      ('tablet whole screen', Size(1376, 1032), 240),
    ];
    for (final (name, size, target) in cases) {
      for (final soundOn in [true, false]) {
        testWidgets(
          'no overflow, button and cards ≥ 64 dp: $name, sound $soundOn',
          (tester) async {
            tester.view.physicalSize = const Size(1376, 1032);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(const SizedBox());
            await pump(tester, size: size, target: target, soundOn: soundOn);
            expect(tester.takeException(), isNull);
            final area = tester.getRect(find.byType(SoundPicturePlayArea));
            final chip = tester.getRect(find.byKey(const Key('soundPrompt')));
            expect(chip.height, greaterThanOrEqualTo(64));
            expect(chip.width, greaterThanOrEqualTo(64));
            bool inside(Rect r) =>
                r.top >= area.top - 0.01 &&
                r.bottom <= area.bottom + 0.01 &&
                r.left >= area.left - 0.01 &&
                r.right <= area.right + 0.01;
            expect(inside(chip), isTrue);
            for (final o in trial.options) {
              final card = find.byKey(Key('answerCard_${o.optionId}'));
              expect(
                tester.widget<AnswerCard>(card).size,
                greaterThanOrEqualTo(OddOneOutPlayArea.minCard),
              );
              final rect = tester.getRect(card);
              expect(inside(rect), isTrue);
              expect(rect.overlaps(chip), isFalse);
            }
          },
        );
      }
    }
  });
}

Map<String, Object?> _activityJsonOdd() => {
  'schemaVersion': 1,
  'activityId': 'ACT-ODD_WORD-0001',
  'version': 1,
  'engineId': 'ENG.ODD_ONE_OUT',
  'locales': ['ar'],
  'domain': 'COG',
  'targetSkills': {'primary': 'COG.CLS', 'secondary': <String>[]},
  'instructions': {
    'ar': {'text': 'instruction'},
  },
  'questionCount': 2,
  'engineParams': {'itemsPerTrial': 3, 'basis': 'group'},
  'contentRef': {'contentSetId': 'CS-WORDS-99', 'itemTags': <String, String>{}},
};
