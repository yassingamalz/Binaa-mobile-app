/// The shared "prompt + answer cards" play area (catalog §5.2: item
/// picker, responsive play-area grid): one optional question chip, an
/// optional stimulus panel (what the child looks at) and a row of answer
/// cards. Presets of the Choice family and the answer steps of other
/// families (Recall, Story, gap drafts) plan a [ChoiceBoardTrial] and draw
/// it with [ChoiceBoard], so the hint ladder, the feedback states, the
/// minimum target size and motor access behave the same everywhere.
library;

import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../content_set.dart';
import '../engine.dart';
import '../runner.dart';
import 'answer_card.dart';
import 'item_picture.dart';

/// What a card or the stimulus panel shows.
sealed class ChoiceFace {
  const ChoiceFace();
}

/// One content item, drawn at [scale] of the card (size comparisons).
class ItemFace extends ChoiceFace {
  const ItemFace(this.itemId, {this.scale = 1});

  final String itemId;

  /// Share of the card the picture fills, 0.2–1.
  final double scale;
}

/// [count] copies of one item in a tidy group (quantities, counting).
class GroupFace extends ChoiceFace {
  const GroupFace(this.itemId, this.count, {this.scattered = false});

  final String itemId;
  final int count;

  /// Scattered instead of in rows (a harder count, catalog §4.2 #25).
  final bool scattered;
}

/// A number, in the child's numeral style (D16).
class NumeralFace extends ChoiceFace {
  const NumeralFace(this.value);

  final int value;
}

/// A text of the content strings (key), e.g. a word card.
class TextFace extends ChoiceFace {
  const TextFace(this.textKey);

  final String textKey;
}

/// One quarter of an item's picture ([part] 0–3: top start, top end,
/// bottom start, bottom end, in picture coordinates: pictures are never
/// mirrored, catalog §2.8).
class PartFace extends ChoiceFace {
  const PartFace(this.itemId, this.part);

  final String itemId;
  final int part;
}

/// An item's picture with quarter [part] missing (dashed gap).
class HoleFace extends ChoiceFace {
  const HoleFace(this.itemId, this.part);

  final String itemId;
  final int part;
}

/// An icon card (e.g. "not this one").
class IconFace extends ChoiceFace {
  const IconFace(this.icon);

  final IconData icon;
}

/// A covered place (recall: something was here).
class CoveredFace extends ChoiceFace {
  const CoveredFace();
}

/// One answer card.
class ChoiceCard {
  const ChoiceCard(this.optionId, this.face, {this.labelKey});

  final String optionId;
  final ChoiceFace face;

  /// Content-string key read by screen readers; the item's name when
  /// null.
  final String? labelKey;
}

/// A trial drawn by [ChoiceBoard].
class ChoiceBoardTrial extends Trial {
  ChoiceBoardTrial({
    required this.itemId,
    required this.options,
    required this.answerOptionId,
    Set<String>? acceptedOptionIds,
    this.stimulus = const [],
    this.promptKey,
    this.promptAddressee,
    this.promptColor,
    this.errorTypes = const {},
    this.errorDetails = const {},
    required this.defaultErrorType,
  }) : acceptedOptionIds = acceptedOptionIds ?? {answerOptionId};

  @override
  final String itemId;

  /// Answer cards in card order (reading order).
  final List<ChoiceCard> options;

  /// The card the engine shows when it models the answer.
  final String answerOptionId;

  /// Every card counted as right (several when the activity allows more
  /// than one fitting answer, e.g. social choice).
  final Set<String> acceptedOptionIds;

  /// What the child looks at above the cards (may be empty).
  final List<ChoiceFace> stimulus;

  /// Question of this trial (content-string key), e.g. "Which one is
  /// bigger?"; null = only the activity instruction.
  final String? promptKey;

  /// Addressee of [promptKey] when it is not the child (e.g. a story
  /// character); the child's when null.
  final Addressee? promptAddressee;

  /// Content colour name shown as a patch beside the question (U01, "find
  /// this colour"); null = no patch.
  final String? promptColor;

  /// Error code per wrong card; [defaultErrorType] otherwise.
  final Map<String, String> errorTypes;

  /// Content detail per wrong card (`errorDetail`).
  final Map<String, String> errorDetails;
  final String defaultErrorType;

  /// Wrong cards, in card order (the hint ladder fades them in order).
  List<ChoiceCard> get distractors => [
    for (final o in options)
      if (!acceptedOptionIds.contains(o.optionId)) o,
  ];

  /// Judges the card [optionId].
  TrialResponse judge(String optionId) {
    if (acceptedOptionIds.contains(optionId)) {
      return const TrialResponse.correct();
    }
    return TrialResponse.incorrect(
      errorTypes[optionId] ?? defaultErrorType,
      errorDetail: errorDetails[optionId],
    );
  }
}

/// Draws a [ChoiceBoardTrial]: question chip, stimulus panel, cards.
class ChoiceBoard extends StatelessWidget {
  const ChoiceBoard({super.key, required this.props, this.cardsEnabled = true});

  final PlayAreaProps props;

  /// False while a preset shows something first (e.g. recall study).
  final bool cardsEnabled;

  /// Smallest card (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between cards, as a share of the card.
  static const double gapShare = 0.12;

  /// Card state of [card] for [props] (hint ladder §2.7: level 2 fades the
  /// first wrong card, level 3 removes it and fades the second, level 4
  /// shows the answer and fades the others).
  static AnswerCardState cardState(PlayAreaProps props, ChoiceCard card) {
    final trial = props.trial as ChoiceBoardTrial;
    final right = trial.acceptedOptionIds.contains(card.optionId);
    final phase = props.phase;
    final isModel = card.optionId == trial.answerOptionId;
    if (right && phase == RunnerPhase.feedbackCorrect) {
      return AnswerCardState.correct;
    }
    if (isModel && phase == RunnerPhase.modelling) {
      return AnswerCardState.modelled;
    }
    if (!right &&
        phase == RunnerPhase.feedbackTryAgain &&
        card.optionId == props.wrongOptionId) {
      return AnswerCardState.tryAgain;
    }
    if (!right) {
      final index = trial.distractors.indexWhere(
        (d) => d.optionId == card.optionId,
      );
      final level = props.hintLevel;
      if (level >= 3 && index == 0) return AnswerCardState.hidden;
      if (level >= 3 && index == 1) return AnswerCardState.dimmed;
      if (level >= 2 && index == 0) return AnswerCardState.dimmed;
      if (phase == RunnerPhase.modelling) return AnswerCardState.dimmed;
    }
    return AnswerCardState.normal;
  }

  /// Card size and rows for [count] cards in [area].
  static ({double size, int rows}) cardLayout(
    Size area,
    int count,
    double target,
  ) {
    double fit(int rows) {
      final perRow = (count / rows).ceil();
      final byWidth = area.width / (perRow + (perRow - 1) * gapShare);
      final byHeight = area.height / (rows + (rows - 1) * gapShare);
      return min(target, min(byWidth, byHeight));
    }

    final one = fit(1);
    final two = count >= 4 ? fit(2) : 0.0;
    return two > one * 1.15
        ? (size: max(minCard, two), rows: 2)
        : (size: max(minCard, one), rows: 1);
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as ChoiceBoardTrial;
    final open =
        cardsEnabled &&
        (props.phase == RunnerPhase.play ||
            props.phase == RunnerPhase.modelling);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final hasPrompt =
            trial.promptKey != null && props.strings.has(trial.promptKey!);
        final hasStimulus = trial.stimulus.isNotEmpty;
        var chip = hasPrompt
            ? min(area.height * 0.2, props.targetSize * 0.42)
            : 0.0;
        final gap = max(6.0, props.targetSize * 0.12);
        var rest = area.height - (hasPrompt ? chip + gap : 0);
        var stimulus = 0.0;
        if (hasStimulus) {
          stimulus = min(rest * 0.48, props.targetSize * 1.25);
          if (rest - stimulus - gap < minCard) {
            stimulus = max(0, rest - gap - minCard);
          }
          rest -= stimulus + gap;
        }
        if (rest < minCard && hasPrompt) {
          chip = max(0, chip - (minCard - rest));
          rest = minCard;
        }
        final layout = cardLayout(
          Size(area.width, max(minCard, rest)),
          trial.options.length,
          props.targetSize,
        );
        final perRow = (trial.options.length / layout.rows).ceil();
        final rows = <Widget>[];
        for (var r = 0; r < layout.rows; r++) {
          final cards = trial.options.skip(r * perRow).take(perRow).toList();
          if (r > 0) rows.add(SizedBox(height: layout.size * gapShare));
          rows.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) SizedBox(width: layout.size * gapShare),
                  _card(context, cards[i], layout.size, open),
                ],
              ],
            ),
          );
        }
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasPrompt && chip > 0) ...[
                PromptChip(
                  key: const Key('choicePrompt'),
                  text: props.strings.text(
                    trial.promptKey!,
                    addressee: trial.promptAddressee ?? props.addressee,
                  ),
                  height: chip,
                  maxWidth: area.width,
                  swatch: trial.promptColor == null
                      ? null
                      : BinaaPlayPalette.of(BinaaTokens.of(context))
                            .itemColor(trial.promptColor!),
                ),
                SizedBox(height: gap),
              ],
              if (hasStimulus && stimulus > 0) ...[
                StimulusPanel(
                  key: const Key('choiceStimulus'),
                  props: props,
                  faces: trial.stimulus,
                  height: stimulus,
                  maxWidth: area.width,
                ),
                SizedBox(height: gap),
              ],
              ...rows,
            ],
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, ChoiceCard card, double size, bool open) {
    return AnswerCard(
      key: Key('answerCard_${card.optionId}'),
      size: size,
      state: cardState(props, card),
      semanticLabel: faceLabel(props, card.face, labelKey: card.labelKey),
      onTap: open ? () => props.onChoose(card.optionId) : null,
      child: FaceView(face: card.face, size: size * 0.74, props: props),
    );
  }
}

/// Screen-reader name of [face].
String faceLabel(PlayAreaProps props, ChoiceFace face, {String? labelKey}) {
  final s = props.strings;
  if (labelKey != null && s.has(labelKey)) {
    return s.text(labelKey, addressee: props.addressee);
  }
  String item(String id) {
    final key = props.content.item(id).labelKey;
    return s.has(key) ? s.text(key) : id;
  }

  return switch (face) {
    ItemFace(:final itemId) => item(itemId),
    GroupFace(:final itemId, :final count) =>
      '${formatNumeral(count, eastern: props.easternNumerals)} × ${item(itemId)}',
    NumeralFace(:final value) => formatNumeral(
      value,
      eastern: props.easternNumerals,
    ),
    TextFace(:final textKey) =>
      s.has(textKey) ? s.text(textKey, addressee: props.addressee) : textKey,
    PartFace(:final itemId) => item(itemId),
    HoleFace(:final itemId) => item(itemId),
    IconFace() => '',
    CoveredFace() => '',
  };
}

/// Draws one [ChoiceFace] in a square of [size].
class FaceView extends StatelessWidget {
  const FaceView({
    super.key,
    required this.face,
    required this.size,
    required this.props,
  });

  final ChoiceFace face;
  final double size;
  final PlayAreaProps props;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    Widget picture(String id, double s) => ItemPicture(
      item: props.content.item(id),
      size: s,
      assetRoot: props.assetRoot,
    );
    final f = face;
    final Widget child = switch (f) {
      ItemFace() => Center(
        child: picture(f.itemId, size * f.scale.clamp(0.2, 1.0)),
      ),
      GroupFace() => _Group(
        count: f.count,
        scattered: f.scattered,
        size: size,
        builder: (s) => picture(f.itemId, s),
      ),
      NumeralFace() => FittedBox(
        child: Text(
          formatNumeral(f.value, eastern: props.easternNumerals),
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            fontWeight: BinaaFonts.extraBold,
            color: palette.promptText,
          ),
        ),
      ),
      TextFace() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            props.strings.has(f.textKey)
                ? props.strings.text(f.textKey, addressee: props.addressee)
                : f.textKey,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: BinaaFonts.extraBold,
              fontSize: max(BinaaTypeScale.bodyMedium, size * 0.2),
              color: palette.promptText,
            ),
          ),
        ),
      ),
      PartFace() => ClipRect(
        child: Align(
          alignment: _partAlignment(f.part),
          widthFactor: 0.5,
          heightFactor: 0.5,
          child: picture(f.itemId, size * 2),
        ),
      ),
      HoleFace() => Stack(
        children: [
          picture(f.itemId, size),
          Align(
            alignment: _partAlignment(f.part),
            child: Container(
              key: const Key('choiceHole'),
              width: size / 2,
              height: size / 2,
              decoration: BoxDecoration(
                color: palette.cardFill,
                borderRadius: BorderRadius.circular(size * 0.06),
                border: Border.all(
                  color: palette.outline ?? palette.cardBorder,
                  width: max(2, size * 0.02),
                ),
              ),
              child: Icon(
                Icons.help_outline_rounded,
                color: palette.cardBorder,
                size: size * 0.22,
              ),
            ),
          ),
        ],
      ),
      IconFace() => Icon(
        f.icon,
        size: size * 0.7,
        color: palette.promptText,
        // An icon that points follows the reading direction.
        textDirection: Directionality.of(context),
      ),
      CoveredFace() => Container(
        key: const Key('choiceCovered'),
        decoration: BoxDecoration(
          color: tokens.surfaceTint,
          borderRadius: BorderRadius.circular(size * 0.14),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.question_mark_rounded,
          size: size * 0.5,
          color: tokens.primary,
        ),
      ),
    };
    return SizedBox.square(dimension: size, child: child);
  }

  static Alignment _partAlignment(int part) => switch (part) {
    0 => Alignment.topLeft,
    1 => Alignment.topRight,
    2 => Alignment.bottomLeft,
    _ => Alignment.bottomRight,
  };
}

class _Group extends StatelessWidget {
  const _Group({
    required this.count,
    required this.scattered,
    required this.size,
    required this.builder,
  });

  final int count;
  final bool scattered;
  final double size;
  final Widget Function(double size) builder;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final columns = count <= 3 ? count : (count <= 4 ? 2 : 3);
    final rows = (count / columns).ceil();
    final cell = size / max(columns, rows);
    final pic = cell * 0.86;
    final children = <Widget>[];
    for (var i = 0; i < count; i++) {
      final r = i ~/ columns;
      final c = i % columns;
      var dx = (c + 0.5) * cell + (size - columns * cell) / 2 - pic / 2;
      var dy = (r + 0.5) * cell + (size - rows * cell) / 2 - pic / 2;
      if (scattered) {
        // A fixed jitter per index: the same group always looks the same.
        dx += sin(i * 12.9898) * cell * 0.12;
        dy += cos(i * 78.233) * cell * 0.12;
      }
      children.add(
        // Content pictures keep picture coordinates in RTL (catalog §2.8);
        // a count line still starts at the start edge via the Row of the
        // stimulus panel.
        Positioned(left: dx, top: dy, child: builder(pic)),
      );
    }
    return Stack(children: children);
  }
}

/// The soft panel with what the child looks at (not tappable).
class StimulusPanel extends StatelessWidget {
  const StimulusPanel({
    super.key,
    required this.props,
    required this.faces,
    required this.height,
    required this.maxWidth,
  });

  final PlayAreaProps props;
  final List<ChoiceFace> faces;
  final double height;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final pad = height * 0.08;
    // The border sits inside the box too, next to the padding.
    final border = palette.outline == null ? 1.5 : 2.0;
    final inset = pad + border;
    final inner = height - 2 * inset;
    final gap = inner * 0.12;
    final face = min(
      inner,
      (maxWidth - 2 * inset - (faces.length - 1) * gap) / faces.length,
    );
    return Semantics(
      label: [for (final f in faces) faceLabel(props, f)].join(', '),
      excludeSemantics: true,
      child: Container(
        height: height,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: palette.promptFill,
          borderRadius: BorderRadius.circular(height * 0.16),
          border: Border.all(
            color: palette.outline ?? palette.cardBorder,
            width: border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < faces.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              FaceView(face: faces[i], size: max(0, face), props: props),
            ],
          ],
        ),
      ),
    );
  }
}

/// A calm rounded chip with a short question (Cairo 800, D69).
class PromptChip extends StatelessWidget {
  const PromptChip({
    super.key,
    required this.text,
    required this.height,
    required this.maxWidth,
    this.swatch,
  });

  final String text;
  final double height;
  final double maxWidth;

  /// Colour shown as a round patch before [text] (U01: a colour question
  /// for children who do not read); null = text only.
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final outline = palette.outline;
    final style = Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontWeight: BinaaFonts.extraBold,
      fontSize: height * 0.48,
      color: palette.promptText,
    );
    return Container(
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
        child: swatch == null
            ? Text(text, maxLines: 1, style: style)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    key: const Key('promptSwatch'),
                    width: height * 0.72,
                    height: height * 0.72,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: outline == null
                          ? null
                          : Border.all(color: outline, width: 2),
                    ),
                  ),
                  SizedBox(width: height * 0.24),
                  Text(text, maxLines: 1, style: style),
                ],
              ),
      ),
    );
  }
}

/// A preset whose trials are [ChoiceBoardTrial]s drawn by [ChoiceBoard]:
/// subclasses only read their parameters and plan the trials.
abstract class ChoiceBoardPreset extends EnginePreset<ChoiceBoardTrial> {
  const ChoiceBoardPreset();

  @override
  TrialResponse evaluate(ChoiceBoardTrial trial, String optionId) =>
      trial.judge(optionId);

  @override
  String answerOf(ChoiceBoardTrial trial) => trial.answerOptionId;

  /// The question, then the answers that are only words, in card order.
  @override
  List<PromptWord> promptWords(ChoiceBoardTrial trial) => [
    if (trial.promptKey case final key?)
      PromptWord(key, addressee: trial.promptAddressee),
    for (final o in trial.options)
      if (o.face case final TextFace face) PromptWord(face.textKey),
  ];

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      ChoiceBoard(props: props);
}
