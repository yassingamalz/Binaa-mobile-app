import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'match_identical.dart';

/// One "goes with" pair of ENG.MATCH_RELATED (`engineParams.pairs`).
class RelatedPair {
  const RelatedPair(this.itemId, this.relatedItemId);

  /// The target item (e.g. `household_cup`).
  final String itemId;

  /// The item that goes with it (e.g. `food_milk`).
  final String relatedItemId;
}

/// One trial of "Match related items": the target card, and options of
/// which one goes with it. Drawn by [MatchIdenticalPlayArea] (same
/// target card, tap, tap–tap and drag).
class MatchRelatedTrial extends MatchIdenticalTrial {
  const MatchRelatedTrial({
    required super.targetItemId,
    required super.options,
    required super.matchOptionId,
    this.errorTypes = const {},
  });

  /// Error code of each wrong option.
  final Map<String, String> errorTypes;
}

/// ENG.MATCH_RELATED (catalog §4.2 #5, BK-084): link an item to the one
/// it goes with (cup – milk). The pairs are listed by the activity
/// (`engineParams.pairs`, items of the content set); first relation
/// mode: `goes_with`.
///
/// Distractors are the related items of other pairs. A distractor of the
/// same `category` tag as the target ("looks like it") is a
/// `visual_lure`; any other is a `wrong_relation`.
class MatchRelatedPreset extends EnginePreset<MatchRelatedTrial> {
  const MatchRelatedPreset();

  static final EngineId id = EngineId('ENG.MATCH_RELATED');

  static const String wrongRelation = 'wrong_relation';
  static const String visualLure = 'visual_lure';

  static const String categoryTag = 'category';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F2_PAIRING';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.REL')};

  static ({int itemsPerTrial, List<RelatedPair> pairs}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final mode = r.optString('relation') ?? 'goes_with';
    if (mode != 'goes_with') {
      throw r.error(
        'relation',
        '"$mode" is not supported yet; expected goes_with',
      );
    }
    final items = r.integer('itemsPerTrial', min: 2, max: 4);
    final raw = r.list('pairs', minLength: 2);
    final pairs = <RelatedPair>[];
    for (var i = 0; i < raw.length; i++) {
      final f = JsonFields(raw[i], 'engineParams.pairs[$i]');
      final a = f.string('item');
      final b = f.string('related');
      if (a == b) throw f.error('related', 'must differ from item');
      pairs.add(RelatedPair(a, b));
    }
    final related = {for (final p in pairs) p.relatedItemId};
    if (related.length < items) {
      throw r.error(
        'pairs',
        'needs at least itemsPerTrial ($items) different related items',
      );
    }
    return (itemsPerTrial: items, pairs: List.unmodifiable(pairs));
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < p.pairs.length; i++) {
      for (final (field, id) in [
        ('item', p.pairs[i].itemId),
        ('related', p.pairs[i].relatedItemId),
      ]) {
        if (!ids.contains(id)) {
          throw ActivityDataException(
            'engineParams.pairs[$i].$field',
            'no item "$id" in the content set',
          );
        }
      }
    }
  }

  @override
  List<MatchRelatedTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final order = <int>[];
    while (order.length < config.questionCount) {
      final round = [for (var i = 0; i < p.pairs.length; i++) i]
        ..shuffle(random);
      if (order.isNotEmpty && round.first == order.last) {
        round.add(round.removeAt(0));
      }
      order.addAll(round);
    }
    final trials = <MatchRelatedTrial>[];
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final pair = p.pairs[order[t]];
      // Related items of other pairs that are not also related to this
      // target (a target may be listed in several pairs).
      final alsoRight = {
        for (final q in p.pairs)
          if (q.itemId == pair.itemId) q.relatedItemId,
      };
      final pool = {
        for (final q in p.pairs)
          if (!alsoRight.contains(q.relatedItemId) &&
              q.relatedItemId != pair.itemId)
            q.relatedItemId,
      }.toList()..sort();
      final others = (pool..shuffle(random)).take(p.itemsPerTrial - 1).toList();
      final n = others.length + 1;
      var index = random.nextInt(n);
      if (n > 1 && index == lastIndex) {
        index = (index + 1 + random.nextInt(n - 1)) % n;
      }
      final itemIds = [...others]..insert(index, pair.relatedItemId);
      final options = [
        for (var i = 0; i < itemIds.length; i++)
          PairOption('t${t}_o$i', itemIds[i]),
      ];
      final category = content.item(pair.itemId).tags[categoryTag];
      trials.add(
        MatchRelatedTrial(
          targetItemId: pair.itemId,
          options: List.unmodifiable(options),
          matchOptionId: options[index].optionId,
          errorTypes: {
            for (final o in options)
              if (o.itemId != pair.relatedItemId)
                o.optionId:
                    category != null &&
                        content.item(o.itemId).tags[categoryTag] == category
                    ? visualLure
                    : wrongRelation,
          },
        ),
      );
      lastIndex = index;
    }
    return trials;
  }

  @override
  TrialResponse evaluate(MatchRelatedTrial trial, String optionId) {
    if (optionId == trial.matchOptionId) return const TrialResponse.correct();
    final chosen = trial.options.where((o) => o.optionId == optionId);
    return TrialResponse.incorrect(
      trial.errorTypes[optionId] ?? wrongRelation,
      errorDetail: chosen.isEmpty ? null : chosen.first.itemId,
    );
  }

  @override
  String answerOf(MatchRelatedTrial trial) => trial.matchOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      MatchIdenticalPlayArea(props: props);
}
