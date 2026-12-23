import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'choice_util.dart';

/// ENG.OBJECT_FUNCTION (catalog §4.2 #21, BK-084): "Which one do we use
/// to …?"; the child taps the object. First question mode:
/// `function_to_object`.
///
/// `engineParams.functions` lists the functions asked (e.g. `drink`,
/// `sleep`); items with that `function` tag are the objects. The question
/// of a function is the content string `function_<value>`. Distractors have a
/// different function; one from the same `group` as the answer is a
/// `related_lure`, others `unrelated`.
///
/// `engineParams.notTogether` lists pairs of functions whose objects would
/// both be a fair answer (soap and a bathtub for washing hands, BK-146):
/// asked for one, the other is not on the cards.
class ObjectFunctionPreset extends ChoiceBoardPreset {
  const ObjectFunctionPreset();

  static final EngineId id = EngineId('ENG.OBJECT_FUNCTION');

  static const String relatedLure = 'related_lure';
  static const String unrelated = 'unrelated';

  static const String functionTag = 'function';
  static const String groupTag = 'group';

  /// Key of the question of [function] in the content strings.
  static String questionKey(String function) => 'function_$function';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.REL'), SkillId('LNG.VOC')};

  static ({
    int optionsCount,
    List<String> functions,
    List<Set<String>> notTogether,
  })
  params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    readMode(r, 'questionMode', {
      'function_to_object',
    }, fallback: 'function_to_object');
    final options = r.integer('optionsCount', min: 2, max: 4);
    final raw = r.list('functions');
    final functions = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || v.trim().isEmpty) {
        throw ActivityDataException(
          'engineParams.functions[$i]',
          'expected a function tag value',
        );
      }
      if (functions.contains(v)) {
        throw ActivityDataException(
          'engineParams.functions[$i]',
          'duplicate function "$v"',
        );
      }
      functions.add(v);
    }
    if (functions.length < options) {
      throw r.error(
        'functions',
        'needs at least optionsCount ($options) functions',
      );
    }
    final pairs = <Set<String>>[];
    if (r.has('notTogether')) {
      final raw = r.list('notTogether');
      for (var i = 0; i < raw.length; i++) {
        final entry = raw[i];
        final pair = {if (entry is List) ...entry.whereType<String>()};
        if (pair.length != 2 || !pair.every(functions.contains)) {
          throw ActivityDataException(
            'engineParams.notTogether[$i]',
            'expected two of the functions',
          );
        }
        pairs.add(pair);
      }
      for (final f in functions) {
        final apart = pairs.where((p) => p.contains(f)).length;
        if (functions.length - apart < options) {
          throw r.error('notTogether', 'too few cards left for "$f"');
        }
      }
    }
    return (
      optionsCount: options,
      functions: List.unmodifiable(functions),
      notTogether: List.unmodifiable(pairs),
    );
  }

  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    List<String> functions,
  ) => [
    for (final i in choicePool(config, content, functionTag))
      if (functions.contains(i.tags[functionTag])) i,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content, p.functions);
    for (var i = 0; i < p.functions.length; i++) {
      if (!pool.any((item) => item.tags[functionTag] == p.functions[i])) {
        throw ActivityDataException(
          'engineParams.functions[$i]',
          'no item has function "${p.functions[i]}"',
        );
      }
    }
  }

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final f in params(config).functions) PromptWord(questionKey(f)),
  };

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.functions);
    final trials = <ChoiceBoardTrial>[];
    String? lastFunction;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final from = [
        for (final i in pool)
          if (i.tags[functionTag] != lastFunction) i,
      ];
      final target = from[random.nextInt(from.length)];
      final function = target.tags[functionTag]!;
      // One distractor per other function, so no card also fits.
      final byFunction = <String, List<ContentItem>>{};
      for (final i in pool) {
        final other = i.tags[functionTag]!;
        final apart = p.notTogether.any(
          (pair) => pair.contains(function) && pair.contains(other),
        );
        if (other != function && !apart) {
          byFunction.putIfAbsent(other, () => []).add(i);
        }
      }
      final functions = pickDistinct(
        byFunction.keys.toList()..sort(),
        p.optionsCount - 1,
        random,
      );
      final others = [
        for (final f in functions)
          byFunction[f]![random.nextInt(byFunction[f]!.length)],
      ];
      final (cards, index) = placeAnswer(
        ChoiceCard('t${t}_right', ItemFace(target.itemId)),
        [
          for (var i = 0; i < others.length; i++)
            ChoiceCard('t${t}_o$i', ItemFace(others[i].itemId)),
        ],
        random,
        lastIndex,
      );
      final group = target.tags[groupTag];
      trials.add(
        ChoiceBoardTrial(
          itemId: target.itemId,
          promptKey: questionKey(function),
          options: cards,
          answerOptionId: 't${t}_right',
          errorTypes: {
            for (var i = 0; i < others.length; i++)
              't${t}_o$i': group != null && others[i].tags[groupTag] == group
                  ? relatedLure
                  : unrelated,
          },
          errorDetails: {
            for (var i = 0; i < others.length; i++)
              't${t}_o$i': others[i].itemId,
          },
          defaultErrorType: unrelated,
        ),
      );
      lastFunction = function;
      lastIndex = index;
    }
    return trials;
  }
}
