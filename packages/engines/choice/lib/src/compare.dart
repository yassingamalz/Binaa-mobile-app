import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.COMPARE (catalog §4.2 #17, BK-084): the child taps the bigger /
/// smaller picture, or the group with more / fewer things. First mode:
/// `select_one` (ordering by drag is not supported yet).
///
/// - `dimension: size`: the same item drawn at different sizes;
///   `question`: `bigger` | `smaller`.
/// - `dimension: quantity`: groups of the same item; `question`: `more` |
///   `less`; counts from 1 to `maxCount`.
class ComparePreset extends ChoiceBoardPreset {
  const ComparePreset();

  static final EngineId id = EngineId('ENG.COMPARE');

  /// The opposite extreme was chosen (catalog §4.2 #17).
  static const String reversed = 'reversed';

  /// Neither the answer nor its opposite (three or more cards).
  static const String notExtreme = 'not_extreme';

  static const Map<String, Set<String>> questions = {
    'size': {'bigger', 'smaller'},
    'quantity': {'more', 'less'},
  };

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('ACA.MTH'), SkillId('COG.LOG')};

  static ({String dimension, String question, int itemsCount, int maxCount})
  params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    readMode(r, 'mode', {'select_one'}, fallback: 'select_one');
    final dimension = readMode(
      r,
      'dimension',
      questions.keys.toSet(),
      fallback: 'size',
    );
    final question = r.string('question');
    if (!questions[dimension]!.contains(question)) {
      throw r.error(
        'question',
        'for dimension "$dimension" expected one of '
            '${questions[dimension]!.join(', ')}',
      );
    }
    final items = r.integer('itemsCount', min: 2, max: 4);
    final maxCount = r.has('maxCount')
        ? r.integer('maxCount', min: 2, max: 10)
        : 5;
    if (dimension == 'quantity' && maxCount < items) {
      throw r.error('maxCount', 'needs at least itemsCount ($items)');
    }
    return (
      dimension: dimension,
      question: question,
      itemsCount: items,
      maxCount: maxCount,
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    params(config);
    if (choicePool(config, content).isEmpty) {
      throw ActivityDataException('contentRef', 'no item to compare');
    }
  }

  /// Picture scales of the size cards, smallest first.
  static const List<double> scales = [0.4, 0.6, 0.8, 1.0];

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = choicePool(config, content);
    final wantsMax = p.question == 'bigger' || p.question == 'more';
    final trials = <ChoiceBoardTrial>[];
    String? last;
    for (var t = 0; t < config.questionCount; t++) {
      final from = [
        for (final i in pool)
          if (i.itemId != last || pool.length == 1) i,
      ];
      final item = from[random.nextInt(from.length)];
      // Values in card order (random); the answer is the extreme.
      final List<num> values;
      if (p.dimension == 'size') {
        values = pickDistinct(scales, p.itemsCount, random);
      } else {
        values = pickDistinct(
          [for (var n = 1; n <= p.maxCount; n++) n],
          p.itemsCount,
          random,
        );
      }
      final sorted = values.toList()..sort();
      final answer = wantsMax ? sorted.last : sorted.first;
      final opposite = wantsMax ? sorted.first : sorted.last;
      final cards = [
        for (var i = 0; i < values.length; i++)
          ChoiceCard(
            't${t}_o$i',
            p.dimension == 'size'
                ? ItemFace(item.itemId, scale: values[i].toDouble())
                : GroupFace(item.itemId, values[i].toInt()),
          ),
      ];
      final answerIndex = values.indexOf(answer);
      trials.add(
        ChoiceBoardTrial(
          itemId: item.itemId,
          options: List.unmodifiable(cards),
          answerOptionId: 't${t}_o$answerIndex',
          errorTypes: {
            for (var i = 0; i < values.length; i++)
              if (i != answerIndex)
                't${t}_o$i': values[i] == opposite ? reversed : notExtreme,
          },
          defaultErrorType: reversed,
        ),
      );
      last = item.itemId;
    }
    return trials;
  }
}
