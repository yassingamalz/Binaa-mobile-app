import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'odd_one_out.dart';

/// One trial of "Recognize facial emotions" in the word → face mode: the
/// word of one emotion and faces of the same character, each with a
/// different emotion.
class EmotionFacesTrial extends Trial {
  const EmotionFacesTrial({
    required this.targetEmotion,
    required this.character,
    required this.targetItemId,
    required this.options,
    required this.optionEmotions,
    required this.answerOptionId,
  });

  /// Emotion the child looks for (content tag `emotion`).
  final String targetEmotion;

  /// Character of every face in the trial (content tag `character`).
  final String character;
  final String targetItemId;

  /// Answer cards in card order.
  final List<ChoiceOption> options;

  /// Emotion of each card, by option ID.
  final Map<String, String> optionEmotions;
  final String answerOptionId;

  @override
  String get itemId => targetItemId;

  /// Cards that do not show [targetEmotion], in card order.
  List<ChoiceOption> get distractors => [
    for (final o in options)
      if (o.optionId != answerOptionId) o,
  ];

  /// Arabic adjectives follow the character's gender (سعيد / سعيدة).
  Addressee get addressee => addresseeOf(character);

  static Addressee addresseeOf(String character) =>
      character == 'girl' ? Addressee.girl : Addressee.boy;
}

/// ENG.EMOTION_FACES (catalog §4.2 #12, BK-083). First task mode:
/// `word_to_face`.
class EmotionFacesPreset extends EnginePreset<EmotionFacesTrial> {
  const EmotionFacesPreset();

  static final EngineId id = EngineId('ENG.EMOTION_FACES');

  /// Error code when a face with another emotion is chosen (catalog §4.2
  /// #12); the emotion chosen ([chosenEmotion]) goes into the result as
  /// `errorDetail`, e.g. `confused_with` + `sad`.
  static const String confusedWith = 'confused_with';

  /// Task modes this version plays (catalog: word → face · face → word
  /// picture · face → face · situation → face).
  static const Set<String> supportedTaskModes = {'word_to_face'};

  /// Content tags read from the items.
  static const String emotionTag = 'emotion';
  static const String characterTag = 'character';

  /// Key of an emotion's word in the content strings, e.g.
  /// `emotion_happy`; in Arabic a `{boy, girl}` value.
  static String wordKey(String emotion) => 'emotion_$emotion';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('SOC.EMR')};

  /// `engineParams` read from the activity.
  static ({String taskMode, int optionsCount, List<String> emotionSet}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final taskMode = r.string('taskMode');
    if (!supportedTaskModes.contains(taskMode)) {
      throw r.error(
        'taskMode',
        'task mode "$taskMode" is not supported yet; '
            'expected one of ${supportedTaskModes.join(', ')}',
      );
    }
    final optionsCount = r.integer('optionsCount', min: 2, max: 4);
    final raw = r.list('emotionSet');
    final emotions = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      final path = '${r.path('emotionSet')}[$i]';
      if (v is! String || v.trim().isEmpty) {
        throw ActivityDataException(path, 'expected a non-empty string');
      }
      if (emotions.contains(v)) {
        throw ActivityDataException(path, 'duplicate emotion "$v"');
      }
      emotions.add(v);
    }
    if (emotions.length < optionsCount) {
      throw r.error(
        'emotionSet',
        'needs at least optionsCount ($optionsCount) emotions',
      );
    }
    return (
      taskMode: taskMode,
      optionsCount: optionsCount,
      emotionSet: List.unmodifiable(emotions),
    );
  }

  /// Faces of the pool by character, then by emotion.
  Map<String, Map<String, List<ContentItem>>> _faces(
    ActivityConfig config,
    ContentSet content,
    List<String> emotionSet,
  ) {
    final faces = <String, Map<String, List<ContentItem>>>{};
    for (final item in content.items) {
      final emotion = item.tags[emotionTag];
      final character = item.tags[characterTag];
      if (emotion == null ||
          character == null ||
          !emotionSet.contains(emotion) ||
          !item.matches(config.contentRef.itemTags)) {
        continue;
      }
      faces
          .putIfAbsent(character, () => {})
          .putIfAbsent(emotion, () => [])
          .add(item);
    }
    return faces;
  }

  /// Characters with faces of at least [optionsCount] emotions, sorted.
  static List<String> _qualifying(
    Map<String, Map<String, List<ContentItem>>> faces,
    int optionsCount,
  ) => [
    for (final e in faces.entries)
      if (e.value.length >= optionsCount) e.key,
  ]..sort();

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final faces = _faces(config, content, p.emotionSet);
    if (faces.isEmpty) {
      throw ActivityDataException(
        'contentRef',
        'needs items with tags "$emotionTag" (one of the emotionSet) and '
            '"$characterTag"',
      );
    }
    for (final e in faces.entries) {
      if (e.value.length < p.optionsCount) {
        throw ActivityDataException(
          'contentRef',
          'character "${e.key}" has faces of ${e.value.length} emotions; '
              'needs at least optionsCount (${p.optionsCount})',
        );
      }
    }
  }

  @override
  List<PromptWord> promptWords(EmotionFacesTrial trial) => [
    PromptWord(wordKey(trial.targetEmotion), addressee: trial.addressee),
  ];

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) {
    final faces = _faces(config, content, params(config).emotionSet);
    return {
      for (final e in faces.entries)
        for (final emotion in e.value.keys)
          PromptWord(
            wordKey(emotion),
            addressee: EmotionFacesTrial.addresseeOf(e.key),
          ),
    };
  }

  @override
  List<EmotionFacesTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final faces = _faces(config, content, p.emotionSet);
    final characters = _qualifying(faces, p.optionsCount);
    if (characters.isEmpty) {
      throw ActivityDataException('contentRef', 'no character qualifies');
    }
    final start = random.nextInt(characters.length);
    final trials = <EmotionFacesTrial>[];
    String? lastTarget;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final character = characters[(start + t) % characters.length];
      final byEmotion = faces[character]!;
      // Emotions in the order of the emotionSet, so a seed plans the same
      // trials whatever the order of the content set.
      final emotions = [
        for (final e in p.emotionSet)
          if (byEmotion.containsKey(e)) e,
      ];
      final targets = [
        for (final e in emotions)
          if (e != lastTarget) e,
      ];
      final target = targets[random.nextInt(targets.length)];
      final others = [
        for (final e in emotions)
          if (e != target) e,
      ]..shuffle(random);
      final distractors = others.take(p.optionsCount - 1).toList();

      var answerIndex = random.nextInt(p.optionsCount);
      if (answerIndex == lastIndex) {
        answerIndex =
            (answerIndex + 1 + random.nextInt(p.optionsCount - 1)) %
            p.optionsCount;
      }
      final cardEmotions = [...distractors]..insert(answerIndex, target);

      final options = <ChoiceOption>[];
      final optionEmotions = <String, String>{};
      String? targetItemId;
      for (var i = 0; i < cardEmotions.length; i++) {
        final items = byEmotion[cardEmotions[i]]!;
        final item = items[random.nextInt(items.length)];
        final option = ChoiceOption('t${t}_o$i', item.itemId);
        options.add(option);
        optionEmotions[option.optionId] = cardEmotions[i];
        if (i == answerIndex) targetItemId = item.itemId;
      }
      trials.add(
        EmotionFacesTrial(
          targetEmotion: target,
          character: character,
          targetItemId: targetItemId!,
          options: List.unmodifiable(options),
          optionEmotions: Map.unmodifiable(optionEmotions),
          answerOptionId: options[answerIndex].optionId,
        ),
      );
      lastTarget = target;
      lastIndex = answerIndex;
    }
    return trials;
  }

  @override
  TrialResponse evaluate(EmotionFacesTrial trial, String optionId) =>
      optionId == trial.answerOptionId
      ? const TrialResponse.correct()
      : TrialResponse.incorrect(
          confusedWith,
          errorDetail: chosenEmotion(trial, optionId),
        );

  /// Emotion of the card [optionId] (for "confused with which emotion");
  /// null for an unknown option.
  static String? chosenEmotion(EmotionFacesTrial trial, String optionId) =>
      trial.optionEmotions[optionId];

  @override
  String answerOf(EmotionFacesTrial trial) => trial.answerOptionId;

  /// Card state of [option] for [props] (hint ladder of the README, as
  /// ENG.ODD_ONE_OUT).
  static AnswerCardState cardState(PlayAreaProps props, ChoiceOption option) {
    final trial = props.trial as EmotionFacesTrial;
    final isAnswer = option.optionId == trial.answerOptionId;
    final phase = props.phase;
    if (isAnswer && phase == RunnerPhase.feedbackCorrect) {
      return AnswerCardState.correct;
    }
    if (isAnswer && phase == RunnerPhase.modelling) {
      return AnswerCardState.modelled;
    }
    if (!isAnswer &&
        phase == RunnerPhase.feedbackTryAgain &&
        option.optionId == props.wrongOptionId) {
      return AnswerCardState.tryAgain;
    }
    if (!isAnswer) {
      final index = trial.distractors.indexWhere(
        (d) => d.optionId == option.optionId,
      );
      final level = props.hintLevel;
      if (level >= 3 && index == 0) return AnswerCardState.hidden;
      if (level >= 3 && index == 1) return AnswerCardState.dimmed;
      if (level >= 2 && index == 0) return AnswerCardState.dimmed;
      if (phase == RunnerPhase.modelling) return AnswerCardState.dimmed;
    }
    return AnswerCardState.normal;
  }

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      EmotionFacesPlayArea(props: props);
}

/// The emotion word on top and the row of faces below. Cards use the
/// sizing of [OddOneOutPlayArea] (never below 64 dp); the word chip takes
/// a share of the height and gives way first, so it never pushes the
/// cards under 64 dp.
class EmotionFacesPlayArea extends StatelessWidget {
  const EmotionFacesPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Face picture size as a share of the card (inside the border).
  static const double faceShare = 0.92;

  /// Height of the word chip as a share of the play area.
  static const double chipShare = 0.26;

  /// Largest chip, as a share of the preferred card size.
  static const double chipMaxShare = 0.42;

  /// Gap between chip and cards, as a share of the chip.
  static const double chipGapShare = 0.3;

  /// Height of the word chip in [area] (0 when there is no room).
  static double chipHeightFor(Size area, double targetSize) {
    final room = (area.height - OddOneOutPlayArea.minCard) / (1 + chipGapShare);
    final wanted = min(area.height * chipShare, targetSize * chipMaxShare);
    return max(0, min(wanted, room));
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as EmotionFacesTrial;
    final open =
        props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final chip = chipHeightFor(area, props.targetSize);
        final gap = chip * chipGapShare;
        final cardArea = Size(area.width, max(0, area.height - chip - gap));
        final size = OddOneOutPlayArea.cardSizeFor(
          cardArea,
          trial.options.length,
          props.targetSize,
        );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (chip > 0) ...[
                _WordChip(
                  text: props.strings.text(
                    EmotionFacesPreset.wordKey(trial.targetEmotion),
                    addressee: trial.addressee,
                  ),
                  height: chip,
                  maxWidth: area.width,
                ),
                SizedBox(height: gap),
              ],
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < trial.options.length; i++) ...[
                    if (i > 0)
                      SizedBox(width: size * OddOneOutPlayArea.gapShare),
                    _card(trial.options[i], size, open),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(ChoiceOption option, double size, bool open) {
    final item = props.content.item(option.itemId);
    return AnswerCard(
      key: Key('answerCard_${option.optionId}'),
      size: size,
      state: EmotionFacesPreset.cardState(props, option),
      semanticLabel: props.strings.text(item.labelKey),
      onTap: open ? () => props.onChoose(option.optionId) : null,
      // The card keeps a 13% inner margin and the face pictures carry
      // their own 10% padding (AR-030), so the face is drawn over the
      // card's margin to read well on a phone (user 2026-12-19: "Yes,
      // bigger faces").
      child: OverflowBox(
        maxWidth: size * faceShare,
        maxHeight: size * faceShare,
        child: ItemPicture(
          item: item,
          size: size * faceShare,
          assetRoot: props.assetRoot,
        ),
      ),
    );
  }
}

/// A calm rounded chip with the emotion word (Cairo 800, D69).
class _WordChip extends StatelessWidget {
  const _WordChip({
    required this.text,
    required this.height,
    required this.maxWidth,
  });

  final String text;
  final double height;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final outline = palette.outline;
    final style = Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontWeight: BinaaFonts.extraBold,
      fontSize: height * 0.5,
      color: palette.promptText,
    );
    return Container(
      key: const Key('emotionWord'),
      height: height,
      constraints: BoxConstraints(
        minWidth: min(height * 2.4, maxWidth),
        maxWidth: maxWidth,
      ),
      padding: EdgeInsets.symmetric(horizontal: height * 0.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.promptFill,
        borderRadius: BorderRadius.circular(height / 2),
        border: outline == null ? null : Border.all(color: outline, width: 2),
        boxShadow: [
          if (palette.promptShadow.a > 0)
            BoxShadow(
              color: palette.promptShadow,
              blurRadius: height * 0.3,
              offset: Offset(0, height * 0.06),
            ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, style: style),
      ),
    );
  }
}
