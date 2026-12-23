import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One option card of a pairing trial.
class PairOption {
  const PairOption(this.optionId, this.itemId);

  final String optionId;
  final String itemId;
}

/// One trial of "Match identical objects": a target item and several
/// options, exactly one of which is the same item.
class MatchIdenticalTrial extends Trial {
  const MatchIdenticalTrial({
    required this.targetItemId,
    required this.options,
    required this.matchOptionId,
  });

  /// The item shown in the target card.
  final String targetItemId;

  /// The option cards, in card order (reading order of the locale).
  final List<PairOption> options;

  /// The option that shows the same item as the target.
  final String matchOptionId;

  @override
  String get itemId => targetItemId;

  /// Options that do not match, in card order.
  List<PairOption> get distractors => [
    for (final o in options)
      if (o.optionId != matchOptionId) o,
  ];
}

/// ENG.MATCH_IDENTICAL (catalog §4.2 #4, BK-057).
class MatchIdenticalPreset extends EnginePreset<MatchIdenticalTrial> {
  const MatchIdenticalPreset();

  static final EngineId id = EngineId('ENG.MATCH_IDENTICAL');

  /// Error code when an option that is not the same is chosen.
  static const String choseDistractor = 'chose_distractor';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F2_PAIRING';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.MAS'), SkillId('VIS.DSC')};

  /// `engineParams` read from the activity: the number of option cards
  /// (the match included) and the content tag the distractors differ in.
  static ({int itemsPerTrial, String basis}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    return (
      itemsPerTrial: r.integer('itemsPerTrial', min: 2, max: 6),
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
    if (pool.length < p.itemsPerTrial) {
      throw ActivityDataException(
        'engineParams.itemsPerTrial',
        'needs ${p.itemsPerTrial} different items, the content has '
            '${pool.length}',
      );
    }
  }

  @override
  List<MatchIdenticalTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.basis);
    final trials = <MatchIdenticalTrial>[];
    String? lastTarget;
    int? lastMatchIndex;
    for (var t = 0; t < config.questionCount; t++) {
      final targets = [
        for (final i in pool)
          if (i.itemId != lastTarget &&
              pool.any((o) => o.tags[p.basis] != i.tags[p.basis]))
            i,
      ];
      final target = targets[random.nextInt(targets.length)];
      final distractors = _distractors(
        pool,
        target,
        p.basis,
        p.itemsPerTrial - 1,
        random,
      );
      var matchIndex = random.nextInt(p.itemsPerTrial);
      if (matchIndex == lastMatchIndex) {
        matchIndex =
            (matchIndex + 1 + random.nextInt(p.itemsPerTrial - 1)) %
            p.itemsPerTrial;
      }
      final itemIds = [...distractors.map((d) => d.itemId)]
        ..insert(matchIndex, target.itemId);
      final options = [
        for (var i = 0; i < itemIds.length; i++)
          PairOption('t${t}_o$i', itemIds[i]),
      ];
      trials.add(
        MatchIdenticalTrial(
          targetItemId: target.itemId,
          options: List.unmodifiable(options),
          matchOptionId: options[matchIndex].optionId,
        ),
      );
      lastTarget = target.itemId;
      lastMatchIndex = matchIndex;
    }
    return trials;
  }

  /// [count] different distractors for [target]. First choice: items that
  /// differ from the target only in the basis tag (same colour, other
  /// shape), so the child compares that feature; then any item that
  /// differs in the basis; then any other item.
  static List<ContentItem> _distractors(
    List<ContentItem> pool,
    ContentItem target,
    String basis,
    int count,
    Random random,
  ) {
    final others = [
      for (final i in pool)
        if (i.itemId != target.itemId) i,
    ];
    List<ContentItem> shuffled(Iterable<ContentItem> items) =>
        items.toList()..shuffle(random);
    final differsInBasis = [
      for (final i in others)
        if (i.tags[basis] != target.tags[basis]) i,
    ];
    final close = shuffled(
      differsInBasis.where((i) => _sameExcept(i.tags, target.tags, basis)),
    );
    final picked = <ContentItem>[...close.take(count)];
    for (final group in [differsInBasis, others]) {
      for (final i in shuffled(group)) {
        if (picked.length >= count) break;
        if (!picked.contains(i)) picked.add(i);
      }
    }
    return picked..shuffle(random);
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
  TrialResponse evaluate(MatchIdenticalTrial trial, String optionId) =>
      optionId == trial.matchOptionId
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect(choseDistractor);

  @override
  String answerOf(MatchIdenticalTrial trial) => trial.matchOptionId;

  /// Card state of [option] for [props] (hint ladder of the README).
  static AnswerCardState cardState(PlayAreaProps props, PairOption option) {
    final trial = props.trial as MatchIdenticalTrial;
    final isMatch = option.optionId == trial.matchOptionId;
    final phase = props.phase;
    if (isMatch && phase == RunnerPhase.feedbackCorrect) {
      return AnswerCardState.correct;
    }
    if (isMatch && phase == RunnerPhase.modelling) {
      return AnswerCardState.modelled;
    }
    if (!isMatch &&
        phase == RunnerPhase.feedbackTryAgain &&
        option.optionId == props.wrongOptionId) {
      return AnswerCardState.tryAgain;
    }
    if (!isMatch) {
      final distractors = trial.distractors;
      final index = distractors.indexWhere(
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
      MatchIdenticalPlayArea(props: props);
}

/// Where the target card sits.
enum MatchLayout {
  /// Target at the start edge, the options in two rows beside it (many
  /// options in a low area).
  grid,

  /// Target at the start edge (right in Arabic), options after it.
  row,

  /// Target on top, options in a row below (narrow, tall areas).
  column,
}

/// The target card and the option cards. The child taps the option that
/// is the same as the target, or drags the target onto it; tapping the
/// target first only highlights it (tap–tap). Cards keep their preferred
/// size, shrink only to fit, and never go below 64 dp.
class MatchIdenticalPlayArea extends StatefulWidget {
  const MatchIdenticalPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest card (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between option cards, as a share of the card.
  static const double gapShare = 0.12;

  /// Gap between the target and the options, as a share of the card.
  static const double targetGapShare = 0.45;

  /// Card size and layout for [count] options in [area]: the layout that
  /// gives the larger cards, at most [target], at least [minCard].
  static ({double size, MatchLayout layout}) layoutFor(
    Size area,
    int count,
    double target,
  ) {
    final optionsRow = count + (count - 1) * gapShare;
    final rowSize = min(
      target,
      min(area.width / (optionsRow + 1 + targetGapShare), area.height),
    );
    final columnSize = min(
      target,
      min(area.width / optionsRow, area.height / (2 + targetGapShare)),
    );
    final layout = columnSize > rowSize ? MatchLayout.column : MatchLayout.row;
    final line = max(rowSize, columnSize);
    // Many cards in a low area (a phone in landscape): two rows beside the
    // target, when that makes them clearly larger (BK-149, C85).
    if (count > 3 && area.width > area.height * 1.3) {
      final perRow = (count / 2).ceil();
      final grid = min(
        target,
        min(
          area.width / (perRow + (perRow - 1) * gapShare + 1 + targetGapShare),
          area.height / (2 + gapShare),
        ),
      );
      if (grid >= minCard && grid > line * 1.1) {
        return (size: grid, layout: MatchLayout.grid);
      }
    }
    return (size: max(minCard, line), layout: layout);
  }

  @override
  State<MatchIdenticalPlayArea> createState() => _MatchIdenticalPlayAreaState();
}

class _MatchIdenticalPlayAreaState extends State<MatchIdenticalPlayArea> {
  /// The target was tapped (tap–tap: first the target, then an option).
  bool _targetSelected = false;

  PlayAreaProps get props => widget.props;

  bool get _open =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  @override
  void didUpdateWidget(MatchIdenticalPlayArea old) {
    super.didUpdateWidget(old);
    if (old.props.trial != props.trial || !_open) _targetSelected = false;
  }

  void _choose(String optionId) {
    if (!_open) return;
    setState(() => _targetSelected = false);
    props.onChoose(optionId);
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as MatchIdenticalTrial;
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = trial.options.length;
        final fit = MatchIdenticalPlayArea.layoutFor(
          constraints.biggest,
          n,
          props.targetSize,
        );
        final size = fit.size;
        final target = _target(trial, size);
        final targetGap = size * MatchIdenticalPlayArea.targetGapShare;
        // Shrink the gaps (never the cards) when the cards are at their
        // minimum size and the row is tight.
        final rowWidth = fit.layout == MatchLayout.row
            ? constraints.maxWidth - size - targetGap
            : constraints.maxWidth;
        final gap = n < 2
            ? 0.0
            : min(
                size * MatchIdenticalPlayArea.gapShare,
                max(0.0, (rowWidth - n * size) / (n - 1)),
              );
        Widget line(int from, int to, double gap) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = from; i < to; i++) ...[
              if (i > from) SizedBox(width: gap),
              _option(trial.options[i], size),
            ],
          ],
        );
        final Widget options;
        if (fit.layout == MatchLayout.grid) {
          final space = size * MatchIdenticalPlayArea.gapShare;
          final half = (n / 2).ceil();
          options = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              line(0, half, space),
              SizedBox(height: space),
              line(half, n, space),
            ],
          );
        } else {
          options = line(0, n, gap);
        }
        return Center(
          child: fit.layout != MatchLayout.column
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    target,
                    SizedBox(width: targetGap),
                    options,
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    target,
                    SizedBox(height: targetGap),
                    options,
                  ],
                ),
        );
      },
    );
  }

  Widget _target(MatchIdenticalTrial trial, double size) {
    final item = props.content.item(trial.targetItemId);
    final open = _open;
    final card = MatchTargetCard(
      size: size,
      selected: _targetSelected,
      child: ItemPicture(item: item, size: size, assetRoot: props.assetRoot),
    );
    return Semantics(
      key: const Key('matchTarget'),
      button: open,
      enabled: open,
      selected: _targetSelected,
      label: props.strings.text(item.labelKey),
      excludeSemantics: true,
      child: IgnorePointer(
        ignoring: !open,
        child: Draggable<String>(
          data: trial.targetItemId,
          maxSimultaneousDrags: open ? 1 : 0,
          onDragStarted: () => setState(() => _targetSelected = true),
          feedback: MatchTargetCard(
            size: size,
            selected: true,
            lifted: true,
            child: ItemPicture(
              item: item,
              size: size,
              assetRoot: props.assetRoot,
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.4, child: card),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _targetSelected = !_targetSelected),
            child: card,
          ),
        ),
      ),
    );
  }

  Widget _option(PairOption option, double size) {
    final item = props.content.item(option.itemId);
    final state = MatchIdenticalPreset.cardState(props, option);
    final accepts = _open && state != AnswerCardState.hidden;
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => accepts,
      onAcceptWithDetails: (_) => _choose(option.optionId),
      builder: (context, candidates, rejected) => AnimatedScale(
        scale: candidates.isNotEmpty ? 1.06 : 1,
        duration: BinaaMotion.short,
        child: AnswerCard(
          key: Key('answerCard_${option.optionId}'),
          size: size,
          state: state,
          semanticLabel: props.strings.text(item.labelKey),
          onTap: _open ? () => _choose(option.optionId) : null,
          child: ItemPicture(
            item: item,
            size: size,
            assetRoot: props.assetRoot,
          ),
        ),
      ),
    );
  }
}

/// The card of the item to match: framed in the brand colour so it reads
/// as "this one" and not as an answer; the focus ring when tapped or
/// lifted.
class MatchTargetCard extends StatelessWidget {
  const MatchTargetCard({
    super.key,
    required this.size,
    required this.selected,
    required this.child,
    this.lifted = false,
  });

  final double size;
  final bool selected;

  /// Drawn under the finger while dragged.
  final bool lifted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final s = size;
    return AnimatedScale(
      scale: selected && !lifted ? 1.05 : 1,
      duration: BinaaMotion.short,
      child: Container(
        key: selected ? const Key('matchTargetSelected') : null,
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: palette.cardFill,
          borderRadius: BorderRadius.circular(s * 0.17),
          border: Border.all(
            color: selected ? tokens.focus : tokens.primary,
            width: max(selected ? tokens.focusWidth : 2, s * 0.035),
          ),
          boxShadow: [
            if (palette.cardShadow.a > 0)
              BoxShadow(
                color: palette.cardShadow,
                blurRadius: s * (lifted ? 0.16 : 0.09),
                offset: Offset(0, s * (lifted ? 0.06 : 0.03)),
              ),
          ],
        ),
        alignment: Alignment.center,
        padding: EdgeInsets.all(s * 0.13),
        child: child,
      ),
    );
  }
}
