import 'dart:convert';
import 'dart:io';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Object? _json(String path) =>
    jsonDecode(File('../../content/$path').readAsStringSync());

final ContentSet _shapes = ContentSet.fromJson(
  _json('shared/content-sets/CS-SHAPES-01.json'),
);

void main() {
  final strings = ContentStrings(ContentLocale.en, {
    ...(_json('en/content-sets/CS-SHAPES-01.json')! as Map)
        .cast<String, Object>(),
    'q_more': 'Which group has more?',
  });

  ChoiceBoardTrial trial({int options = 3}) => ChoiceBoardTrial(
    itemId: 'shape_star_blue',
    promptKey: 'q_more',
    stimulus: const [GroupFace('shape_star_blue', 5, scattered: true)],
    options: [
      for (var i = 0; i < options; i++)
        ChoiceCard('o$i', i == 0 ? const NumeralFace(5) : NumeralFace(i + 5)),
    ],
    answerOptionId: 'o0',
    errorTypes: const {'o1': 'off_by_one'},
    defaultErrorType: 'numeral_confusion',
  );

  test('judging: accepted cards are right, others carry their error', () {
    final t = trial();
    expect(t.judge('o0').correct, isTrue);
    expect(t.judge('o1').errorType, 'off_by_one');
    expect(t.judge('o2').errorType, 'numeral_confusion');
    expect(t.distractors.map((c) => c.optionId), ['o1', 'o2']);
  });

  test('numerals follow the child setting (D16)', () {
    expect(formatNumeral(12, eastern: false), '12');
    expect(formatNumeral(12, eastern: true), '١٢');
  });

  test('layout: never below 64 dp; many cards go to two rows', () {
    expect(
      ChoiceBoard.cardLayout(const Size(200, 40), 4, 140).size,
      ChoiceBoard.minCard,
    );
    expect(ChoiceBoard.cardLayout(const Size(600, 400), 6, 160).rows, 2);
    expect(ChoiceBoard.cardLayout(const Size(900, 160), 3, 140).rows, 1);
  });

  Future<List<String>> pump(
    WidgetTester tester,
    ChoiceBoardTrial t, {
    RunnerPhase phase = RunnerPhase.play,
    int hint = 0,
    bool eastern = false,
  }) async {
    final chosen = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: BinaaTheme.light(),
        home: Center(
          child: SizedBox(
            width: 760,
            height: 380,
            child: Builder(
              builder: (context) => ChoiceBoard(
                props: PlayAreaProps(
                  trial: t,
                  phase: phase,
                  hintLevel: hint,
                  wrongOptionId: null,
                  content: _shapes,
                  strings: strings,
                  addressee: Addressee.boy,
                  onChoose: chosen.add,
                  targetSize: 140,
                  easternNumerals: eastern,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return chosen;
  }

  AnswerCardState stateOf(WidgetTester tester, String id) =>
      tester.widget<AnswerCard>(find.byKey(Key('answerCard_$id'))).state;

  testWidgets('prompt, stimulus and cards; a tap reports the card', (
    tester,
  ) async {
    final chosen = await pump(tester, trial());
    expect(find.byKey(const Key('choicePrompt')), findsOneWidget);
    expect(find.text('Which group has more?'), findsOneWidget);
    expect(find.byKey(const Key('choiceStimulus')), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.tap(find.byKey(const Key('answerCard_o2')));
    expect(chosen, ['o2']);
  });

  testWidgets('Eastern Arabic digits on the cards', (tester) async {
    await pump(tester, trial(), eastern: true);
    expect(find.text('٥'), findsOneWidget);
  });

  testWidgets('hint ladder and modelling', (tester) async {
    await pump(tester, trial(), hint: 2);
    expect(stateOf(tester, 'o1'), AnswerCardState.dimmed);
    await pump(tester, trial(), hint: 3);
    expect(stateOf(tester, 'o1'), AnswerCardState.hidden);
    expect(stateOf(tester, 'o2'), AnswerCardState.dimmed);
    await pump(tester, trial(), phase: RunnerPhase.modelling, hint: 4);
    expect(stateOf(tester, 'o0'), AnswerCardState.modelled);
    await pump(tester, trial(), phase: RunnerPhase.feedbackCorrect);
    expect(stateOf(tester, 'o0'), AnswerCardState.correct);
  });

  testWidgets('a part shows only its own quarter of the picture (U03)', (
    tester,
  ) async {
    for (var part = 0; part < 4; part++) {
      await pump(
        tester,
        ChoiceBoardTrial(
          itemId: 'shape_heart_green',
          options: [
            ChoiceCard('p0', PartFace('shape_heart_green', part)),
            ChoiceCard('p1', PartFace('shape_star_blue', part)),
          ],
          answerOptionId: 'p0',
          defaultErrorType: 'shape_lure',
        ),
      );
      final card = find.byKey(const Key('answerCard_p0'));
      Rect rect(Type type) => tester.getRect(
        find.descendant(of: card, matching: find.byType(type)),
      );
      final window = rect(ClipRect);
      final picture = rect(ItemPicture);
      expect(picture.width, moreOrLessEquals(window.width * 2));
      expect(picture.height, moreOrLessEquals(window.height * 2));
      // Window and picture share the corner of this quarter.
      final corner = switch (part) {
        0 => (window.topLeft, picture.topLeft),
        1 => (window.topRight, picture.topRight),
        2 => (window.bottomLeft, picture.bottomLeft),
        _ => (window.bottomRight, picture.bottomRight),
      };
      expect((corner.$1 - corner.$2).distance, lessThan(0.01));
    }
  });

  testWidgets('parts and holes draw without errors', (tester) async {
    await pump(
      tester,
      ChoiceBoardTrial(
        itemId: 'shape_heart_green',
        stimulus: const [HoleFace('shape_heart_green', 1)],
        options: const [
          ChoiceCard('p0', PartFace('shape_heart_green', 1)),
          ChoiceCard('p1', PartFace('shape_star_blue', 1)),
          ChoiceCard('p2', IconFace(Icons.arrow_forward_rounded)),
          ChoiceCard('p3', CoveredFace()),
        ],
        answerOptionId: 'p0',
        defaultErrorType: 'shape_lure',
      ),
    );
    expect(find.byKey(const Key('choiceHole')), findsOneWidget);
    expect(find.byKey(const Key('choiceCovered')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the right piece moves into its place and stays (C76)', (
    tester,
  ) async {
    for (final covered in [false, true]) {
      final t = ChoiceBoardTrial(
        itemId: 'shape_heart_green',
        stimulus: [
          if (covered)
            const CoveredFace()
          else
            const HoleFace('shape_heart_green', 1),
        ],
        options: [
          ChoiceCard(
            'right',
            covered
                ? const ItemFace('shape_heart_green')
                : const PartFace('shape_heart_green', 1),
          ),
          const ChoiceCard('wrong', ItemFace('shape_star_blue')),
        ],
        answerOptionId: 'right',
        defaultErrorType: 'shape_lure',
      );
      final gap = find.byKey(Key(covered ? 'choiceCovered' : 'choiceHole'));
      final piece = find.byKey(const Key('gapPiece'));
      await pump(tester, t);
      expect(gap, findsOneWidget);
      expect(piece, findsNothing);
      await pump(tester, t, phase: RunnerPhase.feedbackCorrect);
      expect(piece, findsOneWidget);
      final start = tester.getCenter(piece);
      await tester.pump(const Duration(milliseconds: 400));
      final target = tester.getCenter(gap);
      expect(
        (tester.getCenter(piece) - target).distance,
        lessThan((start - target).distance),
      );
      await tester.pumpAndSettle();
      // The finished picture: no gap, no piece on its way.
      expect(gap, findsNothing);
      expect(piece, findsNothing);
      // A new question has its gap again.
      await pump(tester, t);
      expect(gap, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
