/// Plain names and choices of the activity builder (BK-124, finding U11).
///
/// A specialist sees names, lists of values that work and short help. The
/// keys of the activity file (`pairCount`, `CS-ANIMALS-01`, `kind=wild`)
/// stay in the data. Settings that describe the pictures and answers of a
/// game (a story, the pairs of a matching game) are kept from the model
/// activity and are not listed.
library;

import 'package:binaa_l10n/binaa_l10n.dart';

import '../widgets/common.dart' show localeLabel;
import 'activity_builder.dart';

/// One value of a setting.
class BuilderOption {
  const BuilderOption(this.value, this.label);

  final Object value;
  final String label;
}

/// One setting of a game the specialist can change.
class BuilderSetting {
  const BuilderSetting(this.key, this.label, this.options, {this.help});

  /// Key in `engineParams`.
  final String key;
  final String label;
  final List<BuilderOption> options;
  final String? help;
}

/// Name of a picture bank (content set).
String bankName(AppLocalizations l, String contentSetId) =>
    switch (contentSetId) {
      'CS-ANIMALS-01' => l.dashBuilderBankAnimals,
      'CS-OBJECTS-01' => l.dashBuilderBankObjects,
      'CS-SHAPES-01' => l.dashBuilderBankShapes,
      'CS-WORDS-01' => l.dashBuilderBankWords,
      'CS-EMOTIONS-01' => l.dashBuilderBankEmotions,
      'CS-C3A_OBJECTS-01' => l.dashBuilderBankChoices,
      'CS-C3A_SHAPES-01' => l.dashBuilderBankBasicShapes,
      'CS-C3A_CAUSE-01' => l.dashBuilderBankCause,
      'CS-C3A_FACES-01' => l.dashBuilderBankSocial,
      'CS-C3B_SENTENCE-01' => l.dashBuilderBankSentence,
      'CS-C3C_STORY-01' => l.dashBuilderBankStory,
      'CS-PICTURES-01' => l.dashBuilderBankColoring,
      'CS-BUILDS-01' => l.dashBuilderBankBuilds,
      'CS-TRANSPORT-01' => l.homeSetTransport,
      'CS-RELATIONS-01' => l.homeSetRelations,
      'CS-HOME-01' => l.homeSetHome,
      'CS-HOME-02' => l.homeSetUses,
      'CS-NATURE-01' => l.natureBankAnimals,
      'CS-NATURE_HOMES-01' => l.natureBankHomes,
      'CS-NATURE_BIRDS-01' => l.natureBankBirds,
      'CS-NATURE_PARTS-01' => l.natureBankParts,
      _ => l.dashBuilderBankOther,
    };

/// Name of a group of pictures (one item tag), or null when the tag is not
/// a group a specialist would choose.
String? tagName(AppLocalizations l, String key, String value) =>
    switch ((key, value)) {
      ('kind', 'wild') => l.dashBuilderTagWild,
      ('kind', 'home') => l.dashBuilderTagHomeAnimals,
      ('kind', 'food') => l.dashBuilderTagFoodAll,
      ('kind' || 'group' || 'category', final v) => switch (v) {
        'animal' => l.dashBuilderTagAnimal,
        'fruit' => l.dashBuilderTagFruit,
        'food' => l.dashBuilderTagFood,
        'clothes' => l.dashBuilderTagClothes,
        'household' => l.dashBuilderTagHousehold,
        'vehicle' => l.dashBuilderTagVehicle,
        'kitchen' => l.dashBuilderTagKitchen,
        'bedroom' => l.dashBuilderTagBedroom,
        'living_room' => l.dashBuilderTagLivingRoom,
        'bathroom' => l.dashBuilderTagBathroom,
        _ => null,
      },
      ('shape', 'circle') => l.dashBuilderTagCircle,
      ('shape', 'square') => l.dashBuilderTagSquare,
      ('shape', 'triangle') => l.dashBuilderTagTriangle,
      ('shape', 'star') => l.dashBuilderTagStar,
      ('shape', 'heart') => l.dashBuilderTagHeart,
      ('shape', 'diamond') => l.dashBuilderTagDiamond,
      ('color', 'purple') => l.dashBuilderTagPurple,
      ('color', 'orange') => l.dashBuilderTagOrange,
      ('color', 'green') => l.dashBuilderTagGreen,
      ('color', 'blue') => l.dashBuilderTagBlue,
      ('character', 'boy') => l.dashBuilderTagBoyFaces,
      ('character', 'girl') => l.dashBuilderTagGirlFaces,
      ('quarters', 'full') => l.dashBuilderTagWhole,
      _ => null,
    };

/// The settings of [draft]'s game that have a plain name, with the values
/// the app accepts. [bank] gives the ways its pictures can be compared.
List<BuilderSetting> builderSettings(
  AppLocalizations l,
  BuilderDraft draft,
  PictureBank? bank,
) {
  List<BuilderOption> numbers(int from, int to) => [
    for (var i = from; i <= to; i++) BuilderOption(i, '$i'),
  ];
  String seconds(num ms) {
    final s = ms / 1000;
    return l.dashSecondsValue(s == s.roundToDouble() ? '${s.round()}' : '$s');
  }

  List<BuilderOption> times(List<int> ms) => [
    for (final t in ms) BuilderOption(t, seconds(t)),
  ];
  List<BuilderOption> basis() => [
    BuilderOption('name', l.dashBuilderOptionSamePicture),
    for (final (key, label) in [
      ('color', l.dashBuilderOptionColour),
      ('shape', l.dashBuilderOptionShape),
      ('group', l.dashBuilderOptionGroup),
      ('category', l.dashBuilderOptionGroup),
      ('emotion', l.dashBuilderOptionFeeling),
      ('character', l.dashBuilderOptionCharacter),
    ])
      if (bank?.tags.containsKey(key) ?? false) BuilderOption(key, label),
  ];

  final engine = draft.engineId;
  BuilderSetting? setting(String key) => switch (key) {
    'pairCount' => BuilderSetting(key, l.dashBuilderParamPairs, numbers(2, 8)),
    'flipBackDelayMs' => BuilderSetting(
      key,
      l.dashBuilderParamFlipBack,
      times(const [500, 800, 1000, 1200, 1500, 2000, 3000, 5000]),
    ),
    'optionsCount' => BuilderSetting(
      key,
      l.dashBuilderParamAnswers,
      numbers(2, 4),
    ),
    'itemsPerTrial' => BuilderSetting(
      key,
      l.dashBuilderParamCards,
      switch (engine) {
        'ENG.ODD_ONE_OUT' => numbers(3, 6),
        'ENG.MATCH_RELATED' => numbers(2, 4),
        _ => numbers(2, 6),
      },
    ),
    'itemsCount' => BuilderSetting(key, l.dashBuilderParamCards, numbers(2, 4)),
    'basis' => BuilderSetting(
      key,
      engine == 'ENG.ODD_ONE_OUT'
          ? l.dashBuilderParamOddBasis
          : l.dashBuilderParamBasis,
      basis(),
    ),
    'distractorCount' => BuilderSetting(
      key,
      l.dashBuilderParamOtherPictures,
      engine == 'ENG.HIDDEN_OBJECTS' ? numbers(2, 16) : numbers(1, 12),
      help: l.dashBuilderParamOtherPicturesHelp,
    ),
    'targetCount' when engine == 'ENG.BUBBLES' => BuilderSetting(
      key,
      l.dashBuilderParamBubbles,
      numbers(1, 5),
    ),
    'otherCount' => BuilderSetting(
      key,
      l.dashBuilderParamOtherBubbles,
      numbers(1, 7),
    ),
    'pace' => BuilderSetting(key, l.dashBuilderParamPace, [
      BuilderOption(0, l.dashBuilderOptionStill),
      BuilderOption(1, l.dashBuilderOptionSlow),
      BuilderOption(2, l.dashBuilderOptionSteady),
    ]),
    'pots' => BuilderSetting(
      key,
      l.dashBuilderParamPots,
      numbers(2, draft.engineParams['mode'] == 'free' ? 5 : 6),
    ),
    'showPlace' => BuilderSetting(key, l.dashBuilderParamShowPlace, const []),
    'targetCount' => BuilderSetting(
      key,
      l.dashBuilderParamTargets,
      numbers(1, 5),
    ),
    'minCount' => BuilderSetting(key, l.dashBuilderParamLowest, numbers(1, 10)),
    'maxCount' => BuilderSetting(
      key,
      l.dashBuilderParamHighest,
      engine == 'ENG.COMPARE' ? numbers(2, 10) : numbers(1, 10),
    ),
    'layout' when engine == 'ENG.COUNTING' => BuilderSetting(
      key,
      l.dashBuilderParamLayout,
      [
        BuilderOption('line', l.dashBuilderOptionLine),
        BuilderOption('scattered', l.dashBuilderOptionScattered),
      ],
    ),
    'question' when engine == 'ENG.COMPARE' => BuilderSetting(
      key,
      l.dashBuilderParamQuestion,
      draft.engineParams['dimension'] == 'quantity'
          ? [
              BuilderOption('more', l.dashBuilderOptionMore),
              BuilderOption('less', l.dashBuilderOptionLess),
            ]
          : [
              BuilderOption('bigger', l.dashBuilderOptionBigger),
              BuilderOption('smaller', l.dashBuilderOptionSmaller),
            ],
    ),
    'ghostImageOpacity' => BuilderSetting(key, l.dashBuilderParamGhost, [
      BuilderOption(0, l.dashBuilderOptionHidden),
      BuilderOption(15, l.dashBuilderOptionFaint),
      BuilderOption(25, l.dashBuilderOptionMedium),
      BuilderOption(50, l.dashBuilderOptionClear),
    ], help: l.dashBuilderParamGhostHelp),
    'cols' => BuilderSetting(key, l.dashBuilderParamColumns, numbers(3, 8)),
    'rows' => BuilderSetting(key, l.dashBuilderParamRows, numbers(3, 8)),
    'startCorner' => BuilderSetting(key, l.dashBuilderParamStart, [
      BuilderOption('top_right', l.dashBuilderOptionTopRight),
      BuilderOption('top_left', l.dashBuilderOptionTopLeft),
    ]),
    'input' when engine == 'ENG.MAZE' => BuilderSetting(
      key,
      l.dashBuilderParamMove,
      [
        BuilderOption('drag', l.dashBuilderOptionDrag),
        BuilderOption('tap', l.dashBuilderOptionTap),
        BuilderOption('pad', l.dashBuilderOptionPad),
      ],
    ),
    'padCount' => BuilderSetting(key, l.dashBuilderParamPads, numbers(2, 6)),
    'sequenceLength' => BuilderSetting(
      key,
      l.dashBuilderParamLength,
      numbers(2, 6),
    ),
    'playbackIntervalMs' => BuilderSetting(
      key,
      l.dashBuilderParamSpeed,
      times(const [600, 800, 1000, 1500, 2000, 3000]),
    ),
    'prefilledSteps' => BuilderSetting(
      key,
      l.dashBuilderParamPrefilled,
      numbers(0, 4),
    ),
    'switchAfter' => BuilderSetting(
      key,
      l.dashBuilderParamSwitch,
      numbers(1, 10),
    ),
    'pattern' => BuilderSetting(key, l.dashBuilderParamPattern, [
      BuilderOption('AB', l.dashBuilderOptionPatternAB),
      BuilderOption('ABB', l.dashBuilderOptionPatternABB),
      BuilderOption('AAB', l.dashBuilderOptionPatternAAB),
      BuilderOption('ABC', l.dashBuilderOptionPatternABC),
    ]),
    'patternBy' => BuilderSetting(key, l.dashBuilderParamPatternBy, [
      BuilderOption('shape', l.dashBuilderOptionShape),
      BuilderOption('color', l.dashBuilderOptionColour),
    ]),
    'visibleLength' => BuilderSetting(
      key,
      l.dashBuilderParamVisible,
      numbers(4, 8),
    ),
    'itemCount' => BuilderSetting(key, l.dashBuilderParamItems, numbers(4, 12)),
    'differenceCount' => BuilderSetting(
      key,
      l.dashBuilderParamDifferences,
      numbers(1, 5),
    ),
    'goPercent' => BuilderSetting(key, l.dashBuilderParamGoShare, [
      for (var i = 30; i <= 80; i += 10)
        BuilderOption(i, l.dashPercentValue('$i')),
    ]),
    'tolerance' => BuilderSetting(key, l.dashBuilderParamTolerance, [
      BuilderOption(1, l.dashBuilderOptionNarrow),
      BuilderOption(2, l.dashBuilderOptionMedium),
      BuilderOption(3, l.dashBuilderOptionWide),
    ]),
    'guidance' => BuilderSetting(key, l.dashBuilderParamGuide, [
      BuilderOption('dotted', l.dashBuilderOptionDotted),
      BuilderOption('faded', l.dashBuilderOptionFaded),
      BuilderOption('start_dot', l.dashBuilderOptionStartDot),
    ]),
    'showArrows' => BuilderSetting(key, l.dashBuilderParamArrows, const []),
    'itemsShown' => BuilderSetting(key, l.dashBuilderParamShown, numbers(3, 6)),
    _ => null,
  };

  return [for (final key in draft.engineParams.keys) ?setting(key)];
}

/// Name of a text of the activity. Texts of the same kind are numbered in
/// the order of the model activity ([keys]).
String builderTextLabel(AppLocalizations l, String key, List<String> keys) {
  String number(bool Function(String k) same) =>
      '${keys.where(same).toList().indexOf(key) + 1}';
  String of(String prefix) => number((k) => k.startsWith(prefix));
  bool isPrompt(String k) => k.startsWith('social_') && k.endsWith('_prompt');
  if (key == 'title') return l.dashBuilderTextTitle;
  if (key == 'instruction') return l.dashBuilderTextInstruction;
  if (key == 'cardBack') return l.dashBuilderTextCardBack;
  if (key.startsWith('cmd_')) return l.dashBuilderTextCommand(of('cmd_'));
  if (key.startsWith('cause_')) return l.dashBuilderTextQuestion(of('cause_'));
  if (key.startsWith('q_')) return l.dashBuilderTextQuestion(of('q_'));
  if (key.startsWith('rule_')) return l.dashBuilderTextRule(of('rule_'));
  if (key.startsWith('card_')) return l.dashBuilderTextWord(of('card_'));
  if (key.startsWith('bin_')) return l.dashBuilderTextBasket(of('bin_'));
  if (key.startsWith('page_')) return l.dashBuilderTextPage(of('page_'));
  if (isPrompt(key)) return l.dashBuilderTextQuestion(number(isPrompt));
  if (key.startsWith('social_')) {
    // Answers follow the question they belong to.
    var question = 0;
    var answer = 0;
    for (final k in keys) {
      if (isPrompt(k)) {
        question++;
        answer = 0;
      } else if (k.startsWith('social_')) {
        answer++;
      }
      if (k == key) break;
    }
    return l.dashBuilderTextAnswerOf('$question', '$answer');
  }
  return l.dashBuilderTextOther('${keys.indexOf(key) + 1}');
}

/// What to do about [issue], in plain words.
String builderFix(
  AppLocalizations l,
  BuilderIssue issue,
  BuilderDraft draft,
  PictureBank? bank,
) {
  final field = issue.field;
  for (final locale in draft.locales) {
    if (field.startsWith('${locale.wire}.')) {
      final keys = draft.texts[locale]!.keys.toList();
      final key = field.substring(locale.wire.length + 1);
      final name = builderTextLabel(l, key.split('.').first, keys);
      return l.dashBuilderFixText('$name · ${localeLabel(l, locale)}');
    }
  }
  if (field == 'targetSkills.primary') return l.dashBuilderFixSkill;
  if (field == 'questionCount') {
    return l.dashBuilderFixSetting(l.dashQuestionCount);
  }
  if (field == 'contentRef.contentSetId') return l.dashBuilderFixBank;
  final settings = builderSettings(l, draft, bank);
  BuilderSetting? named(Iterable<String> keys) =>
      settings.where((s) => keys.contains(s.key)).firstOrNull;
  if (field.startsWith('contentRef')) {
    final count = named(_countKeys);
    return count == null
        ? l.dashBuilderFixBank
        : l.dashBuilderFixPictures(count.label);
  }
  if (field.startsWith('engineParams.')) {
    // A picture to colour needs at least as many colours as it has.
    final own = named([
      field.startsWith('engineParams.pictures')
          ? 'pots'
          : field.substring('engineParams.'.length),
    ]);
    if (own != null) {
      return _countKeys.contains(own.key)
          ? l.dashBuilderFixPictures(own.label)
          : l.dashBuilderFixSetting(own.label);
    }
    return l.dashBuilderFixBank;
  }
  return l.dashBuilderFixOther;
}

/// Settings that say how many pictures a question needs.
const _countKeys = [
  'pairCount',
  'itemsPerTrial',
  'itemsCount',
  'optionsCount',
  'itemsShown',
  'itemCount',
  'padCount',
  'targetCount',
  'distractorCount',
  'otherCount',
];
