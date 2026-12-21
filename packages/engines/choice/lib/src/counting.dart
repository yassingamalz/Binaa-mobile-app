import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.COUNTING (catalog §4.2 #25, BK-084): the child counts a group of
/// things and taps the numeral. First answer mode: `tap_numeral` ("give N
/// by drag" and "count by tapping" are not supported yet). Numerals in
/// the child's style (D16, `PlayAreaProps.easternNumerals`).
class CountingPreset extends ChoiceBoardPreset {
  const CountingPreset();

  static final EngineId id = EngineId('ENG.COUNTING');

  /// One more or one less than the right number (catalog §4.2 #25).
  static const String offByOne = 'off_by_one';

  /// Any other numeral.
  static const String numeralConfusion = 'numeral_confusion';

  static const Set<String> layouts = {'line', 'scattered'};

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('ACA.CNT'), SkillId('ACA.NUM')};

  static ({int minCount, int maxCount, int optionsCount, bool scattered})
  params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    readMode(r, 'answerMode', {'tap_numeral'}, fallback: 'tap_numeral');
    final layout = readMode(r, 'layout', layouts, fallback: 'line');
    final lo = r.integer('minCount', min: 1, max: 10);
    final hi = r.integer('maxCount', min: 1, max: 10);
    final options = r.integer('optionsCount', min: 2, max: 4);
    if (hi < lo) throw r.error('maxCount', 'must be >= minCount ($lo)');
    return (
      minCount: lo,
      maxCount: hi,
      optionsCount: options,
      scattered: layout == 'scattered',
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    params(config);
    if (choicePool(config, content).isEmpty) {
      throw ActivityDataException('contentRef', 'no item to count');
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
    int? lastCount;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final counts = [
        for (var n = p.minCount; n <= p.maxCount; n++)
          if (n != lastCount || p.minCount == p.maxCount) n,
      ];
      final n = counts[random.nextInt(counts.length)];
      final item = pool[random.nextInt(pool.length)];
      // Distractor numerals: the neighbours first (the usual counting
      // slips), then others, from 1 to max(10, n + optionsCount).
      final near = [n - 1, n + 1]..shuffle(random);
      final far = [
        for (var v = 1; v <= max(10, n + p.optionsCount); v++)
          if ((v - n).abs() > 1) v,
      ]..shuffle(random);
      final values = [
        ...near.where((v) => v >= 1),
        ...far,
      ].take(p.optionsCount - 1).toList()..sort();
      final (cards, index) = placeAnswer(
        ChoiceCard('t${t}_right', NumeralFace(n)),
        [
          for (var i = 0; i < values.length; i++)
            ChoiceCard('t${t}_n${values[i]}', NumeralFace(values[i])),
        ],
        random,
        lastIndex,
      );
      trials.add(
        ChoiceBoardTrial(
          itemId: item.itemId,
          stimulus: [GroupFace(item.itemId, n, scattered: p.scattered)],
          options: cards,
          answerOptionId: 't${t}_right',
          errorTypes: {
            for (final v in values)
              't${t}_n$v': (v - n).abs() == 1 ? offByOne : numeralConfusion,
          },
          errorDetails: {for (final v in values) 't${t}_n$v': '$v'},
          defaultErrorType: numeralConfusion,
        ),
      );
      lastCount = n;
      lastIndex = index;
    }
    return trials;
  }
}
