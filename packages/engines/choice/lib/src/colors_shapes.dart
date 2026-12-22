import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.COLORS_SHAPES (catalog §4.2 #24, BK-084): the child finds the
/// colour or the shape that is named. Task modes: `find_colour` (cards of
/// one shape in different colours) and `find_shape` (one colour,
/// different shapes); `both` and `match` are not supported yet.
///
/// Content: drawn shapes (tags `shape`, `color`); the name asked is the
/// content string `colour_<value>` or `shape_<value>`. Note (catalog
/// Q12): high-contrast mode cannot remove colour from a colour task.
class ColorsShapesPreset extends ChoiceBoardPreset {
  const ColorsShapesPreset();

  static final EngineId id = EngineId('ENG.COLORS_SHAPES');

  static const String colourConfusion = 'colour_confusion';
  static const String shapeConfusion = 'shape_confusion';

  static const Set<String> taskModes = {'find_colour', 'find_shape'};

  /// Key of the name of [value] in the content strings.
  static String nameKey(String mode, String value) =>
      mode == 'find_colour' ? 'colour_$value' : 'shape_$value';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.COL'), SkillId('VIS.SHP')};

  static ({String mode, int optionsCount, List<String> values}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final mode = readMode(r, 'taskMode', taskModes, fallback: 'find_colour');
    final options = r.integer('optionsCount', min: 2, max: 4);
    final key = mode == 'find_colour' ? 'colours' : 'shapes';
    final raw = r.list(key);
    final values = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || v.trim().isEmpty || values.contains(v)) {
        throw ActivityDataException(
          'engineParams.$key[$i]',
          'expected a value not listed before',
        );
      }
      values.add(v);
    }
    if (values.length < options) {
      throw r.error(key, 'needs at least optionsCount ($options) values');
    }
    return (mode: mode, optionsCount: options, values: values);
  }

  static String _asked(String mode) =>
      mode == 'find_colour' ? 'color' : 'shape';
  static String _fixed(String mode) =>
      mode == 'find_colour' ? 'shape' : 'color';

  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    String mode,
    List<String> values,
  ) => [
    for (final i in choicePool(config, content, _asked(mode)))
      if (values.contains(i.tags[_asked(mode)]) &&
          i.tags.containsKey(_fixed(mode)))
        i,
  ];

  /// Values of the fixed tag that exist in every asked value.
  static List<String> _fixedValues(List<ContentItem> pool, String mode, int n) {
    final byFixed = <String, Set<String>>{};
    for (final i in pool) {
      byFixed
          .putIfAbsent(i.tags[_fixed(mode)]!, () => {})
          .add(i.tags[_asked(mode)]!);
    }
    return [
      for (final e in byFixed.entries)
        if (e.value.length >= n) e.key,
    ]..sort();
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content, p.mode, p.values);
    if (_fixedValues(pool, p.mode, p.optionsCount).isEmpty) {
      throw ActivityDataException(
        'contentRef',
        'needs one ${_fixed(p.mode)} drawn in at least optionsCount '
            '(${p.optionsCount}) of the listed values',
      );
    }
  }

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) {
    final p = params(config);
    return {for (final v in p.values) PromptWord(nameKey(p.mode, v))};
  }

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final asked = _asked(p.mode);
    final pool = _pool(config, content, p.mode, p.values);
    final fixedValues = _fixedValues(pool, p.mode, p.optionsCount);
    final error = p.mode == 'find_colour' ? colourConfusion : shapeConfusion;
    final trials = <ChoiceBoardTrial>[];
    String? lastValue;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final fixed = fixedValues[random.nextInt(fixedValues.length)];
      final items = [
        for (final i in pool)
          if (i.tags[_fixed(p.mode)] == fixed) i,
      ];
      final targets = [
        for (final i in items)
          if (i.tags[asked] != lastValue) i,
      ];
      final target = targets[random.nextInt(targets.length)];
      final others = pickDistinct(
        [
          for (final i in items)
            if (i.tags[asked] != target.tags[asked]) i,
        ],
        p.optionsCount - 1,
        random,
      );
      final (cards, index) = placeAnswer(
        ChoiceCard('t${t}_right', ItemFace(target.itemId)),
        [
          for (var i = 0; i < others.length; i++)
            ChoiceCard('t${t}_o$i', ItemFace(others[i].itemId)),
        ],
        random,
        lastIndex,
      );
      trials.add(
        ChoiceBoardTrial(
          itemId: target.itemId,
          promptKey: nameKey(p.mode, target.tags[asked]!),
          promptColor: p.mode == 'find_colour' ? target.tags[asked] : null,
          options: cards,
          answerOptionId: 't${t}_right',
          errorDetails: {
            for (var i = 0; i < others.length; i++)
              't${t}_o$i': others[i].tags[asked]!,
          },
          defaultErrorType: error,
        ),
      );
      lastValue = target.tags[asked];
      lastIndex = index;
    }
    return trials;
  }
}
