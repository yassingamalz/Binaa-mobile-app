import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One answer card of a trial.
class ChoiceOption {
  const ChoiceOption(this.optionId, this.itemId);

  final String optionId;
  final String itemId;
}

/// One trial of "Find the odd one out": the same item several times and
/// one item that differs in the activity's basis tag.
class OddOneOutTrial extends Trial {
  const OddOneOutTrial({
    required this.memberItemId,
    required this.oddItemId,
    required this.options,
    required this.oddOptionId,
  });

  final String memberItemId;
  final String oddItemId;
  final List<ChoiceOption> options;
  final String oddOptionId;

  @override
  String get itemId => oddItemId;

  /// Options that belong (not the odd one), in card order.
  List<ChoiceOption> get members => [
    for (final o in options)
      if (o.optionId != oddOptionId) o,
  ];
}

/// ENG.ODD_ONE_OUT (catalog §4.2 #2, BK-055).
class OddOneOutPreset extends EnginePreset<OddOneOutTrial> {
  const OddOneOutPreset();

  static final EngineId id = EngineId('ENG.ODD_ONE_OUT');

  /// Error code when a card that belongs is chosen (catalog §4.2 #2).
  static const String choseMember = 'chose_member';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('COG.CLS'),
    SkillId('COG.LOG'),
    SkillId('VIS.DSC'),
  };

  /// `engineParams` read from the activity.
  static ({int itemsPerTrial, String basis}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    return (
      itemsPerTrial: r.integer('itemsPerTrial', min: 3, max: 6),
      basis: r.string('basis'),
    );
  }

  List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    String basis,
  ) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags) &&
          item.tags.containsKey(basis))
        item,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content, p.basis);
    final values = {for (final i in pool) i.tags[p.basis]};
    if (values.length < 2) {
      throw ActivityDataException(
        'contentRef',
        'needs items with at least two values of tag "${p.basis}"',
      );
    }
  }

  @override
  List<OddOneOutTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.basis);
    final trials = <OddOneOutTrial>[];
    String? lastMember;
    int? lastOddIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final members = [
        for (final i in pool)
          if (i.itemId != lastMember &&
              pool.any((o) => o.tags[p.basis] != i.tags[p.basis]))
            i,
      ];
      final member = members[random.nextInt(members.length)];
      final candidates = [
        for (final i in pool)
          if (i.tags[p.basis] != member.tags[p.basis]) i,
      ];
      // Prefer an odd item that differs only in the basis, so the child
      // looks at that feature.
      final close = [
        for (final i in candidates)
          if (_sameExcept(i.tags, member.tags, p.basis)) i,
      ];
      final from = close.isNotEmpty ? close : candidates;
      final odd = from[random.nextInt(from.length)];
      var oddIndex = random.nextInt(p.itemsPerTrial);
      if (oddIndex == lastOddIndex) {
        oddIndex =
            (oddIndex + 1 + random.nextInt(p.itemsPerTrial - 1)) %
            p.itemsPerTrial;
      }
      final options = [
        for (var i = 0; i < p.itemsPerTrial; i++)
          ChoiceOption('t${t}_o$i', i == oddIndex ? odd.itemId : member.itemId),
      ];
      trials.add(
        OddOneOutTrial(
          memberItemId: member.itemId,
          oddItemId: odd.itemId,
          options: List.unmodifiable(options),
          oddOptionId: options[oddIndex].optionId,
        ),
      );
      lastMember = member.itemId;
      lastOddIndex = oddIndex;
    }
    return trials;
  }

  static bool _sameExcept(
    Map<String, String> a,
    Map<String, String> b,
    String basis,
  ) {
    final keys = {...a.keys, ...b.keys}..remove(basis);
    return keys.every((k) => a[k] == b[k]);
  }

  @override
  TrialResponse evaluate(OddOneOutTrial trial, String optionId) =>
      optionId == trial.oddOptionId
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect(choseMember);

  @override
  String answerOf(OddOneOutTrial trial) => trial.oddOptionId;

  /// Card state of [option] for [props] (hint ladder of the README).
  static AnswerCardState cardState(PlayAreaProps props, ChoiceOption option) {
    final trial = props.trial as OddOneOutTrial;
    final isOdd = option.optionId == trial.oddOptionId;
    final phase = props.phase;
    if (isOdd && phase == RunnerPhase.feedbackCorrect) {
      return AnswerCardState.correct;
    }
    if (isOdd && phase == RunnerPhase.modelling) {
      return AnswerCardState.modelled;
    }
    if (!isOdd &&
        phase == RunnerPhase.feedbackTryAgain &&
        option.optionId == props.wrongOptionId) {
      return AnswerCardState.tryAgain;
    }
    if (!isOdd) {
      final members = trial.members;
      final index = members.indexWhere((m) => m.optionId == option.optionId);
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
      OddOneOutPlayArea(props: props);
}

/// The row of answer cards. Cards keep their size on every phone (D61),
/// shrink only to fit, and never below 64 dp; in Arabic the first card
/// is on the right (catalog §2.8: order is random, so no meaning).
class OddOneOutPlayArea extends StatelessWidget {
  const OddOneOutPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest card (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between cards, as a share of the card.
  static const double gapShare = 0.12;

  static double cardSizeFor(Size area, int count, double target) {
    final byWidth = area.width / (count + (count - 1) * gapShare);
    return max(minCard, min(target, min(byWidth, area.height)));
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as OddOneOutTrial;
    final open =
        props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = cardSizeFor(
          constraints.biggest,
          trial.options.length,
          props.targetSize,
        );
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < trial.options.length; i++) ...[
                if (i > 0) SizedBox(width: size * gapShare),
                _card(trial.options[i], size, open),
              ],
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
      state: OddOneOutPreset.cardState(props, option),
      semanticLabel: props.strings.text(item.labelKey),
      onTap: open ? () => props.onChoose(option.optionId) : null,
      child: ItemPicture(item: item, size: size, assetRoot: props.assetRoot),
    );
  }
}
