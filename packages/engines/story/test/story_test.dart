import 'dart:math';

import 'package:binaa_engine_story/binaa_engine_story.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'story_test_utils.dart';

const _id = 'ACT-STORY-0001';
const _set = 'CS-C3C_STORY-01';

Matcher _errorAt(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = StoryPreset();
  final content = contentSet(_set);
  Map<String, Object?> demo() =>
      Map.of(activity(_id).engineParams.cast<String, Object?>());

  group('preset', () {
    test('the demo activity resolves; family F7; draft', () {
      final registry = EngineRegistry();
      registerStoryFamily(registry);
      expect(registry.resolve(activity(_id), content), same(preset));
      expect(preset.familyId, 'F7_STORY');
      expect(StoryPreset.id.value, 'ENG.STORY');
      expect(activity(_id).reviewStatus.wire, 'draft');
    });

    test('pages and questions have texts in both locales', () {
      final p = StoryPreset.params(activity(_id));
      expect(p.pages, hasLength(4));
      expect(p.questions, hasLength(2));
      for (final locale in ['ar', 'en']) {
        final s = strings(locale, _id, _set);
        for (final page in p.pages) {
          expect(s.has(page.textKey), isTrue);
        }
        for (final q in p.questions) {
          expect(s.has(q.textKey), isTrue);
        }
      }
    });

    test('parameter errors', () {
      void bad(void Function(Map<String, Object?> p) change, String path) {
        final params = jsonCopy(demo());
        change(params);
        expect(
          () => preset.validate(activity(_id, engineParams: params), content),
          _errorAt(path),
        );
      }

      Map<String, Object?> q(Map<String, Object?> p, int i) =>
          (p['questions']! as List)[i] as Map<String, Object?>;
      bad(
        (p) => q(p, 0)['afterPage'] = 5,
        'engineParams.questions[0].afterPage',
      );
      bad(
        (p) => q(p, 1)['afterPage'] = 1,
        'engineParams.questions[1].afterPage',
      );
      bad(
        (p) => q(p, 0)['answerPage'] = 3,
        'engineParams.questions[0].answerPage',
      );
      bad(
        (p) => q(p, 0)['answer'] = 'animal_cat',
        'engineParams.questions[0].answer',
      );
      bad(
        (p) => q(p, 0)['options'] = ['fruit_apple'],
        'engineParams.questions[0].options',
      );
      bad(
        (p) => q(p, 0)['options'] = ['fruit_apple', 'fruit_apple'],
        'engineParams.questions[0].options[1]',
      );
      bad(
        (p) => q(p, 0)['options'] = ['fruit_apple', 'nothing_here'],
        'engineParams.questions[0].options',
      );
      bad(
        (p) => ((p['pages']! as List)[1] as Map)['picture'] = 'nothing_here',
        'engineParams.pages[1].picture',
      );
      bad((p) => p['pages'] = <Object>[], 'engineParams.pages');
      expect(
        () => preset.validate(activity(_id, questionCount: 3), content),
        _errorAt('questionCount'),
      );
    });

    test('plan: one trial per question, pages in between', () {
      final trials = preset.planTrials(activity(_id), content, Random(1));
      expect(trials, hasLength(2));
      expect(trials[0].firstPage, 0);
      expect(trials[0].afterPage, 2);
      expect(trials[0].answerPage, 1);
      expect(trials[1].firstPage, 2);
      expect(trials[1].afterPage, 4);
      expect(trials[1].answerPage, 2);
      expect(trials[0].itemId, 'fruit_apple');
      expect(
        {for (final o in trials[0].question.options) o.optionId},
        {'fruit_apple', 'fruit_banana', 'household_cup'},
      );
    });

    test('judging: the answer is right, other cards are wrong_answer', () {
      final trial = preset.planTrials(activity(_id), content, Random(1))[1];
      expect(preset.evaluate(trial, 'animal_dog').correct, isTrue);
      final r = preset.evaluate(trial, 'animal_cat');
      expect(r.errorType, StoryPreset.wrongAnswer);
      expect(r.errorDetail, 'animal_cat');
      expect(preset.answerOf(trial), 'animal_dog');
    });
  });

  group('play area', () {
    final trials = preset.planTrials(activity(_id), content, Random(2));

    Widget area(PlayAreaProps p) =>
        Builder(builder: (context) => preset.buildPlayArea(context, p));

    testWidgets('pages first, then the question; previous goes back', (
      tester,
    ) async {
      final taps = <String>[];
      final ar = strings('ar', _id, _set);
      await pumpArea(
        tester,
        (context) => area(props(trials[0], content, ar, taps)),
      );
      expect(find.byKey(const Key('storyPage_0')), findsOneWidget);
      expect(find.text(ar.text('page_1')), findsOneWidget);
      // Previous is off on the first page.
      await tester.tap(find.byKey(const Key('storyPrevious')));
      await tester.pump();
      expect(find.byKey(const Key('storyPage_0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      expect(find.byKey(const Key('storyPage_1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      expect(find.byKey(const Key('storyQuestion')), findsOneWidget);
      expect(find.text(ar.text('q_bag')), findsOneWidget);
      await tester.tap(find.byKey(const Key('answerCard_fruit_apple')));
      expect(taps, ['fruit_apple']);
      await tester.tap(find.byKey(const Key('storyPrevious')));
      await tester.pump();
      expect(find.byKey(const Key('storyPage_1')), findsOneWidget);
    });

    test('a trial starts with the words of its first new page', () {
      expect(preset.promptWords(trials[0]), [const PromptWord('page_1')]);
      expect(preset.promptWords(trials[1]), [const PromptWord('page_3')]);
    });

    testWidgets('each page and the question are announced when they appear', (
      tester,
    ) async {
      final said = <String>[];
      var hint = 0;
      late StateSetter rebuild;
      await pumpArea(
        tester,
        (context) => StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return area(
              props(
                trials[0],
                content,
                strings('ar', _id, _set),
                [],
                hintLevel: hint,
                onShowWords: (w) => said.addAll(w.map((e) => e.textKey)),
              ),
            );
          },
        ),
      );
      // The first page is spoken by the player, not announced.
      expect(said, isEmpty);
      await tester.tap(find.byKey(const Key('storyPrevious')));
      await tester.pump();
      expect(said, isEmpty);
      for (final button in ['storyNext', 'storyNext', 'storyPrevious']) {
        await tester.tap(find.byKey(Key(button)));
        await tester.pump();
      }
      expect(said, ['page_2', 'q_bag', 'page_2']);
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      // Hint level 2 goes back to the page with the answer and reads it.
      rebuild(() => hint = 2);
      await tester.pump();
      expect(said, ['page_2', 'q_bag', 'page_2', 'q_bag', 'page_2']);
    });

    testWidgets('in Arabic the next page comes from the left', (tester) async {
      for (final locale in ['ar', 'en']) {
        await pumpArea(
          tester,
          (context) =>
              area(props(trials[0], content, strings(locale, _id, _set), [])),
          locale: locale,
        );
        final next = centreOf(tester, 'storyNext').dx;
        final previous = centreOf(tester, 'storyPrevious').dx;
        expect(locale == 'ar' ? next < previous : next > previous, isTrue);
        final l10n = AppLocalizations.of(
          tester.element(find.byKey(const Key('storyNext'))),
        );
        expect(find.bySemanticsLabel(l10n.playNextPage), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('storyNext'))).width,
          greaterThanOrEqualTo(64),
        );
      }
    });

    testWidgets('the second question starts at the first page not read', (
      tester,
    ) async {
      await pumpArea(
        tester,
        (context) =>
            area(props(trials[1], content, strings('en', _id, _set), [])),
        locale: 'en',
      );
      expect(find.byKey(const Key('storyPage_2')), findsOneWidget);
      expect(find.bySemanticsLabel('Page 3 of 4'), findsOneWidget);
    });

    testWidgets('progress is dots, from the right in Arabic (U22)', (
      tester,
    ) async {
      for (final locale in ['ar', 'en']) {
        await pumpArea(
          tester,
          (context) =>
              area(props(trials[1], content, strings(locale, _id, _set), [])),
          locale: locale,
        );
        // Page 3 of 4: three filled circles, then an empty one; no number.
        final dots = [
          for (var i = 0; i < 4; i++)
            centreOf(tester, 'counterDot_${i}_${i < 3 ? 'done' : 'todo'}').dx,
        ];
        final sorted = [...dots]..sort();
        expect(dots, locale == 'ar' ? sorted.reversed.toList() : sorted);
        expect(find.textContaining(' / '), findsNothing);
        final l10n = AppLocalizations.of(
          tester.element(find.byKey(const Key('storyNext'))),
        );
        expect(
          tester.getSemantics(find.byKey(const Key('storyPageDots'))).label,
          l10n.playPageOf('3', '4'),
        );
      }
    });

    testWidgets('while reading, each help step shows more; the story is not '
        'skipped (C78)', (tester) async {
      final en = strings('en', _id, _set);
      var p = props(trials[0], content, en, []);
      late StateSetter setOuter;
      await pumpArea(
        tester,
        (context) => StatefulBuilder(
          builder: (context, set) {
            setOuter = set;
            return area(p);
          },
        ),
        locale: 'en',
      );
      Future<void> help(int level) async {
        setOuter(
          () => p = props(
            trials[0],
            content,
            en,
            [],
            hintLevel: level,
            phase: level == 4 ? RunnerPhase.modelling : RunnerPhase.play,
          ),
        );
        await tester.pump();
      }

      // 2: still on the page, "next" is lit. 3: the page with the answer.
      await help(2);
      expect(find.byKey(const Key('storyPage_0')), findsOneWidget);
      await help(3);
      expect(
        find.byKey(Key('storyPage_${trials[0].answerPage}')),
        findsOneWidget,
      );
      await help(4);
      expect(find.byKey(const Key('storyQuestion')), findsOneWidget);
    });

    testWidgets('hint level 2 goes back to the answer page; next returns to '
        'the question; modelling shows the answer', (tester) async {
      final en = strings('en', _id, _set);
      var p = props(trials[1], content, en, []);
      late StateSetter setOuter;
      await pumpArea(
        tester,
        (context) => StatefulBuilder(
          builder: (context, set) {
            setOuter = set;
            return area(p);
          },
        ),
        locale: 'en',
      );
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      expect(find.byKey(const Key('storyQuestion')), findsOneWidget);
      setOuter(() => p = props(trials[1], content, en, [], hintLevel: 2));
      await tester.pump();
      expect(find.byKey(const Key('storyPage_2')), findsOneWidget);
      await tester.tap(find.byKey(const Key('storyNext')));
      await tester.pump();
      expect(find.byKey(const Key('storyQuestion')), findsOneWidget);
      setOuter(
        () => p = props(
          trials[1],
          content,
          en,
          [],
          hintLevel: 4,
          phase: RunnerPhase.modelling,
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('storyQuestion')), findsOneWidget);
      final card = tester.widget<AnswerCard>(
        find.byKey(const Key('answerCard_animal_dog')),
      );
      expect(card.state, AnswerCardState.modelled);
    });
  });
}

/// Deep copy of decoded JSON.
Map<String, Object?> jsonCopy(Map<String, Object?> json) =>
    _copy(json)! as Map<String, Object?>;

Object? _copy(Object? v) => switch (v) {
  final Map<dynamic, dynamic> m => {
    for (final e in m.entries) e.key as String: _copy(e.value),
  },
  final List<dynamic> l => [for (final x in l) _copy(x)],
  _ => v,
};
