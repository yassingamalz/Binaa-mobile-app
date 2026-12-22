import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'choice_util.dart';

/// One cause → effect pair of ENG.CAUSE_EFFECT.
class CauseEffectPair {
  const CauseEffectPair({
    required this.causeItemId,
    required this.effectItemId,
    this.promptKey,
  });

  final String causeItemId;
  final String effectItemId;

  /// Question of the pair (content-string key); the activity
  /// instruction only when null.
  final String? promptKey;
}

/// ENG.CAUSE_EFFECT – gap engine #28 (catalog §6.2 option A, BK-086):
/// "What happens next?": the cause picture, then the effects to choose
/// from. **Draft**: D29 adds the gap engines after the pilot, with
/// clinical-owner approval; the child app does not register it and the
/// content validator accepts only `draft` activities [pending D6].
class CauseEffectPreset extends ChoiceBoardPreset {
  const CauseEffectPreset();

  static final EngineId id = EngineId('ENG.CAUSE_EFFECT');

  /// An effect of another cause was chosen [Suggestion].
  static const String wrongEffect = 'wrong_effect';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.CAE')};

  static ({int optionsCount, List<CauseEffectPair> pairs}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final options = r.integer('optionsCount', min: 2, max: 4);
    final raw = r.list('pairs', minLength: 2);
    final pairs = <CauseEffectPair>[];
    for (var i = 0; i < raw.length; i++) {
      final f = JsonFields(raw[i], 'engineParams.pairs[$i]');
      pairs.add(
        CauseEffectPair(
          causeItemId: f.string('cause'),
          effectItemId: f.string('effect'),
          promptKey: f.optString('prompt'),
        ),
      );
    }
    final effects = {for (final p in pairs) p.effectItemId};
    if (effects.length < options) {
      throw r.error(
        'pairs',
        'needs at least optionsCount ($options) different effects',
      );
    }
    return (optionsCount: options, pairs: List.unmodifiable(pairs));
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < p.pairs.length; i++) {
      for (final (field, id) in [
        ('cause', p.pairs[i].causeItemId),
        ('effect', p.pairs[i].effectItemId),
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
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final pair in params(config).pairs)
      if (pair.promptKey case final key?) PromptWord(key),
  };

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final trials = <ChoiceBoardTrial>[];
    final order = <int>[];
    while (order.length < config.questionCount) {
      final round = [for (var i = 0; i < p.pairs.length; i++) i]
        ..shuffle(random);
      if (order.isNotEmpty && round.first == order.last) {
        round.add(round.removeAt(0));
      }
      order.addAll(round);
    }
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final pair = p.pairs[order[t]];
      final others = pickDistinct(
        {
          for (final q in p.pairs)
            if (q.effectItemId != pair.effectItemId) q.effectItemId,
        }.toList()..sort(),
        p.optionsCount - 1,
        random,
      );
      final (cards, index) = placeAnswer(
        ChoiceCard('t${t}_right', ItemFace(pair.effectItemId)),
        [
          for (var i = 0; i < others.length; i++)
            ChoiceCard('t${t}_o$i', ItemFace(others[i])),
        ],
        random,
        lastIndex,
      );
      trials.add(
        ChoiceBoardTrial(
          itemId: pair.causeItemId,
          stimulus: [ItemFace(pair.causeItemId)],
          promptKey: pair.promptKey,
          options: cards,
          answerOptionId: 't${t}_right',
          errorDetails: {
            for (var i = 0; i < others.length; i++) 't${t}_o$i': others[i],
          },
          defaultErrorType: wrongEffect,
        ),
      );
      lastIndex = index;
    }
    return trials;
  }
}
