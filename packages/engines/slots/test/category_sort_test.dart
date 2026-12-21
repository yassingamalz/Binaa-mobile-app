import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_slots/benaa_engine_slots.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): the tests use the real demo
/// activity.
Object? _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

const _id = 'ACT-SORT_COLOR-0001';

Map<String, Object?> _raw() =>
    _json('shared/activities/$_id.json')! as Map<String, Object?>;

ActivityConfig _activity() => ActivityConfig.fromJson(_raw());

ActivityConfig _withParams(Map<String, Object?> params, {int? questionCount}) =>
    ActivityConfig.fromJson({
      ..._raw(),
      'engineParams': params,
      'questionCount': ?questionCount,
    });

final ContentSet _shapes = ContentSet.fromJson(
  _json('shared/content-sets/CS-SHAPES-01.json'),
);

/// Item names and activity texts merged, as the app's player does.
ContentStrings _strings(ContentLocale locale) => ContentStrings.fromJson(
  locale,
  {
    ...(_json('${locale.wire}/content-sets/CS-SHAPES-01.json')!
        as Map<String, Object?>),
    ...(_json('${locale.wire}/activities/$_id.json')! as Map<String, Object?>),
  },
);

Matcher _dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

void main() {
  const preset = CategorySortPreset();

  test('the demo activity passes the registry checks', () {
    final registry = EngineRegistry();
    registerSlotsFamily(registry);
    expect(registry.engineIds.first, CategorySortPreset.id);
    expect(registry.resolve(_activity(), _shapes), same(preset));
    expect(preset.familyId, 'F3_SLOTS');
  });

  test('the texts exist in both locales', () {
    for (final locale in [ContentLocale.ar, ContentLocale.en]) {
      final s = _strings(locale);
      for (final key in ['title', 'instruction', 'bin_blue', 'bin_orange']) {
        expect(s.has(key), isTrue, reason: '$locale $key');
      }
    }
    final ar = _strings(ContentLocale.ar);
    expect(ar.text('instruction'), 'ضع كل شكل في سلة لونه');
    expect(
      ar.text('instruction', addressee: Addressee.girl),
      'ضعي كل شكل في سلة لونه',
    );
  });

  group('validate', () {
    test('a sort tag no item has', () {
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'size',
            'bins': ['big', 'small'],
          }),
          _shapes,
        ),
        _dataError('engineParams.sortBy'),
      );
    });

    test('a bin value not in the content set', () {
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'color',
            'bins': ['blue', 'red'],
          }),
          _shapes,
        ),
        _dataError('engineParams.bins[1]'),
      );
    });

    test('fewer than 2 or more than 4 bins, duplicates', () {
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'color',
            'bins': ['blue'],
          }),
          _shapes,
        ),
        _dataError('engineParams.bins'),
      );
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'shape',
            'bins': ['circle', 'square', 'star', 'heart', 'diamond'],
          }),
          _shapes,
        ),
        _dataError('engineParams.bins'),
      );
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'color',
            'bins': ['blue', 'blue'],
          }),
          _shapes,
        ),
        _dataError('engineParams.bins[1]'),
      );
    });

    test('labels and samples must name a bin; a sample must fit it', () {
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'color',
            'bins': ['blue', 'orange'],
            'binLabels': {'green': 'bin_green'},
          }),
          _shapes,
        ),
        _dataError('engineParams.binLabels.green'),
      );
      expect(
        () => preset.validate(
          _withParams({
            'sortBy': 'color',
            'bins': ['blue', 'orange'],
            'binSamples': {'blue': 'shape_star_orange'},
          }),
          _shapes,
        ),
        _dataError('engineParams.binSamples.blue'),
      );
    });
  });

  group('planTrials', () {
    test('balanced bins, right bin matches, no item twice in a row', () {
      final config = _activity();
      for (var seed = 0; seed < 50; seed++) {
        final trials = preset.planTrials(config, _shapes, Random(seed));
        expect(trials, hasLength(6));
        final perBin = <String, int>{};
        String? last;
        for (var t = 0; t < trials.length; t++) {
          final trial = trials[t];
          expect(trial.bins.map((b) => b.optionId), ['t${t}_b0', 't${t}_b1']);
          expect(trial.bins.map((b) => b.value), ['blue', 'orange']);
          final item = _shapes.item(trial.sortItemId);
          expect(item.tags['color'], trial.rightBin.value);
          for (final b in trial.bins) {
            expect(_shapes.item(b.sampleItemId).tags['color'], b.value);
            expect(b.labelKey, 'bin_${b.value}');
          }
          expect(trial.sortItemId, isNot(last));
          last = trial.sortItemId;
          perBin.update(trial.rightBin.value, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(perBin, {'blue': 3, 'orange': 3});
        // Enough items: every trial has a new item, never the sample.
        expect(trials.map((t) => t.sortItemId).toSet(), hasLength(6));
        for (final t in trials) {
          expect(t.sortItemId, isNot(t.rightBin.sampleItemId));
        }
      }
    });

    test('an uneven count spreads the remainder over different bins', () {
      final config = _withParams({
        'sortBy': 'shape',
        'bins': ['circle', 'square', 'star'],
      }, questionCount: 8);
      for (var seed = 0; seed < 30; seed++) {
        final trials = preset.planTrials(config, _shapes, Random(seed));
        final counts = <String, int>{};
        for (final t in trials) {
          counts.update(t.rightBin.value, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(counts.values.toList()..sort(), [2, 3, 3]);
      }
    });

    test('a small pool still never repeats the item in a row', () {
      final config = _withParams({
        'sortBy': 'color',
        'bins': ['blue', 'orange'],
      }, questionCount: 30);
      final trials = preset.planTrials(config, _shapes, Random(4));
      for (var i = 1; i < trials.length; i++) {
        expect(trials[i].sortItemId, isNot(trials[i - 1].sortItemId));
      }
    });

    test('the same seed gives the same trials', () {
      String plan(int seed) => preset
          .planTrials(_activity(), _shapes, Random(seed))
          .map((t) => '${t.sortItemId}>${t.rightOptionId}')
          .join(',');
      expect(plan(7), plan(7));
      expect({for (var s = 0; s < 10; s++) plan(s)}.length, greaterThan(1));
    });

    test('binSamples sets the sample of a bin', () {
      final trials = preset.planTrials(
        _withParams({
          'sortBy': 'color',
          'bins': ['blue', 'orange'],
          'binSamples': {'orange': 'shape_star_orange'},
        }),
        _shapes,
        Random(1),
      );
      expect(trials.first.bins[1].sampleItemId, 'shape_star_orange');
      expect(trials.first.bins[1].labelKey, isNull);
    });
  });

  test('judging: the right bin is correct, another is "wrong_bin"', () {
    final t = preset.planTrials(_activity(), _shapes, Random(1)).first;
    expect(preset.evaluate(t, t.rightOptionId).correct, isTrue);
    final wrong = preset.evaluate(t, t.wrongBins.single.optionId);
    expect(wrong.correct, isFalse);
    expect(wrong.errorType, CategorySortPreset.wrongBin);
    expect(preset.answerOf(t), t.rightOptionId);
  });

  group('bin states', () {
    final two = preset.planTrials(_activity(), _shapes, Random(3)).first;
    final four = preset
        .planTrials(
          _withParams({
            'sortBy': 'shape',
            'bins': ['circle', 'square', 'star', 'heart'],
          }),
          _shapes,
          Random(3),
        )
        .first;

    PlayAreaProps props(
      CategorySortTrial trial, {
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
    }) => PlayAreaProps(
      trial: trial,
      phase: phase,
      hintLevel: hint,
      wrongOptionId: wrong,
      content: _shapes,
      strings: _strings(ContentLocale.en),
      addressee: Addressee.boy,
      onChoose: (_) {},
      targetSize: 140,
    );

    List<AnswerCardState> states(PlayAreaProps p, CategorySortTrial t) => [
      for (final b in t.bins) CategorySortPreset.binState(p, b),
    ];

    test('two bins: try again, pulse at 2, fade at 3, model at 4', () {
      final right = two.rightBin;
      final wrong = two.wrongBins.single;
      expect(states(props(two), two), everyElement(AnswerCardState.normal));
      final p = props(
        two,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: wrong.optionId,
      );
      expect(CategorySortPreset.binState(p, wrong), AnswerCardState.tryAgain);
      expect(CategorySortPreset.binState(p, right), AnswerCardState.normal);

      final h1 = props(two, hint: 1);
      expect(CategorySortPreset.samplePulses(h1, right), isFalse);
      final h2 = props(two, hint: 2);
      expect(states(h2, two), everyElement(AnswerCardState.normal));
      expect(CategorySortPreset.samplePulses(h2, right), isTrue);
      expect(CategorySortPreset.samplePulses(h2, wrong), isFalse);
      final h3 = props(two, hint: 3);
      expect(CategorySortPreset.binState(h3, wrong), AnswerCardState.dimmed);
      expect(CategorySortPreset.binState(h3, right), AnswerCardState.normal);

      final m = props(two, phase: RunnerPhase.modelling, hint: 4);
      expect(CategorySortPreset.binState(m, right), AnswerCardState.modelled);
      expect(CategorySortPreset.binState(m, wrong), AnswerCardState.dimmed);

      final ok = props(two, phase: RunnerPhase.feedbackCorrect, hint: 2);
      expect(CategorySortPreset.binState(ok, right), AnswerCardState.correct);
      expect(CategorySortPreset.samplePulses(ok, right), isFalse);
    });

    test('four bins: fade one wrong bin at 2, remove it at 3', () {
      final wrong = four.wrongBins;
      final h2 = props(four, hint: 2);
      expect(CategorySortPreset.binState(h2, wrong[0]), AnswerCardState.dimmed);
      expect(CategorySortPreset.binState(h2, wrong[1]), AnswerCardState.normal);
      expect(CategorySortPreset.samplePulses(h2, four.rightBin), isFalse);
      final h3 = props(four, hint: 3);
      expect(CategorySortPreset.binState(h3, wrong[0]), AnswerCardState.hidden);
      expect(CategorySortPreset.binState(h3, wrong[1]), AnswerCardState.dimmed);
      expect(CategorySortPreset.binState(h3, wrong[2]), AnswerCardState.normal);
      expect(CategorySortPreset.samplePulses(h3, four.rightBin), isTrue);
      final m = props(four, phase: RunnerPhase.modelling, hint: 4);
      expect(
        CategorySortPreset.binState(m, four.rightBin),
        AnswerCardState.modelled,
      );
      expect([
        for (final w in wrong) CategorySortPreset.binState(m, w),
      ], everyElement(AnswerCardState.dimmed));
    });
  });

  group('play area', () {
    final config = _activity();
    final trial = preset.planTrials(config, _shapes, Random(2)).first;

    Future<List<String>> pump(
      WidgetTester tester, {
      CategorySortTrial? of,
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
      Size size = const Size(560, 200),
      double target = 160,
      ContentLocale locale = ContentLocale.en,
    }) async {
      final chosen = <String>[];
      final t = of ?? trial;
      await tester.pumpWidget(
        MaterialApp(
          theme: BenaaTheme.light(),
          home: Directionality(
            textDirection: locale == ContentLocale.ar
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: t,
                      phase: phase,
                      hintLevel: hint,
                      wrongOptionId: wrong,
                      content: _shapes,
                      strings: _strings(locale),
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

    Finder bin(String optionId) => find.byKey(Key('answerCard_$optionId'));
    final item = find.byKey(const Key('sortItem'));

    testWidgets('phone_small play area: targets fit and stay ≥ 64 dp', (
      tester,
    ) async {
      await pump(tester);
      final itemSize = tester.getSize(item);
      expect(itemSize.width, greaterThanOrEqualTo(64));
      expect(itemSize.width, lessThanOrEqualTo(161));
      for (final b in trial.bins) {
        final s = tester.getSize(bin(b.optionId));
        expect(s.width, greaterThanOrEqualTo(64));
        expect(s.height, greaterThanOrEqualTo(64));
      }
      expect(tester.takeException(), isNull);

      // Four bins on phone_small still fit at ≥ 64 dp.
      final four = preset
          .planTrials(
            _withParams({
              'sortBy': 'shape',
              'bins': ['circle', 'square', 'star', 'heart'],
            }),
            _shapes,
            Random(1),
          )
          .first;
      await pump(tester, of: four);
      expect(tester.getSize(item).width, greaterThanOrEqualTo(64));
      for (final b in four.bins) {
        expect(tester.getSize(bin(b.optionId)).width, greaterThanOrEqualTo(64));
      }
      expect(tester.takeException(), isNull);

      // Far too small: never below 64 dp.
      expect(
        CategorySortPlayArea.cardSizeFor(const Size(200, 60), 4, 160),
        CategorySortPlayArea.minCard,
      );
    });

    testWidgets('tablet play area: targets keep the preferred size', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1376, 1032);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, size: const Size(1000, 400), target: 240);
      expect(tester.getSize(item).width, moreOrLessEquals(240, epsilon: 1));
      expect(
        tester.getSize(bin(trial.rightOptionId)).width,
        moreOrLessEquals(240, epsilon: 1),
      );
    });

    testWidgets('tapping a bin chooses it (tap-to-place)', (tester) async {
      final chosen = await pump(tester);
      await tester.tap(bin(trial.wrongBins.single.optionId));
      await tester.tap(bin(trial.rightOptionId));
      expect(chosen, [trial.wrongBins.single.optionId, trial.rightOptionId]);
    });

    testWidgets('tap the item, then a bin', (tester) async {
      final chosen = await pump(tester);
      await tester.tap(item);
      await tester.pump();
      expect(
        tester.widget<SortItemCard>(find.byType(SortItemCard).first).selected,
        isTrue,
      );
      await tester.tap(bin(trial.rightOptionId));
      await tester.pump();
      expect(chosen, [trial.rightOptionId]);
      expect(
        tester.widget<SortItemCard>(find.byType(SortItemCard).first).selected,
        isFalse,
      );
    });

    testWidgets('dragging the item onto a bin chooses it', (tester) async {
      final chosen = await pump(tester);
      final from = tester.getCenter(item);
      final to = tester.getCenter(bin(trial.rightOptionId));
      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      await gesture.moveTo(to);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(chosen, [trial.rightOptionId]);

      // A drop outside every bin chooses nothing.
      final none = await pump(tester);
      final g2 = await tester.startGesture(tester.getCenter(item));
      await g2.moveBy(const Offset(0, 40));
      await tester.pump();
      await g2.moveBy(const Offset(0, 60));
      await g2.up();
      await tester.pumpAndSettle();
      expect(none, isEmpty);
    });

    testWidgets('closed during feedback: no tap, no drag', (tester) async {
      final chosen = await pump(
        tester,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: trial.wrongBins.single.optionId,
      );
      expect(
        tester.widget<AnswerCard>(bin(trial.wrongBins.single.optionId)).state,
        AnswerCardState.tryAgain,
      );
      await tester.tap(bin(trial.rightOptionId), warnIfMissed: false);
      await tester.drag(item, const Offset(200, 0), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
    });

    testWidgets('right: the item lands in the bin with a tick', (tester) async {
      await pump(tester, phase: RunnerPhase.feedbackCorrect);
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnswerCard>(bin(trial.rightOptionId)).state,
        AnswerCardState.correct,
      );
      expect(find.byKey(const Key('answerCorrectBadge')), findsOneWidget);
      expect(
        find.descendant(
          of: bin(trial.rightOptionId),
          matching: find.byKey(const Key('sortItemLanded')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('hint 2 with two bins pulses the right sample', (tester) async {
      await pump(tester, hint: 2);
      expect(
        find.byKey(Key('binSamplePulse_${trial.rightOptionId}')),
        findsOneWidget,
      );
      expect(find.byType(PulsingSample), findsOneWidget);
      await pump(tester, phase: RunnerPhase.modelling, hint: 4);
      expect(
        tester.widget<AnswerCard>(bin(trial.rightOptionId)).state,
        AnswerCardState.modelled,
      );
    });

    testWidgets('bin order follows the reading direction', (tester) async {
      await pump(tester);
      final enFirst = tester.getCenter(bin(trial.bins[0].optionId)).dx;
      final enSecond = tester.getCenter(bin(trial.bins[1].optionId)).dx;
      final enItem = tester.getCenter(item).dx;
      expect(enItem, lessThan(enFirst));
      expect(enFirst, lessThan(enSecond));

      await pump(tester, locale: ContentLocale.ar);
      final arFirst = tester.getCenter(bin(trial.bins[0].optionId)).dx;
      final arSecond = tester.getCenter(bin(trial.bins[1].optionId)).dx;
      final arItem = tester.getCenter(item).dx;
      expect(arItem, greaterThan(arFirst));
      expect(arFirst, greaterThan(arSecond));
    });

    testWidgets('screen readers hear the bin names and the item', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(find.bySemanticsLabel('Blue'), findsOneWidget);
      expect(find.bySemanticsLabel('Orange'), findsOneWidget);
      final itemName = _strings(ContentLocale.en)
          .text(_shapes.item(trial.sortItemId).labelKey);
      expect(find.bySemanticsLabel(itemName), findsOneWidget);
      await pump(tester, locale: ContentLocale.ar);
      expect(find.bySemanticsLabel('أزرق'), findsOneWidget);
      expect(find.text('برتقالي'), findsOneWidget);
      handle.dispose();
    });
  });
}
