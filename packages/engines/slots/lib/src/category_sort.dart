import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One bin (basket) of a trial: the option the child can choose.
class SortBin {
  const SortBin({
    required this.optionId,
    required this.value,
    required this.sampleItemId,
    this.labelKey,
  });

  /// Option ID, `t<trial>_b<bin>`.
  final String optionId;

  /// Value of the sort tag that belongs in this bin, e.g. `blue`.
  final String value;

  /// Item drawn small on the bin so the child sees its category.
  final String sampleItemId;

  /// Key of the bin's name in the content strings; null = no label.
  final String? labelKey;
}

/// One trial of "Sort objects into categories": one item to put in the
/// bin whose tag value matches it.
class CategorySortTrial extends Trial {
  const CategorySortTrial({
    required this.sortItemId,
    required this.bins,
    required this.rightOptionId,
  });

  final String sortItemId;

  /// Bins in reading order (the first is at the start edge).
  final List<SortBin> bins;
  final String rightOptionId;

  @override
  String get itemId => sortItemId;

  SortBin get rightBin => bins.firstWhere((b) => b.optionId == rightOptionId);

  /// Bins the item does not belong in, in bin order.
  List<SortBin> get wrongBins => [
    for (final b in bins)
      if (b.optionId != rightOptionId) b,
  ];
}

/// Parameters of ENG.CATEGORY_SORT (`engineParams`).
typedef CategorySortParams = ({
  String sortBy,
  List<String> bins,
  Map<String, String> binLabels,
  Map<String, String> binSamples,
});

/// ENG.CATEGORY_SORT (catalog §4.2 #7, family F3 Slots, BK-059).
class CategorySortPreset extends EnginePreset<CategorySortTrial> {
  const CategorySortPreset();

  static final EngineId id = EngineId('ENG.CATEGORY_SORT');

  /// Error code when the item is put in a bin it does not belong in
  /// (catalog §4.2 #7).
  static const String wrongBin = 'wrong_bin';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.CLS'), SkillId('VIS.MAS')};

  /// `engineParams` read from the activity (shape only; [validate] checks
  /// them against the content).
  static CategorySortParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('bins');
    if (raw.length < 2 || raw.length > 4) {
      throw r.error('bins', 'expected 2–4 bins');
    }
    final bins = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || v.trim().isEmpty) {
        throw ActivityDataException(
          '${r.path('bins')}[$i]',
          'expected a tag value',
        );
      }
      if (bins.contains(v)) {
        throw ActivityDataException('${r.path('bins')}[$i]', 'duplicate bin');
      }
      bins.add(v);
    }
    return (
      sortBy: r.string('sortBy'),
      bins: List.unmodifiable(bins),
      binLabels: Map.unmodifiable(r.stringMap('binLabels')),
      binSamples: Map.unmodifiable(r.stringMap('binSamples')),
    );
  }

  /// Items of the activity that have the sort tag.
  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    String sortBy,
  ) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags) &&
          item.tags.containsKey(sortBy))
        item,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content, p.sortBy);
    if (pool.isEmpty) {
      throw ActivityDataException(
        'engineParams.sortBy',
        'no item of the content set has tag "${p.sortBy}"',
      );
    }
    for (var i = 0; i < p.bins.length; i++) {
      if (!pool.any((item) => item.tags[p.sortBy] == p.bins[i])) {
        throw ActivityDataException(
          'engineParams.bins[$i]',
          'no item has ${p.sortBy} "${p.bins[i]}"',
        );
      }
    }
    for (final field in ['binLabels', 'binSamples']) {
      final keys = field == 'binLabels' ? p.binLabels.keys : p.binSamples.keys;
      for (final key in keys) {
        if (!p.bins.contains(key)) {
          throw ActivityDataException(
            'engineParams.$field.$key',
            '"$key" is not one of the bins',
          );
        }
      }
    }
    for (final e in p.binSamples.entries) {
      final item = content.items.where((i) => i.itemId == e.value);
      if (item.isEmpty || item.single.tags[p.sortBy] != e.key) {
        throw ActivityDataException(
          'engineParams.binSamples.${e.key}',
          'expected an item with ${p.sortBy} "${e.key}"',
        );
      }
    }
  }

  @override
  List<CategorySortTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.sortBy);
    final byBin = [
      for (final value in p.bins)
        [
          for (final i in pool)
            if (i.tags[p.sortBy] == value) i,
        ],
    ];
    // The sample of a bin: set in the activity, else its first item.
    final samples = [
      for (var b = 0; b < p.bins.length; b++)
        p.binSamples[p.bins[b]] ?? byBin[b].first.itemId,
    ];

    // Balanced bins: each bin equally often; the remainder goes to
    // different bins chosen at random.
    final n = p.bins.length;
    final order = <int>[
      for (var t = 0; t < config.questionCount - config.questionCount % n; t++)
        t % n,
    ];
    final extra = [for (var b = 0; b < n; b++) b]..shuffle(random);
    order.addAll(extra.take(config.questionCount % n));
    order.shuffle(random);

    final used = <String>{};
    String? last;
    final trials = <CategorySortTrial>[];
    for (var t = 0; t < order.length; t++) {
      final b = order[t];
      final all = byBin[b];
      // Prefer items not used yet and not the bin's own sample; never the
      // item of the trial before.
      final tiers = [
        [
          for (final i in all)
            if (!used.contains(i.itemId) && i.itemId != samples[b]) i,
        ],
        [
          for (final i in all)
            if (!used.contains(i.itemId) && i.itemId != last) i,
        ],
        [
          for (final i in all)
            if (i.itemId != last) i,
        ],
        all,
      ];
      final from = tiers.firstWhere((tier) => tier.isNotEmpty);
      final item = from[random.nextInt(from.length)];
      used.add(item.itemId);
      last = item.itemId;
      final bins = [
        for (var i = 0; i < n; i++)
          SortBin(
            optionId: 't${t}_b$i',
            value: p.bins[i],
            sampleItemId: samples[i],
            labelKey: p.binLabels[p.bins[i]],
          ),
      ];
      trials.add(
        CategorySortTrial(
          sortItemId: item.itemId,
          bins: List.unmodifiable(bins),
          rightOptionId: bins[b].optionId,
        ),
      );
    }
    return trials;
  }

  @override
  TrialResponse evaluate(CategorySortTrial trial, String optionId) =>
      optionId == trial.rightOptionId
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect(wrongBin);

  @override
  String answerOf(CategorySortTrial trial) => trial.rightOptionId;

  /// Bin state for [props] (hint ladder of the README).
  static AnswerCardState binState(PlayAreaProps props, SortBin bin) {
    final trial = props.trial as CategorySortTrial;
    final right = bin.optionId == trial.rightOptionId;
    final phase = props.phase;
    if (right && phase == RunnerPhase.feedbackCorrect) {
      return AnswerCardState.correct;
    }
    if (right && phase == RunnerPhase.modelling) {
      return AnswerCardState.modelled;
    }
    if (!right &&
        phase == RunnerPhase.feedbackTryAgain &&
        bin.optionId == props.wrongOptionId) {
      return AnswerCardState.tryAgain;
    }
    if (!right) {
      if (phase == RunnerPhase.modelling) return AnswerCardState.dimmed;
      final wrong = trial.wrongBins;
      final index = wrong.indexWhere((w) => w.optionId == bin.optionId);
      final level = props.hintLevel;
      if (wrong.length >= 2) {
        // Three or more bins: level 2 fades one wrong bin, level 3
        // removes it and fades a second one.
        if (level >= 3 && index == 0) return AnswerCardState.hidden;
        if (level >= 3 && index == 1) return AnswerCardState.dimmed;
        if (level >= 2 && index == 0) return AnswerCardState.dimmed;
      } else if (level >= 3) {
        // Two bins: level 3 fades the wrong bin.
        return AnswerCardState.dimmed;
      }
    }
    return AnswerCardState.normal;
  }

  /// True when the sample of [bin] pulses (hint level 2 with two bins,
  /// and every later level, until the trial is answered).
  static bool samplePulses(PlayAreaProps props, SortBin bin) {
    final trial = props.trial as CategorySortTrial;
    if (bin.optionId != trial.rightOptionId) return false;
    if (props.phase == RunnerPhase.feedbackCorrect) return false;
    return props.hintLevel >= 2 && trial.bins.length == 2 ||
        props.hintLevel >= 3;
  }

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      CategorySortPlayArea(props: props);
}

/// The item to sort at the start edge, then the bins in reading order (in
/// Arabic the item and the first bin are on the right; catalog §2.8,
/// NFR-L10N-04). The child drags the item onto a bin, or taps a bin
/// (tap-to-place always works, FR-CM-12); tapping the item first marks
/// it. Targets keep their size on every phone (D61), shrink only to fit,
/// and never go below 64 dp.
class CategorySortPlayArea extends StatefulWidget {
  const CategorySortPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest target (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between bins, as a share of the card.
  static const double gapShare = 0.12;

  /// Gap between the item and the first bin, as a share of the card.
  static const double trayGapShare = 0.35;

  /// Height of the bin label, as a share of the card.
  static const double labelShare = 0.24;

  /// Size of the item card and each bin for [area].
  static double cardSizeFor(
    Size area,
    int binCount,
    double target, {
    bool labels = true,
  }) {
    final byWidth =
        area.width / (binCount + 1 + (binCount - 1) * gapShare + trayGapShare);
    final byHeight = area.height / (1 + (labels ? labelShare : 0));
    return max(minCard, min(target, min(byWidth, byHeight)));
  }

  @override
  State<CategorySortPlayArea> createState() => _CategorySortPlayAreaState();
}

class _CategorySortPlayAreaState extends State<CategorySortPlayArea> {
  bool _selected = false;

  PlayAreaProps get props => widget.props;

  bool get _open =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  @override
  void didUpdateWidget(CategorySortPlayArea old) {
    super.didUpdateWidget(old);
    if (!identical(old.props.trial, props.trial) || !_open) _selected = false;
  }

  void _choose(SortBin bin) {
    if (!_open) return;
    setState(() => _selected = false);
    props.onChoose(bin.optionId);
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as CategorySortTrial;
    final labels = trial.bins.any(_hasLabel);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = CategorySortPlayArea.cardSizeFor(
          constraints.biggest,
          trial.bins.length,
          props.targetSize,
          labels: labels,
        );
        final labelHeight = labels
            ? size * CategorySortPlayArea.labelShare
            : 0.0;
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _item(trial, size),
              SizedBox(width: size * CategorySortPlayArea.trayGapShare),
              for (var i = 0; i < trial.bins.length; i++) ...[
                if (i > 0)
                  SizedBox(width: size * CategorySortPlayArea.gapShare),
                _bin(trial, trial.bins[i], size, labelHeight),
              ],
            ],
          ),
        );
      },
    );
  }

  bool _hasLabel(SortBin bin) {
    final key = bin.labelKey;
    return key != null && props.strings.has(key);
  }

  String _binName(SortBin bin) => _hasLabel(bin)
      ? props.strings.text(bin.labelKey!, addressee: props.addressee)
      : props.strings.text(props.content.item(bin.sampleItemId).labelKey);

  Widget _item(CategorySortTrial trial, double size) {
    final item = props.content.item(trial.sortItemId);
    final placed = props.phase == RunnerPhase.feedbackCorrect;
    final card = SortItemCard(
      size: size,
      selected: _selected && _open,
      child: ItemPicture(item: item, size: size, assetRoot: props.assetRoot),
    );
    return AnimatedOpacity(
      opacity: placed ? 0 : 1,
      duration: BinaaMotion.fade,
      child: Semantics(
        label: props.strings.text(item.labelKey),
        selected: _selected,
        button: _open,
        excludeSemantics: true,
        child: Draggable<String>(
          key: const Key('sortItem'),
          data: trial.sortItemId,
          maxSimultaneousDrags: _open ? 1 : 0,
          feedback: SortItemCard(
            size: size,
            selected: true,
            lifted: true,
            child: ItemPicture(
              item: item,
              size: size,
              assetRoot: props.assetRoot,
            ),
          ),
          childWhenDragging: SortItemCard(
            size: size,
            selected: false,
            ghost: true,
            child: const SizedBox.shrink(),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _open ? () => setState(() => _selected = !_selected) : null,
            child: card,
          ),
        ),
      ),
    );
  }

  Widget _bin(
    CategorySortTrial trial,
    SortBin bin,
    double size,
    double labelHeight,
  ) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final state = CategorySortPreset.binState(props, bin);
    final landed =
        props.phase == RunnerPhase.feedbackCorrect &&
        bin.optionId == trial.rightOptionId;
    final inner = size * 0.74;
    final sample = props.content.item(bin.sampleItemId);
    final samplePicture = ItemPicture(
      item: sample,
      size: landed ? inner * 0.34 : inner * 0.62,
      assetRoot: props.assetRoot,
    );
    final content = Stack(
      alignment: Alignment.center,
      children: [
        AnimatedAlign(
          alignment: landed
              ? AlignmentDirectional.topStart.resolve(
                  Directionality.of(context),
                )
              : Alignment.center,
          duration: BinaaMotion.medium,
          curve: BinaaMotion.standard,
          child: CategorySortPreset.samplePulses(props, bin)
              ? PulsingSample(
                  key: Key('binSamplePulse_${bin.optionId}'),
                  child: samplePicture,
                )
              : samplePicture,
        ),
        AnimatedSwitcher(
          duration: BinaaMotion.medium,
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: landed
              ? ItemPicture(
                  key: const Key('sortItemLanded'),
                  item: props.content.item(trial.sortItemId),
                  size: inner * 0.8,
                  assetRoot: props.assetRoot,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
    final label = _hasLabel(bin)
        ? SizedBox(
            height: labelHeight,
            width: size,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _binName(bin),
                maxLines: 1,
                // The theme's family, so Arabic and English both render
                // in Cairo like the rest of the player.
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: BinaaFonts.extraBold,
                  fontSize: max(BinaaTypeScale.bodyMedium, size * 0.13),
                  color: palette.promptText,
                ),
              ),
            ),
          )
        : SizedBox(height: labelHeight);
    return AnimatedOpacity(
      opacity: state == AnswerCardState.hidden ? 0 : 1,
      duration: BinaaMotion.medium,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DragTarget<String>(
            onWillAcceptWithDetails: (_) =>
                _open && state != AnswerCardState.hidden,
            onAcceptWithDetails: (_) => _choose(bin),
            builder: (context, candidates, rejected) => AnimatedScale(
              scale: candidates.isNotEmpty ? 1.06 : 1,
              duration: BinaaMotion.short,
              child: AnswerCard(
                key: Key('answerCard_${bin.optionId}'),
                size: size,
                state: state,
                semanticLabel: _binName(bin),
                onTap: _open ? () => _choose(bin) : null,
                child: content,
              ),
            ),
          ),
          ExcludeSemantics(child: label),
        ],
      ),
    );
  }
}

/// The card of the item to sort. [selected] draws the focus ring (the
/// child tapped it and now taps a bin); [ghost] is the empty place while
/// the item is dragged; [lifted] is the card under the finger.
class SortItemCard extends StatelessWidget {
  const SortItemCard({
    super.key,
    required this.size,
    required this.selected,
    required this.child,
    this.ghost = false,
    this.lifted = false,
  });

  final double size;
  final bool selected;
  final bool ghost;
  final bool lifted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final s = size;
    final hc = palette.outline != null;
    return Container(
      width: s,
      height: s,
      padding: EdgeInsets.all(s * 0.13),
      decoration: BoxDecoration(
        color: ghost
            ? palette.cardFill.withValues(alpha: 0.5)
            : palette.cardFill,
        borderRadius: BorderRadius.circular(s * 0.17),
        border: Border.all(
          // Framed like the target of the pairing engine, so the item
          // to sort never looks like one more bin.
          color: selected ? tokens.focus : tokens.primary,
          width: selected
              ? max(tokens.focusWidth, s * 0.03)
              : max(hc ? 3 : 2.5, s * 0.025),
        ),
        boxShadow: [
          if (!ghost && palette.cardShadow.a > 0)
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: s * (lifted ? 0.16 : 0.09),
              offset: Offset(0, s * (lifted ? 0.06 : 0.03)),
            ),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// Gently grows and shrinks its child (hint: "this is the bin"). Still
/// when animations are reduced (low-stimulation mode).
class PulsingSample extends StatefulWidget {
  const PulsingSample({super.key, required this.child});

  final Widget child;

  @override
  State<PulsingSample> createState() => _PulsingSampleState();
}

class _PulsingSampleState extends State<PulsingSample>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BinaaTokens.of(context).idleAnimations) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween<double>(
      begin: 1,
      end: 1.18,
    ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
    child: widget.child,
  );
}
