import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.MISSING_PART (catalog §4.2 #9, BK-084): a picture with one quarter
/// missing; the child taps the piece that completes it. The pieces are
/// cut at runtime (catalog: "pieces can be cut at runtime by masks"):
/// the right piece is the missing quarter, the others are the same
/// quarter of other pictures (`content_lure`), of the same `category`
/// first, so the pieces look alike (another animal's ear, not a fruit). First answer mode: `tap`.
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
      final others = _similarFirst(item, pool, p.optionsCount - 1, random);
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

  /// [count] other pictures: those of [item]'s category first.
  static List<ContentItem> _similarFirst(
    ContentItem item,
    List<ContentItem> pool,
    int count,
    Random random,
  ) {
    final category = item.tags['category'];
    bool alike(ContentItem i) =>
        category != null && i.tags['category'] == category;
    final others = [
      for (final i in pool)
        if (i.itemId != item.itemId) i,
    ]..shuffle(random);
    return [
      ...others.where(alike),
      ...others.where((i) => !alike(i)),
    ].take(count).toList();
  }
}
