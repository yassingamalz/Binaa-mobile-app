import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): the tests use the real demo
/// activities of D71.
Object? _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

ActivityConfig _activity(String id) =>
    ActivityConfig.fromJson(_json('shared/activities/$id.json'));

final ContentSet _shapes = ContentSet.fromJson(
  _json('shared/content-sets/CS-SHAPES-01.json'),
);

const _activities = ['ACT-ODD_SHAPE-0001', 'ACT-ODD_COLOR-0001'];

void main() {
  const preset = OddOneOutPreset();

  test('the demo activities pass the registry checks', () {
    final registry = EngineRegistry();
    registerChoiceFamily(registry);
    for (final id in _activities) {
      expect(registry.resolve(_activity(id), _shapes), same(preset));
    }
  });

  for (final id in _activities) {
    test(
      '$id: every trial has one odd card that differs in the basis only',
      () {
        final config = _activity(id);
        final basis = OddOneOutPreset.params(config).basis;
        for (var seed = 0; seed < 40; seed++) {
          final trials = preset.planTrials(config, _shapes, Random(seed));
          expect(trials, hasLength(config.questionCount));
          String? lastMember;
          for (final t in trials) {
            expect(t.options, hasLength(4));
            final odd = t.options.where((o) => o.optionId == t.oddOptionId);
            expect(odd.single.itemId, t.oddItemId);
            expect(t.members.every((m) => m.itemId == t.memberItemId), isTrue);
            final member = _shapes.item(t.memberItemId);
            final oddItem = _shapes.item(t.oddItemId);
            expect(oddItem.tags[basis], isNot(member.tags[basis]));
            for (final tag in member.tags.keys.where((k) => k != basis)) {
              expect(oddItem.tags[tag], member.tags[tag], reason: tag);
            }
            expect(t.memberItemId, isNot(lastMember));
            lastMember = t.memberItemId;
          }
        }
      },
    );
  }

  test('the odd card moves between trials', () {
    final config = _activity('ACT-ODD_SHAPE-0001');
    for (var seed = 0; seed < 40; seed++) {
      final trials = preset.planTrials(config, _shapes, Random(seed));
      for (var i = 1; i < trials.length; i++) {
        int index(OddOneOutTrial t) =>
            t.options.indexWhere((o) => o.optionId == t.oddOptionId);
        expect(index(trials[i]), isNot(index(trials[i - 1])));
      }
    }
  });

  test('judging: the odd card is right, a member is "chose_member"', () {
    final t = preset
        .planTrials(_activity('ACT-ODD_SHAPE-0001'), _shapes, Random(1))
        .first;
    expect(preset.evaluate(t, t.oddOptionId).correct, isTrue);
    final wrong = preset.evaluate(t, t.members.first.optionId);
    expect(wrong.correct, isFalse);
    expect(wrong.errorType, OddOneOutPreset.choseMember);
    expect(preset.answerOf(t), t.oddOptionId);
  });

  test('params are checked with the field path', () {
    final json =
        _json('shared/activities/ACT-ODD_SHAPE-0001.json')!
            as Map<String, Object?>;
    final bad = ActivityConfig.fromJson({
      ...json,
      'engineParams': {'itemsPerTrial': 9, 'basis': 'shape'},
    });
    expect(
      () => preset.validate(bad, _shapes),
      throwsA(
        isA<ActivityDataException>().having(
          (e) => e.path,
          'path',
          'engineParams.itemsPerTrial',
        ),
      ),
    );
    final noBasis = ActivityConfig.fromJson({
      ...json,
      'engineParams': {'itemsPerTrial': 4, 'basis': 'size'},
    });
    expect(
      () => preset.validate(noBasis, _shapes),
      throwsA(isA<ActivityDataException>()),
    );
  });

  group('BK-116 distinct members', () {
    final objects = ContentSet.fromJson(
      _json('shared/content-sets/CS-OBJECTS-01.json'),
    );
    const distinct = ['ACT-ODD_OBJECT-0001', 'ACT-ODD_OBJECT-0002'];

    test('the object activities use distinct members and pass the checks', () {
      final registry = EngineRegistry();
      registerChoiceFamily(registry);
      for (final id in distinct) {
        final config = _activity(id);
        expect(
          OddOneOutPreset.params(config).members,
          OddOneOutPreset.membersDistinct,
        );
        expect(registry.resolve(config, objects), same(preset));
      }
      // The shapes keep the same item on every member card (default).
      expect(
        OddOneOutPreset.params(_activity('ACT-ODD_SHAPE-0001')).members,
        OddOneOutPreset.membersSame,
      );
    });

    for (final id in distinct) {
      test('$id: different members of one kind and one odd item', () {
        final config = _activity(id);
        final p = OddOneOutPreset.params(config);
        for (var seed = 0; seed < 40; seed++) {
          final trials = preset.planTrials(config, objects, Random(seed));
          expect(trials, hasLength(config.questionCount));
          String? lastGroup;
          String? lastOdd;
          int? lastIndex;
          for (final t in trials) {
            expect(t.options, hasLength(p.itemsPerTrial));
            final memberIds = [for (final m in t.members) m.itemId];
            expect(memberIds.toSet(), hasLength(p.itemsPerTrial - 1));
            final group = objects.item(memberIds.first).tags[p.basis];
            for (final m in memberIds) {
              final item = objects.item(m);
              expect(item.tags[p.basis], group);
              expect(item.matches(config.contentRef.itemTags), isTrue);
            }
            final odd = objects.item(t.oddItemId);
            expect(odd.tags[p.basis], isNot(group));
            expect(odd.matches(config.contentRef.itemTags), isTrue);
            expect(t.memberItemId, memberIds.first);
            expect(group, isNot(lastGroup));
            expect(t.oddItemId, isNot(lastOdd));
            final index = t.options.indexWhere(
              (o) => o.optionId == t.oddOptionId,
            );
            expect(index, isNot(lastIndex));
            lastGroup = group;
            lastOdd = t.oddItemId;
            lastIndex = index;
          }
        }
      });
    }

    test('the same seed plans the same trials', () {
      final config = _activity('ACT-ODD_OBJECT-0001');
      List<List<String>> plan(int seed) => [
        for (final t in preset.planTrials(config, objects, Random(seed)))
          [for (final o in t.options) o.itemId],
      ];
      expect(plan(7), plan(7));
    });

    test('members must be "same" or "distinct", with enough items', () {
      final json =
          _json('shared/activities/ACT-ODD_OBJECT-0001.json')!
              as Map<String, Object?>;
      ActivityConfig withParams(Map<String, Object?> params) =>
          ActivityConfig.fromJson({...json, 'engineParams': params});
      expect(
        () => preset.validate(
          withParams({'itemsPerTrial': 4, 'basis': 'kind', 'members': 'x'}),
          objects,
        ),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'engineParams.members',
          ),
        ),
      );
      expect(
        () => preset.validate(
          withParams({
            'itemsPerTrial': 4,
            'basis': 'name',
            'members': 'distinct',
          }),
          objects,
        ),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'contentRef',
          ),
        ),
      );
    });
  });

  group('play area', () {
    final config = _activity('ACT-ODD_SHAPE-0001');
    final trial = preset.planTrials(config, _shapes, Random(2)).first;
    final strings = ContentStrings.fromJson(
      ContentLocale.en,
      _json('en/content-sets/CS-SHAPES-01.json'),
    );

    Future<List<String>> pump(
      WidgetTester tester, {
      RunnerPhase phase = RunnerPhase.play,
      int hint = 0,
      String? wrong,
      Size size = const Size(700, 200),
    }) async {
      final chosen = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: BenaaTheme.light(),
          home: Center(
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
                    content: _shapes,
                    strings: strings,
                    addressee: Addressee.boy,
                    onChoose: chosen.add,
                    targetSize: 140,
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

    testWidgets('four cards, tapping one reports it', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final chosen = await pump(tester);
      expect(find.byType(AnswerCard), findsNWidgets(4));
      await tester.tap(find.byKey(Key('answerCard_${trial.oddOptionId}')));
      expect(chosen, [trial.oddOptionId]);
      expect(
        find.bySemanticsLabel(
          strings.text(_shapes.item(trial.oddItemId).labelKey),
        ),
        findsOneWidget,
      );
    });

    testWidgets('cards keep their size and never go below 64 dp', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      await pump(tester);
      expect(
        tester.getSize(find.byType(AnswerCard).first).width,
        moreOrLessEquals(140, epsilon: 6),
      );
      await pump(tester, size: const Size(320, 60));
      expect(
        tester.widget<AnswerCard>(find.byType(AnswerCard).first).size,
        OddOneOutPlayArea.minCard,
      );
    });

    testWidgets('states: right, try again, hints, model', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final members = trial.members;
      await pump(tester, phase: RunnerPhase.feedbackCorrect);
      expect(stateOf(tester, trial.oddOptionId), AnswerCardState.correct);
      expect(find.byKey(const Key('answerCorrectBadge')), findsOneWidget);

      final chosen = await pump(
        tester,
        phase: RunnerPhase.feedbackTryAgain,
        wrong: members[1].optionId,
      );
      expect(stateOf(tester, members[1].optionId), AnswerCardState.tryAgain);
      await tester.tap(
        find.byKey(Key('answerCard_${trial.oddOptionId}')),
        warnIfMissed: false,
      );
      expect(chosen, isEmpty, reason: 'closed during feedback');

      await pump(tester, hint: 2);
      expect(stateOf(tester, members[0].optionId), AnswerCardState.dimmed);
      expect(stateOf(tester, members[1].optionId), AnswerCardState.normal);

      await pump(tester, hint: 3);
      expect(stateOf(tester, members[0].optionId), AnswerCardState.hidden);
      expect(stateOf(tester, members[1].optionId), AnswerCardState.dimmed);

      await pump(tester, phase: RunnerPhase.modelling, hint: 4);
      expect(stateOf(tester, trial.oddOptionId), AnswerCardState.modelled);
      expect([
        for (final m in members.skip(1)) stateOf(tester, m.optionId),
      ], everyElement(AnswerCardState.dimmed));
    });
  });
}
