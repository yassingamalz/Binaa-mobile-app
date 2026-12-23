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

const _activityId = 'ACT-MATCH_SHAPE-0001';

Map<String, Object?> _activityJson() =>
    _json('shared/activities/$_activityId.json')! as Map<String, Object?>;

ActivityConfig _activity([Map<String, Object?>? engineParams]) =>
    ActivityConfig.fromJson({
      ..._activityJson(),
      'engineParams': ?engineParams,
    });

final ContentSet _shapes = ContentSet.fromJson(
  _json('shared/content-sets/CS-SHAPES-01.json'),
);

void main() {
  const preset = MatchIdenticalPreset();

  group('preset', () {
    test('the demo activity passes the registry checks', () {
      final registry = EngineRegistry();
      registerPairingFamily(registry);
      expect(registry.engineIds, [
        MatchIdenticalPreset.id,
        MemoryCardsPreset.id,
        MatchRelatedPreset.id,
      ]);
      expect(registry.resolve(_activity(), _shapes), same(preset));
      expect(preset.familyId, 'F2_PAIRING');
    });

    test('the activity texts exist in both locales', () {
      for (final locale in ['ar', 'en']) {
        final texts =
            _json('$locale/activities/$_activityId.json')!
                as Map<String, Object?>;
        expect(texts.keys, containsAll(['title', 'instruction']));
      }
      final ar =
          _json('ar/activities/$_activityId.json')! as Map<String, Object?>;
      expect(ar['instruction'], {
        'boy': 'اختر الشكل المطابق',
        'girl': 'اختاري الشكل المطابق',
      });
    });

    for (final n in [2, 4, 6]) {
      test('$n options: exactly one match, distractors differ in the basis '
          'only, no repeated target', () {
        final config = _activity({'itemsPerTrial': n, 'basis': 'shape'});
        for (var seed = 0; seed < 40; seed++) {
          final trials = preset.planTrials(config, _shapes, Random(seed));
          expect(trials, hasLength(config.questionCount));
          String? lastTarget;
          for (final (t, trial) in trials.indexed) {
            expect(trial.options, hasLength(n));
            expect(trial.itemId, trial.targetItemId);
            final matches = trial.options.where(
              (o) => o.itemId == trial.targetItemId,
            );
            expect(matches.single.optionId, trial.matchOptionId);
            expect(
              {for (final o in trial.options) o.itemId},
              hasLength(n),
              reason: 'no two cards show the same item',
            );
            expect(
              [for (final o in trial.options) o.optionId],
              [for (var i = 0; i < n; i++) 't${t}_o$i'],
            );
            final target = _shapes.item(trial.targetItemId);
            for (final d in trial.distractors) {
              final item = _shapes.item(d.itemId);
              expect(item.tags['shape'], isNot(target.tags['shape']));
              expect(item.tags['color'], target.tags['color']);
            }
            expect(trial.targetItemId, isNot(lastTarget));
            lastTarget = trial.targetItemId;
          }
        }
      });
    }

    test('basis colour: distractors are the same shape in other colours', () {
      final config = _activity({'itemsPerTrial': 4, 'basis': 'color'});
      final trials = preset.planTrials(config, _shapes, Random(3));
      for (final trial in trials) {
        final target = _shapes.item(trial.targetItemId);
        for (final d in trial.distractors) {
          final item = _shapes.item(d.itemId);
          expect(item.tags['shape'], target.tags['shape']);
          expect(item.tags['color'], isNot(target.tags['color']));
        }
      }
    });

    test('with few close items the rest differ in the basis', () {
      // Only 4 colours per shape: 6 options need 5 distractors, so 3
      // close ones and 2 others that still differ in colour.
      final config = _activity({'itemsPerTrial': 6, 'basis': 'color'});
      for (var seed = 0; seed < 20; seed++) {
        for (final trial in preset.planTrials(config, _shapes, Random(seed))) {
          final target = _shapes.item(trial.targetItemId);
          final ds = [
            for (final d in trial.distractors) _shapes.item(d.itemId),
          ];
          expect(ds, hasLength(5));
          expect(
            ds.where((d) => d.tags['shape'] == target.tags['shape']),
            hasLength(3),
          );
          expect(
            ds.every((d) => d.tags['color'] != target.tags['color']),
            isTrue,
          );
        }
      }
    });

    test('the match moves between trials', () {
      final config = _activity();
      for (var seed = 0; seed < 40; seed++) {
        final trials = preset.planTrials(config, _shapes, Random(seed));
        int index(MatchIdenticalTrial t) =>
            t.options.indexWhere((o) => o.optionId == t.matchOptionId);
        for (var i = 1; i < trials.length; i++) {
          expect(index(trials[i]), isNot(index(trials[i - 1])));
        }
      }
    });

    test('the same seed plans the same trials', () {
      String plan(int seed) => [
        for (final t in preset.planTrials(_activity(), _shapes, Random(seed)))
          '${t.targetItemId}:${t.matchOptionId}:'
              '${t.options.map((o) => o.itemId).join(',')}',
      ].join('|');
      expect(plan(7), plan(7));
      expect(plan(7), isNot(plan(8)));
    });

    test('judging: the match is right, a distractor is "chose_distractor"', () {
      final t = preset.planTrials(_activity(), _shapes, Random(1)).first;
      expect(preset.evaluate(t, t.matchOptionId).correct, isTrue);
      expect(preset.evaluate(t, t.matchOptionId).errorType, isNull);
      final wrong = preset.evaluate(t, t.distractors.first.optionId);
      expect(wrong.correct, isFalse);
      expect(wrong.errorType, MatchIdenticalPreset.choseDistractor);
      expect(wrong.errorType, 'chose_distractor');
      expect(preset.answerOf(t), t.matchOptionId);
    });

    test('params are checked with the field path', () {
      for (final bad in [1, 7]) {
        expect(
          () => preset.validate(
            _activity({'itemsPerTrial': bad, 'basis': 'shape'}),
            _shapes,
          ),
          throwsA(
            isA<ActivityDataException>().having(
              (e) => e.path,
              'path',
              'engineParams.itemsPerTrial',
            ),
          ),
        );
      }
      expect(
        () => preset.validate(_activity({'itemsPerTrial': 4}), _shapes),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'engineParams.basis',
          ),
        ),
      );
      expect(
        () => preset.validate(
          _activity({'itemsPerTrial': 4, 'basis': 'size'}),
          _shapes,
        ),
        throwsA(isA<ActivityDataException>()),
      );
    });

    test('content too small for the options is rejected', () {
      final config = ActivityConfig.fromJson({
        ..._activityJson(),
        'engineParams': {'itemsPerTrial': 6, 'basis': 'color'},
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
            'engineParams.itemsPerTrial',
          ),
        ),
      );
    });

    group('card states', () {
      final trial = preset.planTrials(_activity(), _shapes, Random(5)).first;
      final match = trial.options.firstWhere(
        (o) => o.optionId == trial.matchOptionId,
      );
      final ds = trial.distractors;

      PlayAreaProps props({
        RunnerPhase phase = RunnerPhase.play,
        int hint = 0,
        String? wrong,
      }) => PlayAreaProps(
        trial: trial,
        phase: phase,
        hintLevel: hint,
        wrongOptionId: wrong,
        content: _shapes,
        strings: ContentStrings(ContentLocale.en, const {}),
        addressee: Addressee.boy,
        onChoose: (_) {},
        targetSize: 100,
      );

      List<AnswerCardState> states(PlayAreaProps p) => [
        for (final o in [match, ...ds]) MatchIdenticalPreset.cardState(p, o),
      ];

      const n = AnswerCardState.normal;
      const d = AnswerCardState.dimmed;
      const h = AnswerCardState.hidden;

      test('levels 0–3', () {
        expect(states(props()), [n, n, n, n]);
        expect(states(props(hint: 1)), [n, n, n, n]);
        expect(states(props(hint: 2)), [n, d, n, n]);
        expect(states(props(hint: 3)), [n, h, d, n]);
      });

      test('modelling, right and try again', () {
        expect(states(props(phase: RunnerPhase.modelling, hint: 4)), [
          AnswerCardState.modelled,
          h,
          d,
          d,
        ]);
        expect(
          states(props(phase: RunnerPhase.feedbackCorrect)).first,
          AnswerCardState.correct,
        );
        expect(
          states(
            props(phase: RunnerPhase.feedbackTryAgain, wrong: ds[2].optionId),
          ),
          [n, n, n, AnswerCardState.tryAgain],
        );
      });
    });
  });

  group('play area', () {
    final config = _activity();
    final trial = preset.planTrials(config, _shapes, Random(2)).first;
    final strings = ContentStrings.fromJson(
      ContentLocale.en,
      _json('en/content-sets/CS-SHAPES-01.json'),
    );
    final arStrings = ContentStrings.fromJson(
      ContentLocale.ar,
      _json('ar/content-sets/CS-SHAPES-01.json'),
    );

    /// phone_small landscape (800 × 360) minus the play chrome.
    const phoneArea = Size(560, 200);

    /// ipad11 landscape (1194 × 834) minus the play chrome.
    const tabletArea = Size(1000, 560);

    Future<List<String>> pump(
      WidgetTester tester, {
      MatchIdenticalTrial? of,
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
      Size size = phoneArea,
      double targetSize = 120,
      TextDirection direction = TextDirection.ltr,
      ContentStrings? texts,
    }) async {
      final chosen = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: BinaaTheme.light(),
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: of ?? trial,
                      phase: phase,
                      hintLevel: hint,
                      wrongOptionId: wrong,
                      content: _shapes,
                      strings: texts ?? strings,
                      addressee: Addressee.boy,
                      onChoose: chosen.add,
                      targetSize: targetSize,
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

    Finder card(String optionId) => find.byKey(Key('answerCard_$optionId'));
    final target = find.byKey(const Key('matchTarget'));

    AnswerCardState stateOf(WidgetTester tester, String optionId) =>
        tester.widget<AnswerCard>(card(optionId)).state;

    testWidgets('phone_small landscape: target and four cards ≥ 64 dp', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byType(AnswerCard), findsNWidgets(4));
      expect(target, findsOneWidget);
      final targetSize = tester.getSize(find.byType(MatchTargetCard));
      expect(targetSize.width, greaterThanOrEqualTo(64));
      for (final o in trial.options) {
        final s = tester.getSize(card(o.optionId));
        expect(s.width, greaterThanOrEqualTo(64));
        expect(s.height, greaterThanOrEqualTo(64));
      }
      // Target and options on one line.
      expect(
        tester.getCenter(target).dy,
        moreOrLessEquals(tester.getCenter(card(trial.options[0].optionId)).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('phone_small with six options keeps cards ≥ 64 dp', (
      tester,
    ) async {
      final six = preset
          .planTrials(
            _activity({'itemsPerTrial': 6, 'basis': 'shape'}),
            _shapes,
            Random(4),
          )
          .first;
      await pump(tester, of: six);
      expect(find.byType(AnswerCard), findsNWidgets(6));
      for (final o in six.options) {
        expect(
          tester.getSize(card(o.optionId)).width,
          greaterThanOrEqualTo(MatchIdenticalPlayArea.minCard),
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet area: cards keep their preferred size', (tester) async {
      await pump(tester, size: tabletArea, targetSize: 180);
      expect(
        tester.getSize(card(trial.options.first.optionId)).width,
        moreOrLessEquals(180, epsilon: 1),
      );
      expect(tester.takeException(), isNull);
    });

    test('layout: column for narrow tall areas, never below 64 dp', () {
      expect(
        MatchIdenticalPlayArea.layoutFor(phoneArea, 4, 120).layout,
        MatchLayout.row,
      );
      expect(
        MatchIdenticalPlayArea.layoutFor(const Size(500, 600), 4, 140).layout,
        MatchLayout.column,
      );
      expect(
        MatchIdenticalPlayArea.layoutFor(const Size(200, 60), 6, 140).size,
        MatchIdenticalPlayArea.minCard,
      );
    });

    test('six options on a small phone stand in two rows (BK-149)', () {
      const area = Size(555, 190);
      final fit = MatchIdenticalPlayArea.layoutFor(area, 6, 140);
      expect(fit.layout, MatchLayout.grid);
      expect(fit.size, greaterThan(85));
    });

    testWidgets('portrait tablet area puts the target on top', (tester) async {
      await pump(tester, size: const Size(700, 800), targetSize: 180);
      expect(
        tester.getCenter(target).dy,
        lessThan(tester.getCenter(card(trial.options.first.optionId)).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping an option chooses it', (tester) async {
      final chosen = await pump(tester);
      await tester.tap(card(trial.matchOptionId));
      expect(chosen, [trial.matchOptionId]);
      await tester.tap(card(trial.distractors.first.optionId));
      expect(chosen, [trial.matchOptionId, trial.distractors.first.optionId]);
    });

    testWidgets('tap the target, then an option (tap–tap)', (tester) async {
      final chosen = await pump(tester);
      await tester.tap(target);
      await tester.pump();
      expect(chosen, isEmpty, reason: 'the target only highlights');
      expect(find.byKey(const Key('matchTargetSelected')), findsOneWidget);
      await tester.tap(card(trial.matchOptionId));
      await tester.pump();
      expect(chosen, [trial.matchOptionId]);
      expect(find.byKey(const Key('matchTargetSelected')), findsNothing);
    });

    testWidgets('dragging the target onto an option chooses it', (
      tester,
    ) async {
      final chosen = await pump(tester);
      final wrong = trial.distractors.last.optionId;
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(card(wrong)));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(chosen, [wrong]);

      final g2 = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await g2.moveBy(const Offset(20, 0));
      await tester.pump();
      await g2.moveTo(tester.getCenter(card(trial.matchOptionId)));
      await tester.pump();
      await g2.up();
      await tester.pumpAndSettle();
      expect(chosen, [wrong, trial.matchOptionId]);
    });

    testWidgets('a drop outside the options chooses nothing', (tester) async {
      final chosen = await pump(tester);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await gesture.moveBy(const Offset(0, 90));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
    });

    testWidgets('closed during feedback: no tap, no drag', (tester) async {
      final chosen = await pump(
        tester,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: trial.distractors[1].optionId,
      );
      expect(
        stateOf(tester, trial.distractors[1].optionId),
        AnswerCardState.tryAgain,
      );
      await tester.tap(card(trial.matchOptionId), warnIfMissed: false);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await gesture.moveTo(tester.getCenter(card(trial.matchOptionId)));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
    });

    testWidgets('a hidden option takes no drop', (tester) async {
      final chosen = await pump(tester, hint: 3);
      final hidden = trial.distractors.first.optionId;
      expect(stateOf(tester, hidden), AnswerCardState.hidden);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(card(hidden)));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
    });

    testWidgets('states: right, hints, model', (tester) async {
      await pump(tester, phase: RunnerPhase.feedbackCorrect);
      expect(stateOf(tester, trial.matchOptionId), AnswerCardState.correct);
      expect(find.byKey(const Key('answerCorrectBadge')), findsOneWidget);

      final ds = trial.distractors;
      await pump(tester, hint: 2);
      expect(stateOf(tester, ds[0].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, ds[1].optionId), AnswerCardState.normal);

      await pump(tester, hint: 3);
      expect(stateOf(tester, ds[0].optionId), AnswerCardState.hidden);
      expect(stateOf(tester, ds[1].optionId), AnswerCardState.dimmed);

      final chosen = await pump(tester, phase: RunnerPhase.modelling, hint: 4);
      expect(stateOf(tester, trial.matchOptionId), AnswerCardState.modelled);
      expect([
        for (final d in ds.skip(1)) stateOf(tester, d.optionId),
      ], everyElement(AnswerCardState.dimmed));
      await tester.tap(card(trial.matchOptionId));
      expect(chosen, [trial.matchOptionId], reason: 'open while modelling');
    });

    testWidgets('RTL puts the target at the right, LTR at the left', (
      tester,
    ) async {
      final first = card(trial.options.first.optionId);
      final last = card(trial.options.last.optionId);

      await pump(tester);
      expect(tester.getCenter(target).dx, lessThan(tester.getCenter(first).dx));
      expect(tester.getCenter(first).dx, lessThan(tester.getCenter(last).dx));

      await pump(tester, direction: TextDirection.rtl, texts: arStrings);
      expect(
        tester.getCenter(target).dx,
        greaterThan(tester.getCenter(first).dx),
      );
      expect(
        tester.getCenter(first).dx,
        greaterThan(tester.getCenter(last).dx),
      );
    });

    testWidgets('screen readers hear the item names from the strings', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final texts in [strings, arStrings]) {
        await pump(tester, texts: texts);
        final targetName = texts.text(
          _shapes.item(trial.targetItemId).labelKey,
        );
        // The target and its match share the name.
        expect(find.bySemanticsLabel(targetName), findsNWidgets(2));
        for (final d in trial.distractors) {
          expect(
            find.bySemanticsLabel(texts.text(_shapes.item(d.itemId).labelKey)),
            findsOneWidget,
          );
        }
      }
      handle.dispose();
    });
  });
}
