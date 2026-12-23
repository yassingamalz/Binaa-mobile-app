import 'dart:math';

import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'c3b_helpers.dart';

const _sequence = 'ACT-SEQUENCE_COMPLETE-0001';
const _puzzle = 'ACT-DRAG_PUZZLE-0001';
const _rule = 'ACT-RULE_SWITCH-0001';

void main() {
  final shapes = contentSet('CS-SHAPES-01');
  final objects = contentSet('CS-OBJECTS-01');

  test('registry: five presets, RULE_SWITCH only with gap drafts', () {
    final plain = EngineRegistry();
    registerSlotsFamily(plain);
    expect(plain.engineIds, [
      CategorySortPreset.id,
      SequenceCompletePreset.id,
      DragPuzzlePreset.id,
      RoutineOrderPreset.id,
      SentenceBuilderPreset.id,
    ]);
    final drafts = EngineRegistry();
    registerSlotsFamily(drafts, gapDrafts: true);
    expect(drafts.engineIds, contains(RuleSwitchPreset.id));
    expect(drafts.resolve(activity(_rule), shapes), isA<RuleSwitchPreset>());
  });

  group('ENG.SEQUENCE_COMPLETE', () {
    const preset = SequenceCompletePreset();

    test('the demo resolves; texts in both locales', () {
      final registry = EngineRegistry();
      registerSlotsFamily(registry);
      expect(registry.resolve(activity(_sequence), shapes), same(preset));
      for (final l in [ContentLocale.ar, ContentLocale.en]) {
        expect(strings(_sequence, l).has('instruction'), isTrue);
      }
    });

    test('params errors', () {
      expect(
        () =>
            preset.validate(withParams(_sequence, {'pattern': 'ABCD'}), shapes),
        dataError('engineParams.pattern'),
      );
      expect(
        () => preset.validate(
          withParams(_sequence, {'visibleLength': 3}),
          shapes,
        ),
        dataError('engineParams.visibleLength'),
      );
      expect(
        () => preset.validate(
          withParams(_sequence, {'answerMode': 'dragIntoSlot'}),
          shapes,
        ),
        dataError('engineParams.answerMode'),
      );
      expect(
        () => preset.validate(
          withParams(_sequence, {'patternBy': 'size'}),
          shapes,
        ),
        dataError('engineParams.patternBy'),
      );
    });

    test(
      'planTrials: the row repeats the pattern; the answer continues it',
      () {
        final config = withParams(_sequence, {
          'pattern': 'ABB',
          'visibleLength': 7,
        });
        final a = preset.planTrials(config, shapes, Random(4));
        final b = preset.planTrials(config, shapes, Random(4));
        expect(a.length, config.questionCount);
        for (var i = 0; i < a.length; i++) {
          final t = a[i];
          expect(t.answerOptionId, b[i].answerOptionId);
          expect(t.options, hasLength(3));
          expect(t.stimulus, hasLength(7));
          expect(t.stimulus.last, isA<CoveredFace>());
          final row = [
            for (final f in t.stimulus.take(6)) (f as ItemFace).itemId,
          ];
          expect(row[1], row[2]);
          expect(row[0], row[3]);
          expect(row[0], isNot(row[1]));
          // Place 7 of ABB ABB A is A again.
          final answer = t.options.firstWhere(
            (o) => o.optionId == t.answerOptionId,
          );
          expect((answer.face as ItemFace).itemId, row[0]);
          expect(preset.evaluate(t, t.answerOptionId).correct, isTrue);
          final wrong = t.distractors.first.optionId;
          expect(preset.evaluate(t, wrong).errorType, 'wrong_element');
        }
      },
    );

    testWidgets('the board renders the row and reports a tap (RTL)', (
      tester,
    ) async {
      final t = preset.planTrials(activity(_sequence), shapes, Random(1)).first;
      final chosen = <String>[];
      await pumpArea(
        tester,
        (context) => preset.buildPlayArea(
          context,
          playProps(
            trial: t,
            content: shapes,
            strings: strings(_sequence, ContentLocale.ar),
            onChoose: chosen.add,
          ),
        ),
        // phone_small: the six-picture row is width-bound.
        size: const Size(640, 360),
        rtl: true,
      );
      expect(find.byKey(const Key('choiceStimulus')), findsOneWidget);
      expect(find.byKey(const Key('choiceCovered')), findsOneWidget);
      final card = find.byKey(Key('answerCard_${t.answerOptionId}'));
      expect(tester.getSize(card).width, greaterThanOrEqualTo(64));
      await tester.tap(card);
      expect(chosen, [t.answerOptionId]);
    });
  });

  group('ENG.DRAG_PUZZLE', () {
    const preset = DragPuzzlePreset();

    test('the demo resolves', () {
      final registry = EngineRegistry();
      registerSlotsFamily(registry);
      expect(registry.resolve(activity(_puzzle), objects), same(preset));
    });

    test('params errors', () {
      expect(
        () => preset.validate(withParams(_puzzle, {'pieceCount': 9}), objects),
        dataError('engineParams.pieceCount'),
      );
      expect(
        () => preset.validate(withParams(_puzzle, {'rotation': true}), objects),
        dataError('engineParams.rotation'),
      );
      expect(
        () => preset.validate(
          withParams(_puzzle, {'tapToPlace': false}),
          objects,
        ),
        dataError('engineParams.tapToPlace'),
      );
      expect(
        () => preset.validate(
          withParams(_puzzle, {'pieceShape': 'strips'}),
          objects,
        ),
        dataError('engineParams.pieceShape'),
      );
      expect(
        () => preset.validate(activity(_puzzle), shapes),
        dataError('contentRef.itemTags'),
      );
    });

    test(
      'planTrials: deterministic, shuffled tray, pictures from the pool',
      () {
        final config = activity(_puzzle);
        final a = preset.planTrials(config, objects, Random(8));
        final b = preset.planTrials(config, objects, Random(8));
        for (var i = 0; i < a.length; i++) {
          expect(a[i].itemId, b[i].itemId);
          expect(a[i].tray, b[i].tray);
          expect(a[i].tray.toSet(), {0, 1, 2, 3});
          expect(a[i].tray, isNot([0, 1, 2, 3]));
          expect(objects.item(a[i].itemId).tags['group'], 'animal');
          expect(a[i].ghostOpacity, 0.25);
          if (i > 0) expect(a[i].itemId, isNot(a[i - 1].itemId));
        }
        final t = a.first;
        expect(preset.evaluate(t, '0>1>2>3').correct, isTrue);
        final r = preset.evaluate(t, '0>2>1>3');
        expect(r.errorType, 'wrong_slot');
        expect(r.errorDetail, '2');
      },
    );

    group('play area', () {
      final trial = preset
          .planTrials(activity(_puzzle), objects, Random(2))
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
                _puzzle,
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

      Finder piece(int p) => find.byKey(Key('puzzlePiece_$p'));
      Finder slot(int s) => find.byKey(Key('puzzleSlot_$s'));

      testWidgets('every piece and place shows its own quarter (U03)', (
        tester,
      ) async {
        await pump(tester);
        for (var part = 0; part < 4; part++) {
          for (final at in [piece(part), slot(part)]) {
            final window = tester.getRect(
              find
                  .descendant(
                    of: at,
                    matching: find.byWidgetPredicate((w) => w is ClipRect),
                  )
                  .first,
            );
            final picture = tester.getRect(
              find.descendant(of: at, matching: find.byType(ItemPicture)),
            );
            // Twice the window, without the empty edge of the file (C84).
            const edge = FaceView.imageMargin;
            expect(
              picture.width,
              moreOrLessEquals(window.width * 2 / (1 - 2 * edge)),
            );
            final inked = picture.deflate(picture.width * edge);
            final corner = switch (part) {
              0 => window.topLeft - inked.topLeft,
              1 => window.topRight - inked.topRight,
              2 => window.bottomLeft - inked.bottomLeft,
              _ => window.bottomRight - inked.bottomRight,
            };
            expect(corner.distance, lessThan(0.01), reason: 'part $part');
            // The piece fills most of its card.
            expect(window.width, greaterThan(tester.getSize(at).width * 0.85));
          }
        }
      });

      testWidgets('tap a piece then a slot; full board reported once', (
        tester,
      ) async {
        final chosen = await pump(tester);
        for (var i = 0; i < 4; i++) {
          expect(tester.getSize(piece(i)).width, greaterThanOrEqualTo(64));
          expect(tester.getSize(slot(i)).width, greaterThanOrEqualTo(64));
        }
        await tester.tap(piece(2));
        await tester.pump();
        expect(find.byKey(const Key('puzzleSelected')), findsOneWidget);
        await tester.tap(slot(1));
        await tester.pump();
        for (final s in [0, 2, 3]) {
          await tester.tap(piece([0, 1, 3][[0, 2, 3].indexOf(s)]));
          await tester.pump();
          await tester.tap(slot(s));
          await tester.pump();
        }
        expect(chosen, ['0>2>1>3']);
        expect(tester.takeException(), isNull);
      });

      testWidgets('drag a piece onto its slot', (tester) async {
        final chosen = await pump(tester);
        for (var p = 0; p < 4; p++) {
          await tester.drag(
            piece(p),
            tester.getCenter(slot(p)) - tester.getCenter(piece(p)),
          );
          await tester.pumpAndSettle();
        }
        expect(chosen, ['0>1>2>3']);
      });

      testWidgets('RTL: the tray is at the start (right); board not mirrored', (
        tester,
      ) async {
        await pump(tester, rtl: true);
        final tray = tester.getCenter(find.byKey(const Key('puzzleTray'))).dx;
        final board = tester.getCenter(find.byKey(const Key('puzzleBoard'))).dx;
        expect(tray, greaterThan(board));
        expect(
          tester.getCenter(slot(0)).dx,
          lessThan(tester.getCenter(slot(1)).dx),
        );
      });

      testWidgets('modelling: only the next piece into its own slot', (
        tester,
      ) async {
        final chosen = await pump(
          tester,
          phase: RunnerPhase.modelling,
          hint: 4,
        );
        final next = trial.tray.first;
        final other = trial.tray[1];
        await tester.tap(piece(other));
        await tester.pump();
        expect(find.byKey(const Key('puzzleSelected')), findsNothing);
        // A tap on a wrong slot does nothing; on its own slot it places.
        await tester.tap(slot((next + 1) % 4));
        await tester.pump();
        await tester.tap(slot(next));
        await tester.pump();
        for (final p in trial.tray.skip(1)) {
          await tester.tap(slot(p));
          await tester.pump();
        }
        expect(chosen, ['0>1>2>3']);
      });
    });
  });

  group('ENG.RULE_SWITCH (gap draft #26)', () {
    const preset = RuleSwitchPreset();

    test('params errors', () {
      expect(
        () => preset.validate(
          withParams(_rule, {
            'rules': ['color', 'color'],
          }),
          shapes,
        ),
        dataError('engineParams.rules[1]'),
      );
      expect(
        () => preset.validate(withParams(_rule, {'switchAfter': 8}), shapes),
        dataError('engineParams.switchAfter'),
      );
      expect(
        () => preset.validate(
          withParams(_rule, {
            'binSamples': ['shape_circle_blue', 'shape_circle_orange'],
          }),
          shapes,
        ),
        dataError('engineParams.binSamples'),
      );
      expect(
        () => preset.validate(
          withParams(_rule, {
            'ruleLabels': {'color': 'rule_color'},
          }),
          shapes,
        ),
        dataError('engineParams.ruleLabels'),
      );
      expect(
        () => preset.validate(
          withParams(_rule, {
            'binSamples': ['nope', 'shape_square_orange'],
          }),
          shapes,
        ),
        dataError('engineParams.binSamples[0]'),
      );
    });

    test('planTrials: the rule changes after switchAfter; perseveration', () {
      final config = activity(_rule);
      final a = preset.planTrials(config, shapes, Random(6));
      final b = preset.planTrials(config, shapes, Random(6));
      expect(a.length, 8);
      for (var i = 0; i < a.length; i++) {
        final t = a[i];
        expect(t.sortItemId, b[i].sortItemId);
        expect(t.rule, i < 4 ? 'color' : 'shape');
        expect(t.ruleLabelKey, i < 4 ? 'rule_color' : 'rule_shape');
        expect(t.bins.map((x) => x.sampleItemId), [
          'shape_circle_blue',
          'shape_square_orange',
        ]);
        expect(
          t.sortItemId,
          isIn(['shape_circle_orange', 'shape_square_blue']),
        );
        final item = shapes.item(t.sortItemId);
        expect(t.rightBin.value, item.tags[t.rule]);
        final wrong = t.wrongBins.single.optionId;
        expect(preset.evaluate(t, t.rightOptionId).correct, isTrue);
        expect(
          preset.evaluate(t, wrong).errorType,
          i < 4 ? 'wrong_bin' : 'perseveration',
        );
        if (i > 0) expect(t.sortItemId, isNot(a[i - 1].sortItemId));
      }
    });

    testWidgets('the rule cue shows; bins take taps (tap-to-place)', (
      tester,
    ) async {
      final trials = preset.planTrials(activity(_rule), shapes, Random(1));
      for (final t in [trials.first, trials.last]) {
        final chosen = <String>[];
        await pumpArea(
          tester,
          (context) => preset.buildPlayArea(
            context,
            playProps(
              trial: t,
              content: shapes,
              strings: strings(_rule, ContentLocale.ar),
              addressee: Addressee.girl,
              onChoose: chosen.add,
            ),
          ),
          size: const Size(640, 400),
          rtl: true,
        );
        expect(find.byKey(Key('ruleCue_${t.rule}')), findsOneWidget);
        expect(
          find.text(t.rule == 'color' ? 'صنّفي حسب اللون' : 'صنّفي حسب الشكل'),
          findsOneWidget,
        );
        final bin = find.byKey(Key('answerCard_${t.rightOptionId}'));
        expect(tester.getSize(bin).width, greaterThanOrEqualTo(64));
        await tester.tap(bin);
        await tester.pump();
        expect(chosen, [t.rightOptionId]);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
