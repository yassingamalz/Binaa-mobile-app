import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): the tests use the real demo
/// activity.
Object? _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

const _activityId = 'ACT-MEMORY_SHAPE-0001';

Map<String, Object?> _activityJson() =>
    _json('shared/activities/$_activityId.json')! as Map<String, Object?>;

ActivityConfig _activity({
  Map<String, Object?>? engineParams,
  int? questionCount,
}) => ActivityConfig.fromJson({
  ..._activityJson(),
  'engineParams': ?engineParams,
  'questionCount': ?questionCount,
});

final ContentSet _shapes = ContentSet.fromJson(
  _json('shared/content-sets/CS-SHAPES-01.json'),
);

/// The two cards of each pair of [board].
List<List<MemoryCard>> _pairs(MemoryBoard board) => [
  for (final item in {for (final c in board.cards) c.itemId})
    board.pairOf(item),
];

String _option(List<MemoryCard> pair) =>
    MemoryCardsPreset.pairOption(pair[0].cardId, pair[1].cardId);

void main() {
  const preset = MemoryCardsPreset();

  group('preset', () {
    test('the demo activity passes the registry checks', () {
      final registry = EngineRegistry();
      registerPairingFamily(registry);
      expect(registry.engineIds, contains(MemoryCardsPreset.id));
      expect(registry.resolve(_activity(), _shapes), same(preset));
      expect(preset.familyId, 'F2_PAIRING');
      expect(MemoryCardsPreset.id.value, 'ENG.MEMORY_CARDS');
    });

    test('the activity texts and voices exist in both locales', () {
      for (final locale in ['ar', 'en']) {
        final texts =
            _json('$locale/activities/$_activityId.json')!
                as Map<String, Object?>;
        expect(texts.keys, containsAll(['title', 'instruction', 'cardBack']));
        final strings = ContentStrings.fromJson(
          ContentLocale.fromWire(locale),
          texts,
        );
        expect(strings.has(MemoryCardBack.labelKey), isTrue);
      }
      final ar =
          _json('ar/activities/$_activityId.json')! as Map<String, Object?>;
      expect(ar['instruction'], {
        'boy': 'ابحث عن الأزواج المتطابقة',
        'girl': 'ابحثي عن الأزواج المتطابقة',
      });
      final config = _activity();
      // Draft voices (BK-119).
      final spokenAr = config.instructions[ContentLocale.ar]!;
      expect(spokenAr.audio, 'ar/audio/instr/instr_memory.mp3');
      expect(spokenAr.audioGirl, 'ar/audio/instr/instr_memory_girl.mp3');
      final spokenEn = config.instructions[ContentLocale.en]!;
      expect(spokenEn.audio, 'en/audio/instr/instr_memory.mp3');
    });

    for (final n in [2, 4, 6, 8]) {
      test('$n pairs: one board, each item on exactly two cards', () {
        final config = _activity(
          engineParams: {
            'pairCount': n,
            'pairType': 'identical',
            'flipBackDelayMs': 1200,
          },
          questionCount: n,
        );
        preset.validate(config, _shapes);
        for (var seed = 0; seed < 30; seed++) {
          final trials = preset.planTrials(config, _shapes, Random(seed));
          expect(trials, hasLength(n));
          final board = trials.first.board;
          expect(trials.every((t) => identical(t.board, board)), isTrue);
          expect(
            [for (final t in trials) t.pairIndex],
            [for (var k = 0; k < n; k++) k],
          );
          expect(board.cards, hasLength(2 * n));
          expect(
            [for (final c in board.cards) c.cardId],
            [for (var c = 0; c < 2 * n; c++) 'b0_c$c'],
          );
          final counts = <String, int>{};
          for (final c in board.cards) {
            counts[c.itemId] = (counts[c.itemId] ?? 0) + 1;
          }
          expect(counts, hasLength(n));
          expect(counts.values, everyElement(2));
          expect(board.flipBackDelay, const Duration(milliseconds: 1200));
        }
      });
    }

    test('up to 4 pairs: every pair has its own shape and colour', () {
      for (var seed = 0; seed < 30; seed++) {
        final board = preset
            .planTrials(_activity(), _shapes, Random(seed))
            .first
            .board;
        final items = [
          for (final p in _pairs(board)) _shapes.item(p[0].itemId),
        ];
        expect({for (final i in items) i.tags['shape']}, hasLength(4));
        expect({for (final i in items) i.tags['color']}, hasLength(4));
      }
    });

    test('questionCount 8 with 4 pairs: two boards', () {
      final trials = preset.planTrials(
        _activity(questionCount: 8),
        _shapes,
        Random(1),
      );
      expect(trials, hasLength(8));
      expect(trials[3].board.boardIndex, 0);
      expect(trials[4].board.boardIndex, 1);
      expect(trials[4].board.cards.first.cardId, 'b1_c0');
      expect(identical(trials[3].board, trials[4].board), isFalse);
    });

    test('the same seed plans the same board', () {
      String plan(int seed) => [
        for (final c
            in preset
                .planTrials(_activity(), _shapes, Random(seed))
                .first
                .board
                .cards)
          c.itemId,
      ].join(',');
      expect(plan(7), plan(7));
      expect(plan(7), isNot(plan(8)));
    });

    test('judging: a pair is right and stays found; itemId is its item', () {
      final trials = preset.planTrials(_activity(), _shapes, Random(2));
      final board = trials.first.board;
      final pairs = _pairs(board);
      // The child finds the pairs in any order: here the last one first.
      final first = pairs.last;
      expect(preset.evaluate(trials[0], _option(first)).correct, isTrue);
      expect(board.foundItems, [first[0].itemId]);
      expect(trials[0].itemId, first[0].itemId);
      // The same pair again is not a new pair.
      expect(preset.evaluate(trials[1], _option(first)).correct, isFalse);
      // Order of the two cards does not matter.
      final second = pairs.first;
      expect(
        preset
            .evaluate(
              trials[1],
              MemoryCardsPreset.pairOption(second[1].cardId, second[0].cardId),
            )
            .correct,
        isTrue,
      );
      expect(trials[1].itemId, second[0].itemId);
      expect(board.unfoundItems, hasLength(2));
    });

    test('judging: two different cards are "mismatch", the same two again '
        '"repeat_mismatch"', () {
      final trial = preset.planTrials(_activity(), _shapes, Random(3)).first;
      final pairs = _pairs(trial.board);
      final a = pairs[0][0].cardId;
      final b = pairs[1][0].cardId;
      final c = pairs[2][1].cardId;
      final r1 = preset.evaluate(trial, MemoryCardsPreset.pairOption(a, b));
      expect(r1.correct, isFalse);
      expect(r1.errorType, 'mismatch');
      expect(
        preset.evaluate(trial, MemoryCardsPreset.pairOption(b, a)).errorType,
        'repeat_mismatch',
      );
      expect(
        preset.evaluate(trial, MemoryCardsPreset.pairOption(a, c)).errorType,
        MemoryCardsPreset.mismatch,
      );
      for (final bad in ['', a, '$a+$a', '$a+nope', 'x+y+z']) {
        expect(preset.evaluate(trial, bad).correct, isFalse, reason: bad);
      }
      expect(trial.board.foundItems, isEmpty);
    });

    test('answerOf: the first pair left, in card order', () {
      final trials = preset.planTrials(_activity(), _shapes, Random(4));
      final board = trials.first.board;
      for (final t in trials) {
        final answer = preset.answerOf(t);
        final cards = MemoryCardsPreset.cardsOf(answer)!;
        expect(board.card(cards.$1)!.itemId, board.unfoundItems.first);
        expect(preset.evaluate(t, answer).correct, isTrue);
      }
      expect(board.unfoundItems, isEmpty);
      expect(board.foundItems, hasLength(4));
    });

    test('params are checked with the field path', () {
      void fails(Map<String, Object?> params, String path, {int? questions}) {
        expect(
          () => preset.validate(
            _activity(engineParams: params, questionCount: questions),
            _shapes,
          ),
          throwsA(
            isA<ActivityDataException>().having((e) => e.path, 'path', path),
          ),
          reason: '$params',
        );
      }

      for (final bad in [1, 9]) {
        fails({
          'pairCount': bad,
          'flipBackDelayMs': 1000,
        }, 'engineParams.pairCount');
      }
      fails({'pairCount': 4}, 'engineParams.flipBackDelayMs');
      fails({
        'pairCount': 4,
        'flipBackDelayMs': 9000,
      }, 'engineParams.flipBackDelayMs');
      fails({
        'pairCount': 4,
        'pairType': 'related',
        'flipBackDelayMs': 1000,
      }, 'engineParams.pairType');
      fails(
        {'pairCount': 4, 'flipBackDelayMs': 1000},
        'questionCount',
        questions: 6,
      );
    });

    test('content too small for the pairs is rejected', () {
      final config = ActivityConfig.fromJson({
        ..._activityJson(),
        'engineParams': {'pairCount': 5, 'flipBackDelayMs': 1000},
        'questionCount': 5,
        'contentRef': {
          'contentSetId': 'CS-SHAPES-01',
          'selection': 'random',
          'itemTags': {'shape': 'circle'},
        },
      });
      expect(
        () => preset.validate(config, _shapes),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'engineParams.pairCount',
          ),
        ),
      );
    });

    test('a skill outside COG.MEM / VIS.MEM is not eligible', () {
      final config = ActivityConfig.fromJson({
        ..._activityJson(),
        'targetSkills': {'primary': 'VIS.MAS', 'secondary': <String>[]},
      });
      final registry = EngineRegistry();
      registerPairingFamily(registry);
      expect(
        () => registry.resolve(config, _shapes),
        throwsA(isA<ActivityDataException>()),
      );
    });

    group('card views', () {
      late List<MemoryCardsTrial> trials;
      late MemoryBoard board;
      late List<List<MemoryCard>> pairs;

      setUp(() {
        trials = preset.planTrials(_activity(), _shapes, Random(5));
        board = trials.first.board;
        pairs = _pairs(board);
      });

      PlayAreaProps props({
        int trial = 0,
        RunnerPhase phase = RunnerPhase.play,
        int hint = 0,
      }) => PlayAreaProps(
        trial: trials[trial],
        phase: phase,
        hintLevel: hint,
        wrongOptionId: null,
        content: _shapes,
        strings: ContentStrings(ContentLocale.en, const {}),
        addressee: Addressee.boy,
        onChoose: (_) {},
        targetSize: 100,
      );

      MemoryCardView view(
        PlayAreaProps p,
        MemoryCard card, {
        List<String> open = const [],
        List<String> shown = const [],
        String? hintItem,
      }) => MemoryCardsPreset.cardView(
        p,
        card,
        open: open,
        shown: shown,
        hintItem: hintItem,
      );

      const down = MemoryCardView(
        faceUp: false,
        state: AnswerCardState.normal,
        tappable: true,
      );

      test('start: all face down and tappable', () {
        for (final c in board.cards) {
          expect(view(props(), c), down);
        }
      });

      test('open and shown cards are face up; try again while feedback', () {
        final a = pairs[0][0];
        final b = pairs[1][0];
        expect(view(props(), a, open: [a.cardId]).faceUp, isTrue);
        expect(view(props(), a, open: [a.cardId]).tappable, isFalse);
        final p = props(phase: RunnerPhase.feedbackTryAgain);
        expect(
          view(p, b, shown: [a.cardId, b.cardId]).state,
          AnswerCardState.tryAgain,
        );
        expect(view(p, pairs[2][0]).tappable, isFalse, reason: 'closed');
      });

      test('a found pair: correct while praised, then face up', () {
        preset.evaluate(trials[0], _option(pairs[1]));
        final praised = props(phase: RunnerPhase.feedbackCorrect);
        expect(
          view(praised, pairs[1][0]),
          const MemoryCardView(faceUp: true, state: AnswerCardState.correct),
        );
        expect(
          view(props(trial: 1), pairs[1][1]),
          const MemoryCardView(faceUp: true, state: AnswerCardState.normal),
        );
        // In the next trial's praise, the earlier pair is not "correct".
        preset.evaluate(trials[1], _option(pairs[2]));
        final next = props(trial: 1, phase: RunnerPhase.feedbackCorrect);
        expect(view(next, pairs[1][0]).state, AnswerCardState.normal);
        expect(view(next, pairs[2][0]).state, AnswerCardState.correct);
      });

      test('hint levels 2 and 3, and the model', () {
        final hint = pairs[0][0].itemId;
        final keep = board.unfoundItems.firstWhere((i) => i != hint);
        List<MemoryCardView> all(PlayAreaProps p) => [
          for (final c in board.cards) view(p, c, hintItem: hint),
        ];

        expect(all(props(hint: 1)), everyElement(down));

        final l2 = all(props(hint: 2));
        for (final (i, c) in board.cards.indexed) {
          expect(l2[i].glow, c.itemId == hint);
          expect(l2[i].state, AnswerCardState.normal);
        }

        final l3 = all(props(hint: 3));
        for (final (i, c) in board.cards.indexed) {
          expect(l3[i].glow, c.itemId == hint);
          expect(
            l3[i].state,
            c.itemId == hint || c.itemId == keep
                ? AnswerCardState.normal
                : AnswerCardState.dimmed,
          );
          expect(l3[i].tappable, isTrue, reason: 'faded cards stay open');
        }

        final model = all(props(phase: RunnerPhase.modelling, hint: 4));
        for (final (i, c) in board.cards.indexed) {
          expect(
            model[i],
            c.itemId == hint
                ? const MemoryCardView(
                    faceUp: true,
                    state: AnswerCardState.modelled,
                    tappable: true,
                  )
                : const MemoryCardView(
                    faceUp: false,
                    state: AnswerCardState.dimmed,
                  ),
          );
        }
      });
    });
  });

  group('play area', () {
    final strings = ContentStrings.fromJson(ContentLocale.en, {
      ...(_json('en/content-sets/CS-SHAPES-01.json')! as Map<String, Object?>),
      ...(_json('en/activities/$_activityId.json')! as Map<String, Object?>),
    });
    final arStrings = ContentStrings.fromJson(ContentLocale.ar, {
      ...(_json('ar/content-sets/CS-SHAPES-01.json')! as Map<String, Object?>),
      ...(_json('ar/activities/$_activityId.json')! as Map<String, Object?>),
    });

    /// phone_small landscape (800 × 360) minus the play chrome.
    const phoneArea = Size(560, 200);

    /// ipad11 landscape (1194 × 834) minus the play chrome.
    const tabletArea = Size(1000, 560);

    late List<MemoryCardsTrial> trials;
    setUp(() => trials = preset.planTrials(_activity(), _shapes, Random(2)));

    Future<List<String>> pump(
      WidgetTester tester, {
      int trial = 0,
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      Size size = phoneArea,
      double targetSize = 120,
      TextDirection direction = TextDirection.ltr,
      ContentStrings? texts,
      BinaaThemeMode mode = BinaaThemeMode.standard,
      List<String>? chosen,
    }) async {
      final out = chosen ?? <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: BinaaTheme.forMode(mode),
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: trials[trial],
                      phase: phase,
                      hintLevel: hint,
                      wrongOptionId: null,
                      content: _shapes,
                      strings: texts ?? strings,
                      addressee: Addressee.boy,
                      onChoose: out.add,
                      targetSize: targetSize,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return out;
    }

    Finder card(MemoryCard c) => find.byKey(Key('memoryCard_${c.cardId}'));
    bool faceUp(WidgetTester tester, MemoryCard c) => tester
        .widget<FlipCard>(
          find.descendant(of: card(c), matching: find.byType(FlipCard)),
        )
        .faceUp;

    testWidgets('phone_small landscape: 4 × 2 grid, cards ≥ 64 dp', (
      tester,
    ) async {
      await pump(tester);
      final board = trials.first.board;
      expect(find.byType(MemoryCardBack), findsNWidgets(8));
      for (final c in board.cards) {
        final s = tester.getSize(card(c));
        expect(s.shortestSide, greaterThanOrEqualTo(64));
      }
      final rows = {
        for (final c in board.cards) tester.getCenter(card(c)).dy.round(),
      };
      expect(rows, hasLength(2));
      expect(tester.takeException(), isNull);
    });

    test('grid: 4 × 2 in landscape, never below 64 dp', () {
      final g = MemoryCardsPlayArea.gridFor(phoneArea, 8, 120);
      expect((g.columns, g.rows), (4, 2));
      expect(g.size, greaterThanOrEqualTo(64));
      final tall = MemoryCardsPlayArea.gridFor(const Size(500, 900), 8, 200);
      expect((tall.columns, tall.rows), (2, 4));
      expect(
        MemoryCardsPlayArea.gridFor(const Size(200, 60), 16, 140).size,
        MemoryCardsPlayArea.minCard,
      );
      final sixteen = MemoryCardsPlayArea.gridFor(phoneArea, 16, 120);
      expect(sixteen.size, greaterThanOrEqualTo(64));
    });

    testWidgets('tablet area: cards keep their preferred size', (tester) async {
      await pump(tester, size: tabletArea, targetSize: 180);
      expect(
        tester.getSize(card(trials.first.board.cards.first)).width,
        moreOrLessEquals(180, epsilon: 1),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('RTL puts the first card at the right, LTR at the left', (
      tester,
    ) async {
      final board = trials.first.board;
      await pump(tester);
      expect(
        tester.getCenter(card(board.cards[0])).dx,
        lessThan(tester.getCenter(card(board.cards[1])).dx),
      );
      await pump(tester, direction: TextDirection.rtl, texts: arStrings);
      expect(
        tester.getCenter(card(board.cards[0])).dx,
        greaterThan(tester.getCenter(card(board.cards[1])).dx),
      );
    });

    testWidgets('two different cards: one attempt, they turn back after the '
        'delay', (tester) async {
      final board = trials.first.board;
      final pairs = _pairs(board);
      final a = pairs[0][0];
      final b = pairs[1][0];
      final chosen = await pump(tester);
      await tester.tap(card(a));
      await tester.pump();
      expect(faceUp(tester, a), isTrue);
      expect(chosen, isEmpty);
      await tester.tap(card(b));
      await tester.pump();
      expect(chosen, [MemoryCardsPreset.pairOption(a.cardId, b.cardId)]);
      expect(faceUp(tester, a), isTrue);
      expect(faceUp(tester, b), isTrue);
      await tester.pump(const Duration(milliseconds: 1300));
      expect(faceUp(tester, a), isFalse);
      expect(faceUp(tester, b), isFalse);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('during feedback the cards stay up and nothing turns', (
      tester,
    ) async {
      final board = trials.first.board;
      final pairs = _pairs(board);
      final a = pairs[0][0];
      final b = pairs[1][0];
      final chosen = <String>[];
      await pump(tester, chosen: chosen);
      await tester.tap(card(a));
      await tester.pump();
      await tester.tap(card(b));
      // The runner moves to "try again".
      await pump(tester, phase: RunnerPhase.feedbackTryAgain, chosen: chosen);
      await tester.pump(const Duration(milliseconds: 1300));
      expect(faceUp(tester, a), isTrue, reason: 'board closed: still shown');
      await tester.tap(card(pairs[2][0]), warnIfMissed: false);
      await tester.pump();
      expect(faceUp(tester, pairs[2][0]), isFalse);
      // The board reopens: the delay is over, so they turn back.
      await pump(tester, chosen: chosen);
      await tester.pumpAndSettle();
      expect(faceUp(tester, a), isFalse);
      expect(chosen, hasLength(1));
    });

    testWidgets('a tap during the delay turns the two back at once', (
      tester,
    ) async {
      final pairs = _pairs(trials.first.board);
      final chosen = await pump(tester);
      await tester.tap(card(pairs[0][0]));
      await tester.pump();
      await tester.tap(card(pairs[1][0]));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(card(pairs[2][0]));
      await tester.pump();
      expect(faceUp(tester, pairs[0][0]), isFalse);
      expect(faceUp(tester, pairs[1][0]), isFalse);
      expect(faceUp(tester, pairs[2][0]), isTrue);
      expect(chosen, hasLength(1));
      await tester.pumpAndSettle();
    });

    testWidgets('a pair stays face up and its cards take no tap', (
      tester,
    ) async {
      final pairs = _pairs(trials.first.board);
      final pair = pairs[3];
      final chosen = <String>[];
      // onChoose plays the runner: it judges the pair.
      await pump(tester, chosen: chosen);
      await tester.tap(card(pair[0]));
      await tester.pump();
      await tester.tap(card(pair[1]));
      preset.evaluate(trials[0], chosen.single);
      await pump(tester, phase: RunnerPhase.feedbackCorrect, chosen: chosen);
      await tester.pumpAndSettle();
      expect(faceUp(tester, pair[0]), isTrue);
      expect(find.byKey(const Key('answerCorrectBadge')), findsNWidgets(2));
      await pump(tester, trial: 1, chosen: chosen);
      await tester.pumpAndSettle();
      expect(faceUp(tester, pair[1]), isTrue);
      expect(find.byKey(const Key('answerCorrectBadge')), findsNothing);
      await tester.tap(card(pair[0]), warnIfMissed: false);
      await tester.pump();
      expect(chosen, hasLength(1));
    });

    testWidgets('hint 2: the partner of the open card glows', (tester) async {
      final pairs = _pairs(trials.first.board);
      final open = pairs[2][1];
      final chosen = await pump(tester);
      await tester.tap(card(open));
      await tester.pump();
      await pump(tester, hint: 2, chosen: chosen);
      await tester.pumpAndSettle();
      final glowing = find.byKey(const Key('memoryCardBackGlow'));
      expect(glowing, findsOneWidget);
      expect(
        find.descendant(of: card(pairs[2][0]), matching: glowing),
        findsOneWidget,
      );
    });

    testWidgets('model: the hint pair is shown, the child taps both', (
      tester,
    ) async {
      final hint = trials.first.board.pairOf(
        trials.first.board.unfoundItems.first,
      );
      final chosen = await pump(tester, phase: RunnerPhase.modelling, hint: 4);
      // The model glow pulses: no settling.
      await tester.pump(const Duration(milliseconds: 500));
      expect(faceUp(tester, hint[0]), isTrue);
      expect(faceUp(tester, hint[1]), isTrue);
      final other = trials.first.board.cards.firstWhere(
        (c) => c.itemId != hint[0].itemId,
      );
      await tester.tap(card(other), warnIfMissed: false);
      await tester.tap(card(hint[1]));
      await tester.pump();
      expect(chosen, isEmpty);
      await tester.tap(card(hint[0]));
      await tester.pump();
      expect(chosen, [
        MemoryCardsPreset.pairOption(hint[1].cardId, hint[0].cardId),
      ]);
    });

    testWidgets('low-stimulation: the turn is instant', (tester) async {
      final a = trials.first.board.cards.first;
      await pump(tester, mode: BinaaThemeMode.lowStimulation);
      await tester.tap(card(a));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        find.descendant(of: card(a), matching: find.byType(AnswerCard)),
        findsOneWidget,
      );
    });

    testWidgets('standard: the turn is a short flip', (tester) async {
      final a = trials.first.board.cards.first;
      await pump(tester);
      await tester.tap(card(a));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card(a), matching: find.byType(AnswerCard)),
        findsOneWidget,
      );
    });

    testWidgets('high contrast draws without errors', (tester) async {
      await pump(tester, mode: BinaaThemeMode.highContrast, hint: 2);
      expect(tester.takeException(), isNull);
    });

    for (final ar in [false, true]) {
      testWidgets('screen readers hear "face-down card" and the item names '
          '(${ar ? 'ar' : 'en'})', (tester) async {
        final handle = tester.ensureSemantics();
        final board = trials.first.board;
        final texts = ar ? arStrings : strings;
        await pump(tester, texts: texts);
        expect(
          find.bySemanticsLabel(texts.text(MemoryCardBack.labelKey)),
          findsNWidgets(8),
        );
        await tester.tap(card(board.cards.first));
        await tester.pumpAndSettle();
        final item = _shapes.item(board.cards.first.itemId);
        expect(
          find.bySemanticsLabel(texts.text(item.labelKey)),
          findsOneWidget,
        );
        handle.dispose();
      });
    }
  });
}
