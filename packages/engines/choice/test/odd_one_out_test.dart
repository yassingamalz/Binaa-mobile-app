// BK-055: parameters, schema, item picker and play rules of
// ENG.ODD_ONE_OUT.
import 'dart:io';

// Test-only: result payload types (see support/odd_one_out_fixture.dart).
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/odd_one_out_fixture.dart';

const _schemaPath =
    'packages/content/schemas/v1/engine-params/ENG.ODD_ONE_OUT.schema.json';

void main() {
  group('schema and registry [Assumption – pending D66]', () {
    final schema = readJson(_schemaPath);

    test('paramsSchema equals the packages/content schema file', () {
      expect(fixturePreset().paramsSchema, equals(schema));
    });

    test('OddOneOutParams follows the schema', () {
      final props = schema['properties']! as Map<String, Object?>;
      expect(
        OddOneOutParams.keys.toSet(),
        (schema['required']! as List).toSet(),
      );
      expect(OddOneOutParams.keys.toSet(), props.keys.toSet());
      expect(schema['additionalProperties'], isFalse);
      final basis = (props['basis']! as Map<String, Object?>)['enum']! as List;
      expect(OddOneOutBasis.values.map((b) => b.wire), basis);
      final items = props['itemsPerTrial']! as Map<String, Object?>;
      expect(items['minimum'], OddOneOutParams.minItemsPerTrial);
      expect(fixturePreset().dimensions.single.min, items['minimum']);
      expect(
        fixturePreset().dimensions.single.max,
        isNull,
        reason: 'no clinical maximum in code (NFR-CONT-06)',
      );
    });

    test('fixture params are valid', () {
      final a = oddActivity();
      expect(OddOneOutParams.fromJson(a.engineParams).toJson(), a.engineParams);
    });

    test('fromJson rejects missing, extra and invalid keys (no defaults)', () {
      final ok = {'itemsPerTrial': 3, 'basis': 'shape', 'askWhy': false};
      expect(OddOneOutParams.fromJson(ok).basis, OddOneOutBasis.shape);
      for (final bad in <Map<String, Object?>>[
        {'basis': 'shape', 'askWhy': false},
        {'itemsPerTrial': 3, 'askWhy': false},
        {'itemsPerTrial': 3, 'basis': 'shape'},
        {...ok, 'distractors': 2},
        {...ok, 'itemsPerTrial': 2},
        {...ok, 'itemsPerTrial': '4'},
        {...ok, 'basis': 'smell'},
        {...ok, 'askWhy': 'yes'},
      ]) {
        expect(
          () => OddOneOutParams.fromJson(bad),
          throwsA(isA<ChoiceContentException>()),
          reason: '$bad',
        );
      }
    });

    test('preset matches packages/content/registry/engines.json', () {
      final registry = readJson('packages/content/registry/engines.json');
      final entry = (registry['presets']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((p) => p['engineId'] == 'ENG.ODD_ONE_OUT');
      final preset = fixturePreset();
      expect(preset.engineId.value, entry['engineId']);
      expect(fixtureFamily().familyId, entry['family']);
      expect(preset.maxSchemaVersion, entry['maxSchemaVersion']);
      expect(
        preset.eligibleSkills.map((s) => s.value).toSet(),
        (entry['primarySkills']! as List).toSet(),
      );
      expect(
        File('$repoRoot/packages/content/schemas/v1/${entry['paramsSchema']}')
            .existsSync(),
        isTrue,
      );
    });
  });

  group('content set and item picker', () {
    test('parses CS-STARTER-01 with locale labels', () {
      final ar = starterSet('ar');
      expect(ar.contentSetId, 'CS-STARTER-01');
      expect(ar.items, hasLength(6));
      expect(ar.items.every((i) => i.label != null), isTrue);
      expect(ar.categories.map((c) => c.itemId), [
        'category:fruit',
        'category:animals',
      ]);
      expect(ar.select({'category': 'fruit'}), hasLength(3));
    });

    for (final n in [3, 4]) {
      test('every trial has one odd item ($n items)', () {
        final params = OddOneOutParams(
          itemsPerTrial: n,
          basis: OddOneOutBasis.category,
          askWhy: false,
        );
        final trials = OddOneOutTrialPicker.pick(
          contentSet: starterSet(),
          params: params,
          questionCount: 6,
          seed: 1,
        );
        expect(trials, hasLength(6));
        for (final t in trials) {
          expect(t.items, hasLength(n));
          expect(t.items.map((i) => i.itemId).toSet(), hasLength(n));
          final others = [
            for (final i in t.items)
              if (i != t.odd) i.tags['category'],
          ];
          expect(others.toSet(), {t.sharedValue});
          expect(t.oddValue, isNot(t.sharedValue));
        }
        // No repeated odd item until all six were used.
        expect(trials.map((t) => t.itemId).toSet(), hasLength(6));
        // Stable for a seed.
        final again = OddOneOutTrialPicker.pick(
          contentSet: starterSet(),
          params: params,
          questionCount: 6,
          seed: 1,
        );
        expect(again.map((t) => t.itemId), trials.map((t) => t.itemId));
      });
    }

    test('odd position varies (random screen order)', () {
      final trials = OddOneOutTrialPicker.pick(
        contentSet: starterSet(),
        params: OddOneOutParams(
          itemsPerTrial: 4,
          basis: OddOneOutBasis.category,
          askWhy: false,
        ),
        questionCount: 12,
        seed: 3,
      );
      expect(trials.map((t) => t.oddIndex).toSet().length, greaterThan(1));
    });

    test('askWhy uses the category pictures; the right one is shared', () {
      final trials = OddOneOutTrialPicker.pick(
        contentSet: starterSet(),
        params: OddOneOutParams(
          itemsPerTrial: 3,
          basis: OddOneOutBasis.category,
          askWhy: true,
        ),
        questionCount: 3,
      );
      for (final t in trials) {
        expect(t.reasons, hasLength(2));
        expect(
          t.reasons[t.reasonIndex!].itemId,
          ChoiceContentSet.categoryItemId(t.sharedValue),
        );
      }
    });

    test('content that cannot make a trial throws', () {
      expect(
        () => OddOneOutTrialPicker.pick(
          contentSet: starterSet(),
          params: OddOneOutParams(
            itemsPerTrial: 3,
            basis: OddOneOutBasis.colour,
            askWhy: false,
          ),
          questionCount: 1,
        ),
        throwsA(isA<ChoiceContentException>()),
        reason: 'animals have no colour tag',
      );
      expect(
        () => OddOneOutTrialPicker.pick(
          contentSet: starterSet(),
          params: OddOneOutParams(
            itemsPerTrial: 5,
            basis: OddOneOutBasis.category,
            askWhy: false,
          ),
          questionCount: 1,
        ),
        throwsA(isA<ChoiceContentException>()),
        reason: 'no category has four items',
      );
      expect(
        () => OddOneOutTrialPicker.pick(
          contentSet: starterSet(),
          params: OddOneOutParams(
            itemsPerTrial: 3,
            basis: OddOneOutBasis.colour,
            askWhy: true,
          ),
          itemTags: const {'category': 'fruit'},
          questionCount: 1,
        ),
        throwsA(isA<ChoiceContentException>()),
        reason: 'no reason pictures for colours',
      );
    });

    test('a hand-made trial is checked', () {
      final set = starterSet();
      final apple = set.items.first;
      final banana = set.items[1];
      final cat = set.items[3];
      expect(
        () => OddOneOutTrial(
          basis: OddOneOutBasis.category,
          items: [apple, banana, cat],
          oddIndex: 0,
        ),
        throwsA(isA<ChoiceContentException>()),
      );
      expect(
        OddOneOutTrial(
          basis: OddOneOutBasis.category,
          items: [apple, banana, cat],
          oddIndex: 2,
        ).itemId,
        'cat',
      );
    });
  });

  group('play', () {
    Future<EngineHarness> start(
      WidgetTester tester,
      ResolvedActivity activity,
    ) async {
      setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
      final h = await pumpEngine(
        tester,
        preset: fixturePreset(),
        activity: activity,
        locale: const Locale('en'),
      );
      await reachPhase(tester, h, oddFixture(activity), ActivityPhase.play);
      return h;
    }

    List<OddOneOutTrial> trialsOf(ResolvedActivity a) =>
        starterTrials(a, OddOneOutParams.fromJson(a.engineParams));

    ChildTargetState stateOf(WidgetTester tester, int i) =>
        tester.widget<ChildTarget>(find.byKey(oddOneOutItemKey(i))).state;

    testWidgets('a wrong pick reports chose_member with the item', (
      tester,
    ) async {
      final a = oddActivity();
      final h = await start(tester, a);
      final trial = trialsOf(a).first;
      await oddFixture(a).answerIncorrectly(tester, 0);
      await settleEngine(tester);
      expect(h.runner.phase, ActivityPhase.feedbackTryAgain);
      await h.runner.proceed();
      await oddFixture(a).answerCorrectly(tester, 0);
      await settleEngine(tester);
      final result = TrialResultPayload.fromJson(
        h.sink.ofType(ResultEventType.trialResult).single.payload,
      );
      expect(result.itemId, trial.itemId);
      expect(result.attempts, 2);
      expect(result.chosenOptionId, trial.itemId);
    });

    testWidgets('hint levels: focus, fewer items (keeps two), model', (
      tester,
    ) async {
      final a = oddActivity();
      final h = await start(tester, a);
      final odd = trialsOf(a).first.oddIndex;
      await h.runner.requestHint();
      await settleEngine(tester);
      expect(stateOf(tester, odd), ChildTargetState.focused);
      await h.runner.proceed();
      await h.runner.requestHint();
      await settleEngine(tester);
      final removed = [
        for (var i = 0; i < 4; i++)
          if (stateOf(tester, i) == ChildTargetState.removed) i,
      ];
      expect(removed, hasLength(1), reason: '4 items: odd + 2 stay');
      expect(removed, isNot(contains(odd)));
      await h.runner.proceed();
      await h.runner.requestHint();
      await settleEngine(tester);
      expect(stateOf(tester, odd), ChildTargetState.modelled);
    });

    testWidgets('three items: fewer choices dims one, removes none', (
      tester,
    ) async {
      final a = oddActivity(
        itemsPerTrial: 3,
        hints: const HintConfig(levels: [3]),
      );
      final h = await start(tester, a);
      await h.runner.requestHint();
      await settleEngine(tester);
      for (var i = 0; i < 3; i++) {
        expect(stateOf(tester, i), isNot(ChildTargetState.removed));
      }
      expect(
        find.ancestor(
          of: find.byType(ChildTarget),
          matching: find.byType(Opacity),
        ),
        findsWidgets,
      );
    });

    testWidgets('after the set attempts the answer is shown, then modelled', (
      tester,
    ) async {
      final a = oddActivity(maxAttemptsBeforeModel: 2);
      final h = await start(tester, a);
      final f = oddFixture(a);
      final odd = trialsOf(a).first.oddIndex;
      for (var k = 0; k < 2; k++) {
        await f.answerIncorrectly(tester, 0);
        await settleEngine(tester);
        await h.runner.proceed();
        await settleEngine(tester);
      }
      expect(h.runner.modelPending, isTrue);
      expect(stateOf(tester, odd), ChildTargetState.modelled);
      // A tap on another item does nothing now.
      await tester.tap(find.byKey(oddOneOutItemKey((odd + 1) % 4)));
      await settleEngine(tester);
      expect(h.sink.ofType(ResultEventType.trialResult), isEmpty);
      await tester.tap(find.byKey(oddOneOutItemKey(odd)));
      await settleEngine(tester);
      final result = TrialResultPayload.fromJson(
        h.sink.ofType(ResultEventType.trialResult).single.payload,
      );
      expect(result.outcome, TrialOutcome.modelled);
      expect(result.errorType, OddOneOutPreset.errorChoseMember);
      expect(h.runner.trialIndex, 1);
    });

    testWidgets('askWhy: a wrong reason is wrong_reason, the step stays', (
      tester,
    ) async {
      final a = oddActivity(askWhy: true);
      final h = await start(tester, a);
      final trial = trialsOf(a).first;
      await tester.tap(find.byKey(oddOneOutItemKey(trial.oddIndex)));
      await settleEngine(tester);
      expect(h.runner.phase, ActivityPhase.play, reason: 'no result yet');
      final wrong = 1 - trial.reasonIndex!;
      await tester.tap(find.byKey(oddOneOutReasonKey(wrong)));
      await settleEngine(tester);
      expect(h.runner.phase, ActivityPhase.feedbackTryAgain);
      await h.runner.proceed();
      await settleEngine(tester);
      expect(find.byKey(oddOneOutReasonKey(0)), findsOneWidget);
      await tester.tap(find.byKey(oddOneOutReasonKey(trial.reasonIndex!)));
      await settleEngine(tester);
      expect(h.runner.phase, ActivityPhase.feedbackPositive);
      final result = TrialResultPayload.fromJson(
        h.sink.ofType(ResultEventType.trialResult).single.payload,
      );
      expect(result.attempts, 2);
      expect(result.outcome, TrialOutcome.correct);
      await h.runner.proceed();
      await settleEngine(tester);
      expect(find.byKey(oddOneOutReasonKey(0)), findsNothing);
      expect(find.byKey(oddOneOutItemKey(0)), findsOneWidget);
    });

    testWidgets('trials that do not match engineParams are refused', (
      tester,
    ) async {
      final a = oddActivity(itemsPerTrial: 3);
      final preset = OddOneOutPreset(
        trials: (activity, params) => starterTrials(
          activity,
          OddOneOutParams(
            itemsPerTrial: 4,
            basis: params.basis,
            askWhy: params.askWhy,
          ),
        ),
        picture: shapePicture,
      );
      setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
      final h = await pumpEngine(tester, preset: preset, activity: a);
      await h.runner.start();
      await h.runner.proceed();
      await h.runner.proceed();
      await tester.pump();
      expect(tester.takeException(), isA<ChoiceContentException>());
    });
  });

  testWidgets('imageChoicePictures shows a placeholder without an image', (
    tester,
  ) async {
    final builder = imageChoicePictures((_) => null);
    await tester.pumpWidget(
      MaterialApp(
        theme: BenaaTheme.light(),
        home: Builder(
          builder: (context) => builder(context, starterSet().items.first, 100),
        ),
      ),
    );
    expect(find.byType(ChoicePlaceholder), findsOneWidget);
  });
}
