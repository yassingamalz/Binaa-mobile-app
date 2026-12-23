import 'dart:async';
import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'geometry.dart';

/// How much of the path is drawn for the child (catalog §4.2 #11
/// `guidance`).
enum TraceGuidance {
  dotted('dotted'),
  faded('faded'),
  startDot('start_dot');

  const TraceGuidance(this.wire);
  final String wire;

  static TraceGuidance? fromWire(String value) {
    for (final g in values) {
      if (g.wire == value) return g;
    }
    return null;
  }
}

/// Wire names of [TraceShape] (`engineParams.paths`).
const Map<String, TraceShape> traceShapeWire = {
  'line': TraceShape.line,
  'zigzag': TraceShape.zigzag,
  'wave': TraceShape.wave,
  'circle': TraceShape.circle,
  'square': TraceShape.square,
  'triangle': TraceShape.triangle,
};

/// One trial of `ENG.TRACE`: one shape to trace.
class TraceTrial extends Trial {
  const TraceTrial({
    required this.shape,
    required this.wire,
    required this.tolerance,
    required this.guidance,
    required this.showArrows,
  });

  final TraceShape shape;

  /// Tolerance level 1–3 of the activity.
  final int tolerance;
  final TraceGuidance guidance;
  final bool showArrows;

  /// Wire name of [shape].
  final String wire;

  /// Paths are drawn in code: the item ID names the path (`path.circle`).
  @override
  String get itemId => 'path.$wire';
}

/// Parsed `engineParams` of `ENG.TRACE`.
typedef TraceParams = ({
  List<String> paths,
  int tolerance,
  TraceGuidance guidance,
  bool showArrows,
});

/// #11 Trace paths and shapes (`ENG.TRACE`, family F5 Path, D3 Flame).
///
/// The child traces a shape with a finger from the start dot. Leaving the
/// line is never a wrong answer: the trace waits where it stopped, and the
/// excursions are counted (`off_path`, `wrong_start`) in the option the
/// play area reports (`traced;off=2;starts=1`). Results are "screen motor
/// practice" (taxonomy 4.3), never a diagnosis.
///
/// Letters and numerals need stroke data from a teacher or specialist
/// (catalog Q19) and are not part of this preset yet.
class TracePreset extends EnginePreset<TraceTrial> {
  const TracePreset();

  static final EngineId id = EngineId('ENG.TRACE');

  /// Option prefix of a finished trace.
  static const String traced = 'traced';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F5_PATH';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('MOT.TRC'),
    SkillId('MOT.FNG'),
    SkillId('MOT.HEC'),
    SkillId('ACA.WRR'),
  };

  static TraceParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('paths', minLength: 1);
    final paths = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || !traceShapeWire.containsKey(v)) {
        throw ActivityDataException(
          '${r.path('paths')}[$i]',
          'expected one of ${traceShapeWire.keys.join(', ')}',
        );
      }
      paths.add(v);
    }
    final guidanceWire = r.optString('guidance') ?? 'dotted';
    final guidance = TraceGuidance.fromWire(guidanceWire);
    if (guidance == null) {
      throw r.error('guidance', 'expected dotted, faded or start_dot');
    }
    return (
      paths: List.unmodifiable(paths),
      tolerance: r.has('tolerance')
          ? r.integer('tolerance', min: 1, max: 3)
          : 2,
      guidance: guidance,
      showArrows: r.boolean('showArrows', defaultValue: false),
    );
  }

  /// Hit distance (unit square) of a tolerance level; one level wider
  /// from hint 2 on (catalog: "wider tolerance").
  static double toleranceOf(int level) => 0.045 + 0.025 * level;

  @override
  void validate(ActivityConfig config, ContentSet content) {
    params(config);
  }

  @override
  List<TraceTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final order = [...p.paths]..shuffle(random);
    return [
      for (var i = 0; i < config.questionCount; i++)
        TraceTrial(
          shape: traceShapeWire[order[i % order.length]]!,
          wire: order[i % order.length],
          tolerance: p.tolerance,
          guidance: p.guidance,
          showArrows: p.showArrows,
        ),
    ];
  }

  /// The option of a finished trace with its counts.
  static String optionOf({int offPath = 0, int wrongStarts = 0}) =>
      '$traced;off=$offPath;starts=$wrongStarts';

  @override
  TrialResponse evaluate(TraceTrial trial, String optionId) =>
      optionId.split(';').first == traced
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect('off_path');

  @override
  String answerOf(TraceTrial trial) => traced;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      TracePlayArea(
        key: ValueKey(props.trial),
        props: props,
        trial: props.trial as TraceTrial,
      );
}

/// Colours the Flame canvas draws with (from the design tokens).
class PathColors {
  const PathColors({
    required this.board,
    required this.guide,
    required this.ink,
    required this.done,
    required this.start,
    required this.hint,
    required this.wall,
  });

  factory PathColors.of(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    return PathColors(
      board: palette.cardFill,
      guide: tokens.inkMuted,
      ink: tokens.primary,
      done: palette.correctBorder,
      start: tokens.success,
      hint: palette.hintGlow,
      wall: tokens.ink,
    );
  }

  final Color board;
  final Color guide;
  final Color ink;
  final Color done;
  final Color start;
  final Color hint;
  final Color wall;
}

/// What the trace canvas shows, updated from the widget.
class TraceLook {
  TraceLook({
    required this.colors,
    required this.guidance,
    required this.arrows,
    required this.modelling,
    required this.strokeWidth,
  });

  PathColors colors;
  TraceGuidance guidance;
  bool arrows;
  bool modelling;

  /// Hint level 2: a ring around the dot where the child goes on.
  bool ring = false;

  /// Hint level 3: the next part of the line is lit.
  bool stretch = false;
  double strokeWidth;
}

/// The Flame game of `ENG.TRACE`. It runs no game loop of its own: it is
/// paused and repainted one frame at a time when something changes, so
/// nothing moves on screen by itself (no time pressure, §2.4).
class TraceGame extends FlameGame {
  TraceGame({
    required this.progress,
    required this.look,
    required this.onProgress,
  }) {
    paused = true;
  }

  final TraceProgress progress;
  final TraceLook look;

  /// Called after the finger moved the trace or lifted.
  final VoidCallback onProgress;

  @override
  Color backgroundColor() => look.colors.board.withValues(alpha: 0);

  @override
  Future<void> onLoad() async {
    await add(_TraceSurface(this));
    unawaited(mounted.then((_) => _firstFrame()));
  }

  /// Puts the board in the tree before the first paint. Flame does that on
  /// an update, and a paused game never gets one: without this the board
  /// stays empty and takes no touch until something rebuilds the play area.
  void _firstFrame() => isAttached ? redraw() : update(0);

  /// Draws one new frame.
  void redraw() => stepEngine();
}

/// Where the dragging finger is: the start and every movement since. The
/// positions of Flame's update events are one movement ahead of the finger,
/// except in the first one.
class FingerTrail {
  Vector2 _at = Vector2.zero();

  /// The finger now, in the component.
  Vector2 get at => _at.clone();

  void start(DragStartEvent event) => _at = event.localPosition.clone();

  Vector2 move(DragUpdateEvent event) {
    final by = event.localDelta;
    if (!by.x.isNaN && !by.y.isNaN) _at = _at + by;
    return at;
  }
}

class _TraceSurface extends PositionComponent with DragCallbacks {
  final FingerTrail _finger = FingerTrail();

  _TraceSurface(this.game);

  final TraceGame game;

  TraceProgress get progress => game.progress;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  Offset _unit(Vector2 p) => Offset(p.x / size.x, p.y / size.y);

  Offset _px(Offset u) => Offset(u.dx * size.x, u.dy * size.y);

  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _finger.start(event);
    progress.down(_unit(event.localPosition));
    game.onProgress();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    progress.move(_unit(_finger.move(event)));
    game.onProgress();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    progress.up();
    game.onProgress();
  }

  @override
  void render(Canvas canvas) {
    final look = game.look;
    final c = look.colors;
    final w = look.strokeWidth;
    final points = [for (final p in progress.checkpoints) _px(p)];

    // The guide line.
    if (look.guidance != TraceGuidance.startDot || look.modelling) {
      final guide = Paint()
        ..color = look.modelling ? c.hint : c.guide
        ..style = PaintingStyle.fill;
      if (look.guidance == TraceGuidance.faded && !look.modelling) {
        guide.color = c.guide.withValues(alpha: 0.35);
        _polyline(canvas, points, w, guide);
      } else {
        for (var i = 0; i < points.length; i += 2) {
          canvas.drawCircle(points[i], w * 0.28, guide);
        }
      }
    }

    // Hint 3: the next part of the line, as wide as the finger may go.
    if (look.stretch && !look.modelling && !progress.complete) {
      final to = min<int>(
        points.length,
        progress.reached + max<int>(4, points.length ~/ 3),
      );
      _polyline(
        canvas,
        points.sublist(progress.reached, to),
        w * 2.2,
        Paint()..color = c.hint.withValues(alpha: 0.45),
      );
    }

    // Arrows show the way (hint 2, or the activity's `showArrows`).
    if (look.arrows || look.modelling) {
      final arrow = Paint()
        ..color = c.hint
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2, w * 0.18)
        ..strokeCap = StrokeCap.round;
      final step = max(3, points.length ~/ 6);
      for (var i = progress.reached; i + 1 < points.length; i += step) {
        _arrow(canvas, points[i], points[i + 1], w * 0.6, arrow);
      }
    }

    // What the child has drawn.
    _polyline(
      canvas,
      [for (final p in progress.tracedPoints) _px(p)],
      w,
      Paint()..color = progress.complete ? c.done : c.ink,
    );

    // The dot where the child goes on (the start dot first).
    if (!progress.complete) {
      final at = _px(progress.next);
      canvas.drawCircle(at, w * 0.85, Paint()..color = c.start);
      canvas.drawCircle(
        at,
        w * 0.85,
        Paint()
          ..color = c.board
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2, w * 0.12),
      );
      if (look.ring) {
        canvas.drawCircle(
          at,
          w * 1.12,
          Paint()
            ..color = c.hint
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(3, w * 0.25),
        );
      }
    }
  }

  void _polyline(Canvas canvas, List<Offset> pts, double w, Paint paint) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _arrow(Canvas canvas, Offset a, Offset b, double len, Paint paint) {
    final d = b - a;
    if (d.distance == 0) return;
    final u = d / d.distance;
    final tip = a + u * len;
    final n = Offset(-u.dy, u.dx);
    canvas
      ..drawLine(a, tip, paint)
      ..drawLine(tip, tip - u * len * 0.45 + n * len * 0.35, paint)
      ..drawLine(tip, tip - u * len * 0.45 - n * len * 0.35, paint);
  }
}

/// Play area of `ENG.TRACE`: the Flame canvas, and a "draw" button that
/// moves the trace one step when the child uses switch access (BK-094).
class TracePlayArea extends StatefulWidget {
  const TracePlayArea({super.key, required this.props, required this.trial});

  final PlayAreaProps props;
  final TraceTrial trial;

  @override
  State<TracePlayArea> createState() => _TracePlayAreaState();
}

class _TracePlayAreaState extends State<TracePlayArea> {
  TraceProgress? _trace;
  TraceGame? _game;
  TraceLook? _look;
  bool _sent = false;

  /// Line shapes start at the start edge: right in Arabic (§2.8).
  TraceProgress get _progress => _trace ??= TraceProgress(
    shapePoints(
      widget.trial.shape,
      rtl: Directionality.of(context) == TextDirection.rtl,
    ),
    tolerance: TracePreset.toleranceOf(widget.trial.tolerance),
  );

  bool get _active =>
      widget.props.phase == RunnerPhase.play ||
      widget.props.phase == RunnerPhase.modelling;

  void _changed() {
    if (!mounted) return;
    _game?.redraw();
    if (_progress.complete && !_sent && _active) {
      _sent = true;
      widget.props.onChoose(
        TracePreset.optionOf(
          offPath: _progress.offPath,
          wrongStarts: _progress.wrongStarts,
        ),
      );
    }
    setState(() {});
  }

  void _step() {
    _progress.step();
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final props = widget.props;
    final access = MotorAccessScope.of(context);
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final level = props.hintLevel;
    // Hint 3 and the model widen the line the finger may stay on.
    _progress.tolerance = TracePreset.toleranceOf(
      min(3, widget.trial.tolerance + (level >= 3 ? 1 : 0)),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final button = access.scanning ? props.targetSize * 1.2 : 0.0;
        // As big as the space allows; never larger (no overflow).
        final side = max(
          0.0,
          min(box.maxWidth, box.maxHeight - (button > 0 ? button + 8 : 0)),
        );
        final look = (_look ??= TraceLook(
          colors: PathColors.of(context),
          guidance: widget.trial.guidance,
          arrows: false,
          modelling: false,
          strokeWidth: 1,
        ));
        look
          ..colors = PathColors.of(context)
          ..arrows = widget.trial.showArrows || level >= 2
          ..modelling = props.phase == RunnerPhase.modelling
          ..ring = level >= 2
          ..stretch = level >= 3
          ..strokeWidth = max(props.targetSize * 0.22, side * 0.045);
        final game = _game ??= TraceGame(
          progress: _progress,
          look: look,
          onProgress: _changed,
        );
        game.redraw();
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              label: l10n.playStartHere,
              child: SizedBox(
                key: const Key('traceBoard'),
                width: side,
                height: side,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.colors.board,
                    borderRadius: BorderRadius.circular(side * 0.06),
                    border: Border.all(color: tokens.outline),
                  ),
                  child: IgnorePointer(
                    ignoring: !_active,
                    child: GameWidget(game: game),
                  ),
                ),
              ),
            ),
            if (access.scanning) ...[
              const SizedBox(height: 8),
              ScanTarget(
                onActivate: _active && !_progress.complete ? _step : null,
                borderRadius: BorderRadius.circular(props.targetSize * 0.3),
                child: SizedBox(
                  key: const Key('traceStep'),
                  height: props.targetSize,
                  child: FilledButton.icon(
                    onPressed: _active && !_progress.complete ? _step : null,
                    icon: const Icon(Icons.gesture),
                    label: Text(l10n.playTraceStep(props.genderArg)),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
