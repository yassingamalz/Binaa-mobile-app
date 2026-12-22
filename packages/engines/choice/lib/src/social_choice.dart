import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

/// One scenario of ENG.SOCIAL_CHOICE (from `engineParams.scenarios`).
class SocialScenario {
  const SocialScenario({
    required this.pictureItemId,
    required this.promptKey,
    required this.options,
  });

  /// Item showing the situation (a content picture).
  final String pictureItemId;

  /// The question (content-string key), e.g. "Your friend is sad. What
  /// do you do?".
  final String promptKey;
  final List<SocialOption> options;
}

/// One response card of a scenario.
class SocialOption {
  const SocialOption({
    required this.textKey,
    required this.fitting,
    this.tag,
    this.pictureItemId,
  });

  /// The response (content-string key).
  final String textKey;

  /// A fitting response (several may fit: `multipleAcceptable`).
  final bool fitting;

  /// Specialist tag of a response that does not fit (e.g. `unkind`),
  /// logged as `errorDetail` of `chose_option` – describes the choice,
  /// never the child.
  final String? tag;

  /// Item showing the response (UX U08); null = a card with only words.
  final String? pictureItemId;
}

/// ENG.SOCIAL_CHOICE (catalog §4.2 #19, BK-084): a situation picture and
/// a question; the child taps the fitting response. No "bad child"
/// judgement: a response that does not fit gets the calm "try again"
/// cue. Each response is a picture with a short sentence under it, all in
/// one text size; the friend's picture is the largest thing (UX U08).
class SocialChoicePreset extends ChoiceBoardPreset {
  const SocialChoicePreset();

  static final EngineId id = EngineId('ENG.SOCIAL_CHOICE');

  /// A response that does not fit was chosen (+ its tag).
  static const String choseOption = 'chose_option';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('SOC.RSP'),
    SkillId('SOC.SIT'),
    SkillId('SOC.DLY'),
  };

  static List<SocialScenario> params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('scenarios', minLength: 1);
    final out = <SocialScenario>[];
    for (var i = 0; i < raw.length; i++) {
      final s = JsonFields(raw[i], 'engineParams.scenarios[$i]');
      final rawOptions = s.list('options', minLength: 2);
      if (rawOptions.length > 4) {
        throw s.error('options', 'expected 2–4 responses');
      }
      final options = <SocialOption>[];
      for (var k = 0; k < rawOptions.length; k++) {
        final o = JsonFields(rawOptions[k], s.path('options[$k]'));
        options.add(
          SocialOption(
            textKey: o.string('text'),
            fitting: o.boolean('fitting', defaultValue: false),
            tag: o.optString('tag'),
            pictureItemId: o.optString('picture'),
          ),
        );
      }
      final pictures = options.where((o) => o.pictureItemId != null).length;
      if (pictures != 0 && pictures != options.length) {
        throw s.error('options', 'needs a picture for every response or none');
      }
      if (!options.any((o) => o.fitting)) {
        throw s.error('options', 'needs at least one fitting response');
      }
      if (options.every((o) => o.fitting)) {
        throw s.error('options', 'needs a response that does not fit');
      }
      out.add(
        SocialScenario(
          pictureItemId: s.string('picture'),
          promptKey: s.string('prompt'),
          options: List.unmodifiable(options),
        ),
      );
    }
    return out;
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final scenarios = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < scenarios.length; i++) {
      if (!ids.contains(scenarios[i].pictureItemId)) {
        throw ActivityDataException(
          'engineParams.scenarios[$i].picture',
          'no item "${scenarios[i].pictureItemId}" in the content set',
        );
      }
      final options = scenarios[i].options;
      for (var k = 0; k < options.length; k++) {
        final picture = options[k].pictureItemId;
        if (picture != null && !ids.contains(picture)) {
          throw ActivityDataException(
            'engineParams.scenarios[$i].options[$k].picture',
            'no item "$picture" in the content set',
          );
        }
      }
    }
  }

  /// The questions and the answers: the answer cards are words too.
  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final s in params(config)) ...{
      PromptWord(s.promptKey),
      for (final o in s.options) PromptWord(o.textKey),
    },
  };

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final scenarios = params(config);
    // Every scenario once in random order, then again (new order) until
    // questionCount trials, never the same scenario twice in a row.
    final order = <int>[];
    while (order.length < config.questionCount) {
      final round = [for (var i = 0; i < scenarios.length; i++) i]
        ..shuffle(random);
      if (order.isNotEmpty && round.length > 1 && round.first == order.last) {
        round.add(round.removeAt(0));
      }
      order.addAll(round);
    }
    return [
      for (var t = 0; t < config.questionCount; t++)
        _trial(t, scenarios[order[t]], random),
    ];
  }

  ChoiceBoardTrial _trial(int t, SocialScenario s, Random random) {
    final shuffled = [
      for (var k = 0; k < s.options.length; k++) (k, s.options[k]),
    ]..shuffle(random);
    final cards = [
      for (final (k, o) in shuffled)
        ChoiceCard(
          't${t}_r$k',
          TextFace(o.textKey),
          pictureItemId: o.pictureItemId,
        ),
    ];
    final fitting = {
      for (final (k, o) in shuffled)
        if (o.fitting) 't${t}_r$k',
    };
    return ChoiceBoardTrial(
      itemId: s.pictureItemId,
      stimulus: [ItemFace(s.pictureItemId)],
      promptKey: s.promptKey,
      options: List.unmodifiable(cards),
      answerOptionId: cards
          .firstWhere((c) => fitting.contains(c.optionId))
          .optionId,
      acceptedOptionIds: fitting,
      defaultErrorType: choseOption,
      errorDetails: {
        for (final (k, o) in shuffled)
          if (!o.fitting && o.tag != null) 't${t}_r$k': o.tag!,
      },
    );
  }
}
