import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'odd_one_out.dart';

/// One trial of "Match sounds with pictures" with `soundType`
/// `spoken_word`: the word of the target item plays and the child taps
/// its picture among [options].
class SoundPictureTrial extends Trial {
  const SoundPictureTrial({
    required this.targetItemId,
    required this.options,
    required this.answerOptionId,
    this.optionGroups = const {},
    this.showTextLabel = false,
  });

  final String targetItemId;

  /// Answer cards in card order.
  final List<ChoiceOption> options;
  final String answerOptionId;

  /// `group` tag of each card's item, by option ID (cards without the tag
  /// are left out).
  final Map<String, String> optionGroups;

  /// The word is written next to the speaker (`showTextLabel`; off for
  /// pre-readers). With the sound off it is written anyway.
  final bool showTextLabel;

  @override
  String get itemId => targetItemId;

  /// `group` tag of the target item, if any.
  String? get targetGroup => optionGroups[answerOptionId];

  /// Cards that are not the answer, in card order.
  List<ChoiceOption> get distractors => [
    for (final o in options)
      if (o.optionId != answerOptionId) o,
  ];
}

/// ENG.SOUND_PICTURE (catalog §4.2 #6, BK-056). First sound type:
/// `spoken_word`.
class SoundPicturePreset extends EnginePreset<SoundPictureTrial> {
  const SoundPicturePreset();

  static final EngineId id = EngineId('ENG.SOUND_PICTURE');

  /// Error code when the chosen picture is of the target's group (catalog
  /// §4.2 #6), e.g. another fruit for "apple".
  static const String semanticLure = 'semantic_lure';

  /// Error code for any other wrong picture.
  static const String unrelated = 'unrelated';

  /// Sound types this version plays (catalog: environmental · spoken word
  /// · letter sound · first sound · rhyme · same/different pair).
  static const Set<String> supportedSoundTypes = {'spoken_word'};

  /// Distractor choices: `any` item of the pool, or items of the
  /// target's `group` first (`same_group`).
  static const String distractorsAny = 'any';
  static const String distractorsSameGroup = 'same_group';

  /// Content tags read from the items.
  static const String nameTag = 'name';
  static const String groupTag = 'group';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('AUD.REC'),
    SkillId('AUD.ENV'),
    SkillId('AUD.DSC'),
    SkillId('LNG.REC'),
    SkillId('LNG.VOC'),
  };

  /// `engineParams` read from the activity.
  static ({
    String soundType,
    int optionsCount,
    bool showTextLabel,
    String distractors,
  })
  params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final soundType = r.string('soundType');
    if (!supportedSoundTypes.contains(soundType)) {
      throw r.error(
        'soundType',
        'sound type "$soundType" is not supported yet; '
            'expected one of ${supportedSoundTypes.join(', ')}',
      );
    }
    final optionsCount = r.integer('optionsCount', min: 2, max: 4);
    final showTextLabel = r.boolean('showTextLabel', defaultValue: false);
    final distractors = r.optString('distractors') ?? distractorsAny;
    if (distractors != distractorsAny && distractors != distractorsSameGroup) {
      throw r.error(
        'distractors',
        'expected "$distractorsSameGroup" or "$distractorsAny"',
      );
    }
    return (
      soundType: soundType,
      optionsCount: optionsCount,
      showTextLabel: showTextLabel,
      distractors: distractors,
    );
  }

  /// The word an item stands for: its `name` tag, else its ID. Cards of a
  /// trial never share a word.
  static String wordOf(ContentItem item) => item.tags[nameTag] ?? item.itemId;

  /// Items of the activity that have a recorded word (in at least one
  /// locale).
  List<ContentItem> _pool(ActivityConfig config, ContentSet content) => [
    for (final item in content.items)
      if (item.audio.isNotEmpty && item.matches(config.contentRef.itemTags))
        item,
  ];

  /// Pool items by word, in content order.
  static Map<String, List<ContentItem>> _byWord(List<ContentItem> pool) {
    final words = <String, List<ContentItem>>{};
    for (final item in pool) {
      words.putIfAbsent(wordOf(item), () => []).add(item);
    }
    return words;
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content);
    // Every locale of the activity needs enough recorded words: a child
    // playing in English must hear English words.
    for (final locale in config.locales) {
      final words = _byWord([
        for (final item in pool)
          if (item.audio.containsKey(locale)) item,
      ]);
      if (words.length < p.optionsCount) {
        throw ActivityDataException(
          'contentRef',
          'needs items with "audio.${locale.wire}" and at least '
              'optionsCount (${p.optionsCount}) different "$nameTag" tags; '
              'found ${words.length}',
        );
      }
    }
  }

  /// The recorded words, played by [promptAudio].
  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final item in _pool(config, content))
      PromptWord(item.labelKey, itemAudio: item.audio),
  };

  @override
  List<SoundPictureTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final byWord = _byWord(_pool(config, content));
    final words = byWord.keys.toList();
    if (words.length < p.optionsCount) {
      throw ActivityDataException('contentRef', 'not enough words');
    }
    // The target is heard, so it should have a file in every locale of
    // the activity; any recorded item may be a distractor.
    bool inAllLocales(ContentItem i) =>
        config.locales.every((l) => i.audio.containsKey(l));
    final heard = [
      for (final w in words)
        if (byWord[w]!.any(inAllLocales)) w,
    ];
    final targetWords = heard.length >= 2 ? heard : words;
    final trials = <SoundPictureTrial>[];
    String? lastWord;
    int? lastIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final targets = [
        for (final w in targetWords)
          if (w != lastWord) w,
      ];
      final word = targets[random.nextInt(targets.length)];
      final full = byWord[word]!.where(inAllLocales).toList();
      final targetItems = full.isNotEmpty ? full : byWord[word]!;
      final target = targetItems[random.nextInt(targetItems.length)];

      final others = [
        for (final w in words)
          if (w != word) w,
      ]..shuffle(random);
      final group = target.tags[groupTag];
      if (p.distractors == distractorsSameGroup && group != null) {
        // Words of the same group first; the others fill up when the
        // group is too small.
        bool inGroup(String w) =>
            byWord[w]!.any((i) => i.tags[groupTag] == group);
        others.sort((a, b) {
          final ga = inGroup(a) ? 0 : 1;
          final gb = inGroup(b) ? 0 : 1;
          return ga.compareTo(gb);
        });
      }
      final distractorItems = [
        for (final w in others.take(p.optionsCount - 1))
          _pick(byWord[w]!, random, group, p.distractors),
      ];

      var answerIndex = random.nextInt(p.optionsCount);
      if (answerIndex == lastIndex) {
        answerIndex =
            (answerIndex + 1 + random.nextInt(p.optionsCount - 1)) %
            p.optionsCount;
      }
      final cards = [...distractorItems]..insert(answerIndex, target);
      final options = [
        for (var i = 0; i < cards.length; i++)
          ChoiceOption('t${t}_o$i', cards[i].itemId),
      ];
      trials.add(
        SoundPictureTrial(
          targetItemId: target.itemId,
          options: List.unmodifiable(options),
          answerOptionId: options[answerIndex].optionId,
          optionGroups: Map.unmodifiable({
            for (var i = 0; i < cards.length; i++)
              if (cards[i].tags[groupTag] != null)
                options[i].optionId: cards[i].tags[groupTag]!,
          }),
          showTextLabel: p.showTextLabel,
        ),
      );
      lastWord = word;
      lastIndex = answerIndex;
    }
    return trials;
  }

  /// One item of a distractor word (of the target's group when asked).
  static ContentItem _pick(
    List<ContentItem> items,
    Random random,
    String? group,
    String distractors,
  ) {
    final same = [
      for (final i in items)
        if (distractors == distractorsSameGroup && i.tags[groupTag] == group) i,
    ];
    final from = same.isNotEmpty ? same : items;
    return from[random.nextInt(from.length)];
  }

  /// Item of the card [optionId]; null for an unknown option.
  static String? chosenItemId(SoundPictureTrial trial, String optionId) {
    for (final o in trial.options) {
      if (o.optionId == optionId) return o.itemId;
    }
    return null;
  }

  @override
  TrialResponse evaluate(SoundPictureTrial trial, String optionId) {
    if (optionId == trial.answerOptionId) return const TrialResponse.correct();
    final group = trial.optionGroups[optionId];
    return TrialResponse.incorrect(
      group != null && group == trial.targetGroup ? semanticLure : unrelated,
      errorDetail: chosenItemId(trial, optionId),
    );
  }

  @override
  String answerOf(SoundPictureTrial trial) => trial.answerOptionId;

  @override
  String? promptAudio(
    SoundPictureTrial trial,
    ContentSet content,
    ContentLocale locale,
  ) => content.item(trial.targetItemId).audio[locale];

  /// Card state of [option] for [props] (hint ladder of the README, as
  /// ENG.EMOTION_FACES).
  static AnswerCardState cardState(PlayAreaProps props, ChoiceOption option) {
    final trial = props.trial as SoundPictureTrial;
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
      SoundPicturePlayArea(props: props);
}

/// The "listen" button on top and the row of pictures below; on a short
/// play area (a phone in landscape) the button stands on the start side
/// of the row instead, whichever gives bigger cards. Cards use the sizing
/// of [OddOneOutPlayArea] and, like the button, never go below 64 dp.
class SoundPicturePlayArea extends StatelessWidget {
  const SoundPicturePlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest "listen" button (child target, CLAUDE.md §9).
  static const double minChip = 64;

  /// Height of the button as a share of the play area.
  static const double chipShare = 0.26;

  /// Largest button, as a share of the preferred card size.
  static const double chipMaxShare = 0.42;

  /// Gap between button and cards, as a share of the button.
  static const double chipGapShare = 0.3;

  /// Width of the button with the word beside the cards, as a share of
  /// its height (on top it may be as wide as the play area).
  static const double wordChipWidthShare = 3.4;

  /// Largest share of the play-area width the button takes beside the
  /// cards.
  static const double besideMaxShare = 0.4;

  /// Height of the button in [area].
  static double chipHeightFor(Size area, double targetSize) =>
      max(minChip, min(area.height * chipShare, targetSize * chipMaxShare));

  /// Width the button takes beside the cards.
  static double besideWidthFor(Size area, double chip, {required bool word}) =>
      word ? min(chip * wordChipWidthShare, area.width * besideMaxShare) : chip;

  /// Layout of [area]: button on top (`stacked`) or beside the cards, the
  /// button height and the card size.
  static ({bool stacked, double chip, double card}) layoutFor(
    Size area,
    int count,
    double targetSize, {
    required bool word,
  }) {
    final chip = chipHeightFor(area, targetSize);
    final gap = chip * chipGapShare;
    final roomBelow = area.height - chip - gap;
    final stacked = roomBelow >= OddOneOutPlayArea.minCard
        ? OddOneOutPlayArea.cardSizeFor(
            Size(area.width, roomBelow),
            count,
            targetSize,
          )
        : 0.0;
    final width = besideWidthFor(area, chip, word: word);
    final beside = OddOneOutPlayArea.cardSizeFor(
      Size(max(0, area.width - width - gap), area.height),
      count,
      targetSize,
    );
    return stacked >= beside
        ? (stacked: true, chip: chip, card: stacked)
        : (stacked: false, chip: chip, card: beside);
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as SoundPictureTrial;
    final target = props.content.item(trial.targetItemId);
    final word = props.strings.text(target.labelKey);
    final showWord = trial.showTextLabel || !props.soundOn;
    final open =
        props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final l = layoutFor(
          area,
          trial.options.length,
          props.targetSize,
          word: showWord,
        );
        final gap = l.chip * chipGapShare;
        final chip = _SoundChip(
          word: word,
          showWord: showWord,
          soundOn: props.soundOn,
          height: l.chip,
          maxWidth: l.stacked
              ? area.width
              : besideWidthFor(area, l.chip, word: showWord),
          onTap: props.onReplayPrompt,
        );
        final cards = [
          for (var i = 0; i < trial.options.length; i++) ...[
            if (i > 0) SizedBox(width: l.card * OddOneOutPlayArea.gapShare),
            _card(trial.options[i], l.card, open),
          ],
        ];
        return Center(
          child: l.stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    chip,
                    SizedBox(height: gap),
                    Row(mainAxisSize: MainAxisSize.min, children: cards),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    chip,
                    SizedBox(width: gap),
                    ...cards,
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
      state: SoundPicturePreset.cardState(props, option),
      semanticLabel: props.strings.text(item.labelKey),
      onTap: open ? () => props.onChoose(option.optionId) : null,
      child: ItemPicture(item: item, size: size, assetRoot: props.assetRoot),
    );
  }
}

/// The round "listen" button (a speaker, as the replay button of the
/// prompt): a tap plays the word again. With the word shown it becomes a
/// pill with the speaker and the word (Cairo 800, D69). With the sound
/// off the speaker is muted and the word is written, so the adult sees
/// why nothing plays and can say the word.
class _SoundChip extends StatelessWidget {
  const _SoundChip({
    required this.word,
    required this.showWord,
    required this.soundOn,
    required this.height,
    required this.maxWidth,
    required this.onTap,
  });

  final String word;
  final bool showWord;
  final bool soundOn;
  final double height;
  final double maxWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final outline = palette.outline;
    final shadow = [
      if (palette.promptShadow.a > 0)
        BoxShadow(
          color: palette.promptShadow,
          blurRadius: height * 0.3,
          offset: Offset(0, height * 0.06),
        ),
    ];
    Widget speaker(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.speakerTop, palette.speakerBottom],
        ),
        border: Border.all(
          color: outline ?? palette.promptFill,
          width: max(2, size * 0.06),
        ),
        boxShadow: showWord ? null : shadow,
      ),
      child: Icon(
        soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        key: Key(soundOn ? 'soundPromptOn' : 'soundPromptOff'),
        color: palette.speakerIcon,
        size: size * 0.54,
        // A speaker faces the reading direction.
        textDirection: Directionality.of(context),
      ),
    );
    final Widget body;
    if (!showWord) {
      body = speaker(height);
    } else {
      final style = Theme.of(context).textTheme.headlineSmall!.copyWith(
        fontWeight: BinaaFonts.extraBold,
        fontSize: height * 0.42,
        color: palette.promptText,
      );
      final inner = height * 0.8;
      body = Container(
        height: height,
        constraints: BoxConstraints(
          minWidth: min(height * 2.4, maxWidth),
          maxWidth: maxWidth,
        ),
        padding: EdgeInsetsDirectional.only(
          start: (height - inner) / 2,
          end: height * 0.4,
        ),
        decoration: BoxDecoration(
          color: palette.promptFill,
          borderRadius: BorderRadius.circular(height / 2),
          border: outline == null ? null : Border.all(color: outline, width: 2),
          boxShadow: shadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            speaker(inner),
            SizedBox(width: height * 0.2),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  word,
                  key: const Key('soundPromptWord'),
                  maxLines: 1,
                  style: style,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: word,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('soundPrompt'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: body,
      ),
    );
  }
}
