import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// One trial of `ENG.BUILD_STEPS`: one thing to build.
class BuildStepsTrial extends Trial {
  BuildStepsTrial({
    required this.itemId,
    required this.drawing,
    required List<String> tray,
    required Set<String> extras,
    required this.showPlace,
    this.anyOrder = false,
  }) : tray = List.unmodifiable(tray),
       extras = Set.unmodifiable(extras);

  /// The finished thing.
  @override
  final String itemId;

  /// Its parts, in building order; the fixed ones are there from the
  /// start.
  final Drawing drawing;

  /// What lies beside the stage, in this order: the parts (part IDs) and
  /// the [extras] (item IDs).
  final List<String> tray;

  /// Things that do not belong to it (item IDs).
  final Set<String> extras;

  /// The place of the next part is shown on the stage.
  final bool showPlace;

  /// The parts may come in any order (clothes: shirt or trousers first).
  final bool anyOrder;

  List<String> get steps => [for (final p in drawing.active) p.partId];

  /// The option of a thing built in the order [parts].
  static String optionOf(Iterable<String> parts) => parts.join('>');

  /// Whether [part] fits now, with [built] on the stage.
  bool fits(String part, List<String> built) =>
      steps.contains(part) &&
      !built.contains(part) &&
      (anyOrder || part == steps[built.length]);
}

/// One entry of `engineParams.builds`: the finished thing, things that do
/// not belong to it, and whether its parts may come in any order.
typedef BuildSpec = ({String item, List<String> extras, bool anyOrder});

/// Parsed `engineParams` of `ENG.BUILD_STEPS`.
typedef BuildStepsParams = ({List<BuildSpec> builds, bool showPlace});

/// `ENG.BUILD_STEPS` (catalog §4.3 #31, family F10 Build, BK-130): the
/// child puts something together in order – a tower, a sandwich, the
/// clothes of a child – and sees it grow on the stage.
///
/// Not a jigsaw (ENG.DRAG_PUZZLE cuts one picture into tiles for a grid,
/// in any order) and not a row of cards (ENG.ROUTINE_ORDER): each part is
/// a thing of its own that lands on top of the ones before it, so the
/// order is the task – or, with `anyOrder`, the choice of the parts that
/// belong. One trial is one build; a part that comes too early
/// (`too_early`) or does not belong (`not_needed`) stays in the tray with
/// the usual soft cue, and what is built stays built.
class BuildStepsPreset extends EnginePreset<BuildStepsTrial> {
  const BuildStepsPreset();

  static final EngineId id = EngineId('ENG.BUILD_STEPS');

  static const String tooEarly = 'too_early';
  static const String notNeeded = 'not_needed';

  /// Most things in the tray: two rows of three stay 64 dp wide on a small
  /// phone (CLAUDE.md §9).
  static const int maxTray = 6;

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F10_BUILD';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('COG.SEQ'),
    SkillId('COG.PLN'),
    SkillId('DLS.DRS'),
  };

  static BuildStepsParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('builds', minLength: 1);
    final builds = <BuildSpec>[];
    for (var i = 0; i < raw.length; i++) {
      final b = JsonFields(raw[i], '${r.path('builds')}[$i]');
      final item = b.string('item');
      if (builds.any((x) => x.item == item)) {
        throw b.error('item', 'each build only once');
      }
      final list = b.has('extras') ? b.list('extras') : const <Object?>[];
      final extras = <String>[];
      for (var k = 0; k < list.length; k++) {
        final v = list[k];
        if (v is! String || v == item || extras.contains(v)) {
          throw ActivityDataException(
            '${b.path('extras')}[$k]',
            'expected another item, each only once',
          );
        }
        extras.add(v);
      }
      builds.add((
        item: item,
        extras: List.unmodifiable(extras),
        anyOrder: b.boolean('anyOrder', defaultValue: false),
      ));
    }
    return (
      builds: List.unmodifiable(builds),
      showPlace: r.boolean('showPlace', defaultValue: false),
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final ids = {for (final i in content.items) i.itemId};
    for (final (i, b) in params(config).builds.indexed) {
      final path = 'engineParams.builds[$i]';
      final visual = ids.contains(b.item) ? content.item(b.item).visual : null;
      if (visual is! DrawingVisual) {
        throw ActivityDataException(
          '$path.item',
          'needs an item "${b.item}" with a drawing',
        );
      }
      final steps = visual.drawing.active.length;
      if (steps < 2 || steps + b.extras.length > maxTray) {
        throw ActivityDataException(
          path,
          'needs at least 2 parts, and at most $maxTray parts and extras',
        );
      }
      for (final (k, e) in b.extras.indexed) {
        if (!ids.contains(e)) {
          throw ActivityDataException('$path.extras[$k]', 'no item "$e"');
        }
      }
    }
  }

  @override
  List<BuildStepsTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    // Builds come in the order of the config: the author puts the easier
    // one first.
    return [
      for (var t = 0; t < config.questionCount; t++)
        _trial(p.builds[t % p.builds.length], p.showPlace, content, random),
    ];
  }

  static BuildStepsTrial _trial(
    BuildSpec build,
    bool showPlace,
    ContentSet content,
    Random random,
  ) {
    final drawing = (content.item(build.item).visual as DrawingVisual).drawing;
    return BuildStepsTrial(
      itemId: build.item,
      drawing: drawing,
      extras: build.extras.toSet(),
      showPlace: showPlace,
      anyOrder: build.anyOrder,
      tray: [for (final p in drawing.active) p.partId, ...build.extras]
        ..shuffle(random),
    );
  }

  @override
  TrialResponse evaluate(BuildStepsTrial trial, String optionId) {
    final parts = optionId.split('>');
    final built = <String>[];
    for (final p in parts) {
      if (trial.fits(p, built)) built.add(p);
    }
    if (built.length == trial.steps.length && parts.length == built.length) {
      return const TrialResponse.correct();
    }
    return TrialResponse.incorrect(
      parts.every(trial.steps.contains) ? tooEarly : notNeeded,
    );
  }

  @override
  String answerOf(BuildStepsTrial trial) =>
      BuildStepsTrial.optionOf(trial.steps);

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      BuildStepsPlayArea(key: ValueKey(props.trial), props: props);
}

/// The finished thing in small (start edge), the stage where it grows and
/// the tray with the parts. Tap a part or drag it to the stage: the next
/// part goes to its place by itself.
///
/// Hints: level 2 lights up the place of the next part, level 3 also lights up
/// the part, level 4 fades the others: only that part can be taken.
class BuildStepsPlayArea extends StatefulWidget {
  const BuildStepsPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  @override
  State<BuildStepsPlayArea> createState() => _BuildStepsPlayAreaState();
}

class _BuildStepsPlayAreaState extends State<BuildStepsPlayArea> {
  /// Parts already on the stage, besides the fixed ones, as they came.
  final List<String> _built = [];

  PlayAreaProps get props => widget.props;
  BuildStepsTrial get trial => props.trial as BuildStepsTrial;

  bool get _open =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  bool get _modelling => props.phase == RunnerPhase.modelling;

  /// The part the hints show: the first one that fits now.
  String? get _next =>
      trial.steps.where((id) => trial.fits(id, _built)).firstOrNull;

  bool _placed(String id) => _built.contains(id);

  void _take(String id) {
    if (!_open || _placed(id)) return;
    if (_modelling && id != _next) return;
    if (!trial.fits(id, _built)) {
      props.onChoose(id);
      return;
    }
    setState(() => _built.add(id));
    if (_next == null) props.onChoose(BuildStepsTrial.optionOf(_built));
  }

  String _name(String id) {
    final key = trial.extras.contains(id)
        ? props.content.item(id).labelKey
        : trial.drawing.part(id).labelKey;
    return key != null && props.strings.has(key) ? props.strings.text(key) : id;
  }

  Widget _thing(String id, double size) => SizedBox.square(
    dimension: size,
    child: trial.extras.contains(id)
        ? ItemPicture(
            item: props.content.item(id),
            size: size,
            assetRoot: props.assetRoot,
          )
        : DrawingView(drawing: trial.drawing, only: {id}, crop: true),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final cols = (trial.tray.length / 2).ceil();
        final gap = max(10.0, area.width * 0.02);
        const cardGap = 10.0;
        // Smaller cards where that makes room for the model above them.
        final beside =
            (area.height - gap - props.targetSize * 0.8 - cardGap) / 2;
        final card = max(
          BinaaSizes.childTouchTarget,
          min(
            beside >= BinaaSizes.childTouchTarget
                ? min(beside, props.targetSize * 0.8)
                : props.targetSize * 0.8,
            min(
              (area.height - cardGap) / 2,
              (area.width * 0.42 - cardGap * (cols - 1)) / cols,
            ),
          ),
        );
        final trayWidth = cols * card + (cols - 1) * cardGap;
        final trayHeight = 2 * card + cardGap;
        // Where there is height (tablets) the finished thing stands above
        // the tray, so the stage gets the width.
        final above = area.height - trayHeight - gap >= props.targetSize * 0.79;
        final model = above
            ? min(
                trayWidth,
                min(area.height - trayHeight - gap, props.targetSize * 1.2),
              )
            : min(area.width * 0.17, props.targetSize);
        final stage = Size(
          max(0, area.width - trayWidth - gap - (above ? 0 : model + gap)),
          area.height,
        );
        final modelView = Semantics(
          label: l10n.playBuildModel(props.genderArg),
          image: true,
          child: _Board(
            key: const Key('buildModel'),
            size: Size.square(model),
            child: DrawingView(drawing: trial.drawing),
          ),
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!above) ...[modelView, SizedBox(width: gap)],
            _stage(stage, l10n),
            SizedBox(width: gap),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (above) ...[modelView, SizedBox(height: gap)],
                SizedBox(
                  key: const Key('buildTray'),
                  width: trayWidth,
                  child: Wrap(
                    spacing: cardGap,
                    runSpacing: cardGap,
                    children: [for (final id in trial.tray) _card(id, card)],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _card(String id, double size) {
    final placed = _placed(id);
    final next = id == _next;
    final enabled = _open && !placed && (!_modelling || next);
    final state = placed
        ? AnswerCardState.hidden
        : _modelling
        ? (next ? AnswerCardState.modelled : AnswerCardState.dimmed)
        : props.phase == RunnerPhase.feedbackTryAgain &&
              id == props.wrongOptionId
        ? AnswerCardState.tryAgain
        : next && _open && props.hintLevel >= 3
        ? AnswerCardState.modelled
        : AnswerCardState.normal;
    final card = AnswerCard(
      key: Key('buildPart_$id'),
      size: size,
      state: state,
      semanticLabel: _name(id),
      onTap: enabled ? () => _take(id) : null,
      child: _thing(id, size * 0.74),
    );
    if (!enabled) return card;
    return Draggable<String>(
      data: id,
      maxSimultaneousDrags: 1,
      feedback: Material(
        type: MaterialType.transparency,
        child: ExcludeSemantics(child: _thing(id, size)),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: card),
      child: card,
    );
  }

  Widget _stage(Size size, AppLocalizations l10n) {
    final tokens = BinaaTokens.of(context);
    final drawing = trial.drawing;
    final still =
        !tokens.idleAnimations || MediaQuery.disableAnimationsOf(context);
    final showPlace =
        _open && (trial.showPlace || props.hintLevel >= 2 || _modelling);
    final names = [for (final id in _built) _name(id)];
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => _open,
      onAcceptWithDetails: (d) => _take(d.data),
      builder: (context, over, _) => Semantics(
        container: true,
        liveRegion: true,
        label: [l10n.playBuildStage, ...names].join(', '),
        child: _Board(
          key: const Key('buildStage'),
          size: size,
          lit: over.isNotEmpty,
          done: props.phase == RunnerPhase.feedbackCorrect,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              // One layer per part, so a new one can come down from above.
              for (final part in drawing.parts)
                if (part.fixed)
                  DrawingView(drawing: drawing, only: {part.partId})
                else if (_placed(part.partId))
                  _Landing(
                    key: Key('buildPlaced_${part.partId}'),
                    still: still,
                    drop: size.height * 0.18,
                    child: DrawingView(drawing: drawing, only: {part.partId}),
                  ),
              if (showPlace && _next != null)
                DrawingView(
                  key: const Key('buildPlace'),
                  drawing: drawing,
                  only: const {},
                  ghost: _next,
                  highlight: {if (props.hintLevel >= 2) ?_next},
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A new part comes down to its place; in the calm mode it only appears.
class _Landing extends StatelessWidget {
  const _Landing({
    super.key,
    required this.still,
    required this.drop,
    required this.child,
  });

  final bool still;
  final double drop;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: still ? BinaaMotion.fade : BinaaMotion.medium,
    curve: BinaaMotion.standard,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: still
          ? child
          : Transform.translate(
              offset: Offset(0, -drop * (1 - t)),
              child: child,
            ),
    ),
    child: child,
  );
}

/// The stage, and the frame of the small model.
class _Board extends StatelessWidget {
  const _Board({
    super.key,
    required this.size,
    required this.child,
    this.lit = false,
    this.done = false,
  });

  final Size size;
  final Widget child;

  /// A part is held over it.
  final bool lit;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final radius = BorderRadius.circular(min(24, size.height * 0.1));
    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: palette.cardFill, borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: done
              ? palette.correctBorder
              : lit
              ? palette.hintGlow
              : palette.outline ?? palette.cardBorder,
          width: done || lit ? 4 : 2,
        ),
      ),
      child: child,
    );
  }
}
