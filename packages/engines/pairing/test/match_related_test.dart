import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_pairing/benaa_engine_pairing.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Object? _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

const _id = 'ACT-MATCH_RELATED-0001';
const _set = 'CS-C3A_OBJECTS-01';

ActivityConfig _activity([Map<String, Object?>? engineParams]) =>
    ActivityConfig.fromJson({
      ...(_json('shared/activities/$_id.json')! as Map<String, Object?>),
      'engineParams': ?engineParams,
    });

final ContentSet _objects = ContentSet.fromJson(
  _json('shared/content-sets/$_set.json'),
);

void main() {
  const preset = MatchRelatedPreset();
  final pairs = MatchRelatedPreset.params(_activity()).pairs;

  test('the demo activity passes the registry checks', () {
    final registry = EngineRegistry();
    registerPairingFamily(registry);
    expect(registry.resolve(_activity(), _objects), same(preset));
  });

  test('every pair once; the related item is the match', () {
    for (var seed = 0; seed < 30; seed++) {
      final trials = preset.planTrials(_activity(), _objects, Random(seed));
      expect(trials, hasLength(4));
      expect({for (final t in trials) t.targetItemId}, hasLength(4));
      int? lastIndex;
      for (final t in trials) {
        final pair = pairs.firstWhere((p) => p.itemId == t.targetItemId);
        expect(t.options, hasLength(3));
        final match = t.options.firstWhere(
          (o) => o.optionId == t.matchOptionId,
        );
        expect(match.itemId, pair.relatedItemId);
        final ids = [for (final o in t.options) o.itemId];
        expect(ids.toSet(), hasLength(3));
        expect(ids, isNot(contains(t.targetItemId)));
        final index = t.options.indexOf(match);
        expect(index, isNot(lastIndex));
        lastIndex = index;
      }
    }
  });

  test('a distractor of the target\'s category is a visual_lure', () {
    for (var seed = 0; seed < 30; seed++) {
      for (final t in preset.planTrials(_activity(), _objects, Random(seed))) {
        final category = _objects.item(t.targetItemId).tags['category'];
        for (final o in t.distractors) {
          final r = preset.evaluate(t, o.optionId);
          expect(r.correct, isFalse);
          expect(r.errorDetail, o.itemId);
          expect(
            r.errorType,
            _objects.item(o.itemId).tags['category'] == category
                ? MatchRelatedPreset.visualLure
                : MatchRelatedPreset.wrongRelation,
          );
        }
        expect(preset.evaluate(t, t.matchOptionId).correct, isTrue);
        expect(preset.answerOf(t), t.matchOptionId);
      }
    }
  });

  test('params: other relations refused, unknown items with path', () {
    expect(
      () => preset.validate(
        _activity({
          'relation': 'part_whole',
          'itemsPerTrial': 2,
          'pairs': [
            {'item': 'household_cup', 'related': 'food_milk'},
            {'item': 'clothes_socks', 'related': 'clothes_shoes'},
          ],
        }),
        _objects,
      ),
      throwsA(
        isA<ActivityDataException>().having(
          (e) => e.path,
          'path',
          'engineParams.relation',
        ),
      ),
    );
    expect(
      () => preset.validate(
        _activity({
          'itemsPerTrial': 2,
          'pairs': [
            {'item': 'household_cup', 'related': 'food_milk'},
            {'item': 'clothes_socks', 'related': 'food_pizza'},
          ],
        }),
        _objects,
      ),
      throwsA(
        isA<ActivityDataException>().having(
          (e) => e.path,
          'path',
          'engineParams.pairs[1].related',
        ),
      ),
    );
  });

  testWidgets('drawn by the match play area: tap and drag choose', (
    tester,
  ) async {
    final trial = preset.planTrials(_activity(), _objects, Random(1)).first;
    final strings = ContentStrings.fromJson(
      ContentLocale.en,
      _json('en/content-sets/$_set.json'),
    );
    final chosen = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: BenaaTheme.light(),
        home: Center(
          child: SizedBox(
            width: 700,
            height: 300,
            child: Builder(
              builder: (context) => preset.buildPlayArea(
                context,
                PlayAreaProps(
                  trial: trial,
                  phase: RunnerPhase.play,
                  hintLevel: 2,
                  wrongOptionId: null,
                  content: _objects,
                  strings: strings,
                  addressee: Addressee.boy,
                  onChoose: chosen.add,
                  targetSize: 120,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('matchTarget')), findsOneWidget);
    expect(find.byType(AnswerCard), findsNWidgets(3));
    expect(
      tester
          .widget<AnswerCard>(
            find.byKey(Key('answerCard_${trial.distractors.first.optionId}')),
          )
          .state,
      AnswerCardState.dimmed,
    );
    await tester.tap(find.byKey(Key('answerCard_${trial.matchOptionId}')));
    expect(chosen, [trial.matchOptionId]);
  });
}
