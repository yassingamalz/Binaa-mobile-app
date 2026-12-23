import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// What the child does with the picture (`engineParams.mode`).
enum ColoringMode {
  /// Colours it like the small model beside it.
  model,

  /// Colours it freely and says when it is finished.
  free,
}

/// One trial of `ENG.COLORING`: one picture.
class ColoringTrial extends Trial {
  ColoringTrial({
    required this.itemId,
    required this.drawing,
    required this.mode,
    required List<DrawingColor> colors,
  }) : colors = List.unmodifiable(colors);

  @override
  final String itemId;
  final Drawing drawing;
  final ColoringMode mode;

  /// The paint pots, in the same order in every trial.
  final List<DrawingColor> colors;
}

/// Parsed `engineParams` of `ENG.COLORING`.
typedef ColoringParams = ({ColoringMode mode, List<String> pictures, int pots});

/// `ENG.COLORING` (catalog §4.3 #30, family F9 Coloring, BK-130): tap a
/// colour, tap a part of a large picture to fill it.
///
/// - `model`: follow the small coloured model. A part can be coloured
///   again as often as the child likes; only when the whole picture is
///   filled and differs from the model is that a (calm) wrong attempt
///   (`part_differs`).
/// - `free`: no model and no wrong answer; the child ends with the tick
///   button. Its results say that the child took part, never how well.
///
/// The pictures are drawings of the content set ([DrawingVisual]).
class ColoringPreset extends EnginePreset<ColoringTrial> {
  const ColoringPreset();

  static final EngineId id = EngineId('ENG.COLORING');

  static const String partDiffers = 'part_differs';

  /// Option prefix of a finished free picture.
  static const String finished = 'finished';

  /// Colours the child can paint with.
  static const List<DrawingColor> paints = [
    DrawingColor.yellow,
    DrawingColor.orange,
    DrawingColor.magenta,
    DrawingColor.purple,
    DrawingColor.blue,
    DrawingColor.green,
  ];

  /// Least width and height of a part, as a share of the picture's shorter
  /// side: 64 dp on a small phone (CLAUDE.md §9), where the picture is
  /// about 175 dp high.
  static const double minPart = 0.37;

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F9_COLORING';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('VIS.COL'),
    SkillId('VIS.DSC'),
    SkillId('MOT.HEC'),
    SkillId('MOT.FIN'),
  };

  static ColoringParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final mode = ColoringMode.values.where((m) => m.name == r.string('mode'));
    if (mode.isEmpty) throw r.error('mode', 'expected model or free');
    final raw = r.list('pictures', minLength: 1);
    final pictures = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || pictures.contains(v)) {
        throw ActivityDataException(
          '${r.path('pictures')}[$i]',
          'expected an item, each only once',
        );
      }
      pictures.add(v);
    }
    final pots = r.integer('pots', min: 2, max: 6);
    if (mode.first == ColoringMode.free && pots > 5) {
      throw r.error('pots', 'at most 5 beside the finish button');
    }
    return (
      mode: mode.first,
      pictures: List.unmodifiable(pictures),
      pots: pots,
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    for (final (i, id) in p.pictures.indexed) {
      Never fail(String message) =>
          throw ActivityDataException('engineParams.pictures[$i]', message);
      final item = content.items.where((x) => x.itemId == id).firstOrNull;
      final visual = item?.visual;
      if (visual is! DrawingVisual) fail('needs an item "$id" with a drawing');
      final d = visual.drawing;
      if (d.active.length < 2) fail('needs at least 2 parts to colour');
      final least = min(d.width, d.height) * minPart;
      for (final part in d.active) {
        if (part.box.width < least || part.box.height < least) {
          fail('part "${part.partId}" is too small to touch');
        }
        if (part.tint != 0 || !paints.contains(part.color)) {
          fail('part "${part.partId}" needs a paint colour without tint');
        }
      }
      if (p.mode == ColoringMode.model &&
          {for (final part in d.active) part.color}.length > p.pots) {
        fail('has more colours than pots');
      }
    }
    if (p.mode == ColoringMode.model) return;
    for (final (path, set) in [
      ('hints.levels', config.hints.levels.any((l) => l > 1)),
      ('attemptsBeforeModel', config.attemptsBeforeModel != null),
    ]) {
      if (set) {
        throw ActivityDataException(
          path,
          'free colouring has no answer to show: only hint level 1',
        );
      }
    }
  }

  @override
  List<ColoringTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final order = [...p.pictures]..shuffle(random);
    return [
      for (var t = 0; t < config.questionCount; t++)
        _trial(content.item(order[t % order.length]), p, random),
    ];
  }

  static ColoringTrial _trial(
    ContentItem item,
    ColoringParams p,
    Random random,
  ) {
    final drawing = (item.visual as DrawingVisual).drawing;
    final needed = p.mode == ColoringMode.model
        ? {for (final part in drawing.active) part.color}
        : <DrawingColor>{};
    final others = [
      for (final c in paints)
        if (!needed.contains(c)) c,
    ]..shuffle(random);
    final pots = {...needed, ...others.take(p.pots - needed.length)};
    return ColoringTrial(
      itemId: item.itemId,
      drawing: drawing,
      mode: p.mode,
      colors: [
        for (final c in paints)
          if (pots.contains(c)) c,
      ],
    );
  }

  /// The option of a coloured picture, e.g. `roof=magenta+wall=yellow`.
  static String optionOf(ColoringTrial trial, Map<String, DrawingColor> fills) {
    final parts = [
      for (final part in trial.drawing.active)
        if (fills[part.partId] case final c?) '${part.partId}=${c.name}',
    ];
    return switch (trial.mode) {
      ColoringMode.model => parts.join('+'),
      ColoringMode.free => [finished, ...parts].join('+'),
    };
  }

  @override
  TrialResponse evaluate(ColoringTrial trial, String optionId) {
    final right = switch (trial.mode) {
      ColoringMode.model => optionId == answerOf(trial),
      ColoringMode.free => optionId.split('+').first == finished,
    };
    return right
        ? const TrialResponse.correct()
        : const TrialResponse.incorrect(partDiffers);
  }

  @override
  String answerOf(ColoringTrial trial) => optionOf(trial, {
    for (final part in trial.drawing.active) part.partId: part.color,
  });

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      ColoringPlayArea(key: ValueKey(props.trial), props: props);
}

/// The model (start edge), the large picture and the paint pots.
///
/// A full picture that differs from the model shows which part to look at
/// again: it pulses calmly, then stays lit until it is right (BK-148).
///
/// Hints (`model`): level 2 lights up the next part that differs, in the
/// picture and in the model; level 3 also its colour; level 4 takes the
/// colour for the child: only that part can be tapped.
class ColoringPlayArea extends StatefulWidget {
  const ColoringPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// A touch this close to a part (share of the picture's shorter side)
  /// still counts for it.
  static const double reach = 0.12;

  /// The part a touch at [at] (units of the drawing) means: the front-most
  /// one there, else the nearest within [reach].
  static String? partAt(Drawing drawing, Offset at) {
    for (final part in drawing.active.reversed) {
      if (drawingPartPath(part).contains(at)) return part.partId;
    }
    String? best;
    var distance = min(drawing.width, drawing.height) * reach;
    for (final part in drawing.active) {
      final b = part.box;
      final dx = max(0.0, max(b.left - at.dx, at.dx - b.right));
      final dy = max(0.0, max(b.top - at.dy, at.dy - b.bottom));
      final d = Offset(dx, dy).distance;
      if (d < distance) {
        distance = d;
        best = part.partId;
      }
    }
    return best;
  }

  @override
  State<ColoringPlayArea> createState() => _ColoringPlayAreaState();
}

class _ColoringPlayAreaState extends State<ColoringPlayArea>
    with SingleTickerProviderStateMixin {
  /// Two calm pulses of the part to look at again.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (2 * 1000 / BinaaMotion.maxLoopsPerSecond).round(),
    ),
    value: 1,
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  final Map<String, DrawingColor> _fills = {};

  /// The colour on the brush; the first pot from the start, so the first
  /// tap on the picture already paints.
  late DrawingColor _brush = trial.colors.first;

  /// A full picture that differs was already answered with "try again".
  bool _reported = false;

  PlayAreaProps get props => widget.props;
  ColoringTrial get trial => props.trial as ColoringTrial;

  bool get _free => trial.mode == ColoringMode.free;

  bool get _open =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  bool get _modelling => props.phase == RunnerPhase.modelling;

  /// The next part that is not like the model.
  DrawingPart? get _next => _free
      ? null
      : trial.drawing.active
            .where((p) => _fills[p.partId] != p.color)
            .firstOrNull;

  DrawingColor get _inUse => _modelling ? _next?.color ?? _brush : _brush;

  void _fill(String partId) {
    if (!_open) return;
    final next = _next;
    if (_modelling && partId != next?.partId) return;
    final color = _inUse;
    if (_fills[partId] == color) return;
    setState(() => _fills[partId] = color);
    if (_free) return;
    final parts = trial.drawing.active;
    if (_fills.length < parts.length) return;
    final right = _next == null;
    final thisRight = trial.drawing.part(partId).color == color;
    // While the child puts the picture right part by part, "try again"
    // does not come after every tap.
    if (right || !_reported || !thisRight) {
      _reported = true;
      if (!right &&
          BinaaTokens.of(context).idleAnimations &&
          !MediaQuery.disableAnimationsOf(context)) {
        _pulse.forward(from: 0);
      }
      props.onChoose(ColoringPreset.optionOf(trial, _fills));
    }
  }

  void _finish() {
    if (_open) props.onChoose(ColoringPreset.optionOf(trial, _fills));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final cells = trial.colors.length + (_free ? 1 : 0);
        final rows = cells <= 2 ? 1 : 2;
        final cols = (cells / rows).ceil();
        final gap = max(10.0, area.width * 0.02);
        const potGap = 10.0;
        // Smaller pots where that makes room for the model above them.
        final beside =
            (area.height - gap - props.targetSize * 0.8 - potGap * (rows - 1)) /
            rows;
        final pot = max(
          BinaaSizes.childTouchTarget,
          min(
            !_free && beside >= BinaaSizes.childTouchTarget
                ? min(beside, props.targetSize * 0.72)
                : props.targetSize * 0.72,
            min(
              (area.height - potGap * (rows - 1)) / rows,
              (area.width * 0.4 - potGap * (cols - 1)) / cols,
            ),
          ),
        );
        final potsWidth = cols * pot + (cols - 1) * potGap;
        final potsHeight = rows * pot + (rows - 1) * potGap;
        // Where there is height (tablets) the model stands above the pots,
        // so the picture gets the width.
        final above = area.height - potsHeight - gap >= props.targetSize * 0.79;
        final model = above
            ? min(
                potsWidth,
                min(area.height - potsHeight - gap, props.targetSize * 1.2),
              )
            : min(area.width * 0.18, props.targetSize * 1.1);
        final paper = Size(
          max(
            0,
            area.width - potsWidth - gap - (_free || above ? 0 : model + gap),
          ),
          area.height,
        );
        final modelView = Semantics(
          label: l10n.playColourModel(props.genderArg),
          image: true,
          child: _Sheet(
            key: const Key('coloringModel'),
            size: Size.square(model),
            child: DrawingView(
              drawing: trial.drawing,
              highlight: {if (_open && props.hintLevel >= 2) ?_next?.partId},
            ),
          ),
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_free && !above) ...[modelView, SizedBox(width: gap)],
            _picture(paper),
            SizedBox(width: gap),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_free && above) ...[modelView, SizedBox(height: gap)],
                SizedBox(
                  key: const Key('coloringPots'),
                  width: potsWidth,
                  child: Wrap(
                    spacing: potGap,
                    runSpacing: potGap,
                    children: [
                      for (final c in trial.colors) _pot(c, pot, l10n),
                      if (_free)
                        _RoundTarget(
                          key: const Key('coloringFinish'),
                          size: pot,
                          label: l10n.playFinished(props.genderArg),
                          // White, so it is never taken for a green pot.
                          color: palette.cardFill,
                          ring: palette.correctBadge,
                          // The first stroke comes before "finished".
                          onTap: _open && _fills.isNotEmpty ? _finish : null,
                          child: Icon(
                            Icons.check_rounded,
                            size: pot * 0.6,
                            color: palette.correctBadge,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _pot(DrawingColor color, double size, AppLocalizations l10n) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final chosen = color == _inUse;
    final hinted =
        _open && props.hintLevel >= 3 && !_free && color == _next?.color;
    return _RoundTarget(
      key: Key('coloringPot_${color.name}'),
      size: size,
      label: l10n.playColourName(color.name),
      selected: chosen,
      color: palette.itemColor(color.name),
      ring: hinted
          ? palette.hintGlow
          : chosen
          ? tokens.ink
          : null,
      onTap: _open && !_modelling ? () => setState(() => _brush = color) : null,
      child: chosen
          ? Container(
              width: size * 0.46,
              height: size * 0.46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.cardFill,
              ),
              child: Icon(
                Icons.brush_rounded,
                size: size * 0.32,
                color: tokens.ink,
              ),
            )
          : null,
    );
  }

  Widget _picture(Size size) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final l10n = AppLocalizations.of(context);
    final drawing = trial.drawing;
    final again = _reported && _fills.length == trial.drawing.active.length;
    final hinted =
        (_open && props.hintLevel >= 2) ||
            (again && props.phase != RunnerPhase.feedbackCorrect)
        ? _next
        : null;
    final room = _Sheet.innerSize(size);
    final fit = drawingFit(drawing, room);
    String name(DrawingPart part) {
      final key = part.labelKey;
      return key != null && props.strings.has(key)
          ? props.strings.text(key)
          : part.partId;
    }

    return _Sheet(
      key: const Key('coloringPicture'),
      size: size,
      done: props.phase == RunnerPhase.feedbackCorrect,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (d) {
          final at = (d.localPosition - fit.offset) / fit.scale;
          final part = ColoringPlayArea.partAt(drawing, at);
          if (part != null) _fill(part);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) => DrawingView(
                  drawing: drawing,
                  strongOutline: true,
                  fills: {
                    for (final e in _fills.entries)
                      e.key: palette.itemColor(e.value.name),
                  },
                  highlight: {?hinted?.partId},
                  glow: 0.65 + 0.35 * cos(_pulse.value * 4 * pi),
                ),
              ),
            ),
            // One target per part for screen readers and switch users.
            for (final part in drawing.active)
              Positioned(
                left: fit.offset.dx + part.box.left * fit.scale,
                top: fit.offset.dy + part.box.top * fit.scale,
                width: part.box.width * fit.scale,
                height: part.box.height * fit.scale,
                child: ScanTarget(
                  onActivate: _open ? () => _fill(part.partId) : null,
                  child: Semantics(
                    key: Key('coloringPart_${part.partId}'),
                    button: _open,
                    enabled: _open,
                    label: switch (_fills[part.partId]) {
                      final c? => l10n.playPartColoured(
                        name(part),
                        l10n.playColourName(c.name),
                      ),
                      null => l10n.playPartBlank(name(part)),
                    },
                    onTap: _open ? () => _fill(part.partId) : null,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A sheet of paper with a drawing.
class _Sheet extends StatelessWidget {
  const _Sheet({
    super.key,
    required this.size,
    required this.child,
    this.done = false,
  });

  final Size size;
  final Widget child;
  final bool done;

  static const double _pad = 6;

  static Size innerSize(Size size) =>
      Size(max(0, size.width - 2 * _pad), max(0, size.height - 2 * _pad));

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(_pad),
      decoration: BoxDecoration(
        color: palette.cardFill,
        borderRadius: BorderRadius.circular(min(24, size.height * 0.1)),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(min(24, size.height * 0.1)),
        border: Border.all(
          color: done
              ? palette.correctBorder
              : palette.outline ?? palette.cardBorder,
          width: done ? 4 : 2,
        ),
      ),
      child: child,
    );
  }
}

/// A round button of the paint box.
class _RoundTarget extends StatelessWidget {
  const _RoundTarget({
    super.key,
    required this.size,
    required this.label,
    required this.color,
    required this.ring,
    required this.onTap,
    this.selected = false,
    this.child,
  });

  final double size;
  final String label;
  final Color color;
  final Color? ring;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    return ScanTarget(
      onActivate: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedOpacity(
            opacity: onTap == null && !selected ? palette.dimmedOpacity : 1,
            duration: BinaaMotion.short,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: ring ?? palette.outline ?? palette.cardFill,
                  width: ring == null ? 3 : max(4, size * 0.06),
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
