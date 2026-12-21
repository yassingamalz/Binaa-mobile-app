import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.MISSING_PART (catalog §4.2 #9, BK-084): a picture with one quarter
/// missing; the child taps the piece that completes it. The pieces are
/// cut at runtime (catalog: "pieces can be cut at runtime by masks"):
/// the right piece is the missing quarter, the others are the same
/// quarter of other pictures (`content_lure`). First answer mode: `tap`.
class MissingPartPreset extends ChoiceBoardPreset {
  const MissingPartPreset();

  static final EngineId id = EngineId('ENG.MISSING_PART');

  /// A piece of another picture was chosen (catalog §4.2 #9).
  static const String contentLure = 'content_lure';

  static const Set<String> answerModes = {'tap'};

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.CLO')};

  /// `engineParams`: `optionsCount` (pieces per trial), `answerMode`.
  static ({int optionsCount}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    readMode(r, 'answerMode', answerModes, fallback: 'tap');
    return (optionsCount: r.integer('optionsCount', min: 2, max: 4));
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = choicePool(config, content);
    if (pool.length < p.optionsCount) {
      throw ActivityDataException(
        'engineParams.optionsCount',
        'needs ${p.optionsCount} different pictures, the content has '
            '${pool.length}',
      );
    }
  }

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = choicePool(config, content);
    final trials = <ChoiceBoardTrial>[];
    String? last;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final from = [
        for (final i in pool)
          if (i.itemId != last) i,
      ];
      final item = from[random.nextInt(from.length)];
      final part = random.nextInt(4);
      final others = pickDistinct(
        [
          for (final i in pool)
            if (i.itemId != item.itemId) i,
        ],
        p.optionsCount - 1,
        random,
      );
      final (cards, index) = placeAnswer(
        ChoiceCard('t${t}_right', PartFace(item.itemId, part)),
        [
          for (var i = 0; i < others.length; i++)
            ChoiceCard('t${t}_o$i', PartFace(others[i].itemId, part)),
        ],
        random,
        lastIndex,
      );
      trials.add(
        ChoiceBoardTrial(
          itemId: item.itemId,
          stimulus: [HoleFace(item.itemId, part)],
          options: cards,
          answerOptionId: 't${t}_right',
          defaultErrorType: contentLure,
          errorDetails: {
            for (var i = 0; i < others.length; i++)
              't${t}_o$i': others[i].itemId,
          },
        ),
      );
      last = item.itemId;
      lastIndex = index;
    }
    return trials;
  }
}
