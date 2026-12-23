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
import 'trace.dart' show FingerTrail, PathColors;

/// How the child moves the character (catalog §4.2 #22 `input`).
enum MazeInput {
  /// The finger on the maze: dragging and tapping both work (BK-148).
  drag('drag'),

  /// The same as [drag]; kept for the activities that say so.
  tap('tap'),

  /// Arrow buttons only.
  pad('pad');

  const MazeInput(this.wire);
  final String wire;

  static MazeInput? fromWire(String value) {
    for (final i in values) {
      if (i.wire == value) return i;
    }
    return null;
  }
}

/// One trial of `ENG.MAZE`: one generated maze.
class MazeTrial extends Trial {
  const MazeTrial({
    required this.characterItemId,
    required this.goalItemId,
    required this.cols,
    required this.rows,
    required this.seed,
    required this.startAtRight,
    required this.input,
  });

  final String characterItemId;
  final String goalItemId;
  final int cols;
  final int rows;

  /// Seed of the maze: the same trial always draws the same maze.
  final int seed;
  final bool startAtRight;
  final MazeInput input;

  @override
  String get itemId => characterItemId;

  Maze buildMaze() =>
      Maze.generate(cols, rows, Random(seed), startAtRight: startAtRight);
}

/// Parsed `engineParams` of `ENG.MAZE`.
typedef MazeParams = ({
  int cols,
  int rows,
  bool startAtRight,
  MazeInput input,
  String character,
  String goal,
});

/// #22 Visual maze (`ENG.MAZE`, family F5 Path, D3 Flame).
///
/// The child guides a character from the start to the goal. Walls stop
/// the character with no penalty; dead ends and wall contacts are only
/// counted in the option the play area reports (`goal;dead=1;walls=2`).
/// Mazes are spatial and never mirrored in Arabic (catalog §2.8): the
/// start corner is a config value.
class MazePreset extends EnginePreset<MazeTrial> {
  const MazePreset();

  static final EngineId id = EngineId('ENG.MAZE');

  /// Option prefix of a maze the child finished.
  static const String goal = 'goal';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F5_PATH';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.PLN'), SkillId('VIS.SPA')};

  static MazeParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final corner = r.optString('startCorner') ?? 'top_left';
    if (corner != 'top_left' && corner != 'top_right') {
      throw r.error('startCorner', 'expected top_left or top_right');
    }
    final input = MazeInput.fromWire(r.optString('input') ?? 'tap');
    if (input == null) throw r.error('input', 'expected drag, tap or pad');
    return (
      cols: r.integer('cols', min: 3, max: 8),
      rows: r.integer('rows', min: 3, max: 8),
      startAtRight: corner == 'top_right',
      input: input,
      character: r.string('character'),
      goal: r.string('goal'),
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    for (final (field, itemId) in [
      ('character', p.character),
      ('goal', p.goal),
    ]) {
      if (!content.items.any((i) => i.itemId == itemId)) {
        throw ActivityDataException(
          'engineParams.$field',
          'item "$itemId" is not in the content set',
        );
      }
    }
    if (p.character == p.goal) {
      throw ActivityDataException(
        'engineParams.goal',
        'the goal must differ from the character',
      );
    }
  }

  @override
  List<MazeTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    return [
      for (var i = 0; i < config.questionCount; i++)
        MazeTrial(
          characterItemId: p.character,
          goalItemId: p.goal,
          cols: p.cols,
          rows: p.rows,
          seed: random.nextInt(1 << 30),
          startAtRight: p.startAtRight,
          input: p.input,
        ),
    ];
  }

  static String optionOf({int deadEnds = 0, int walls = 0}) =>
      '$goal;dead=$deadEnds;walls=$walls';

  @override
  TrialResponse evaluate(MazeTrial trial, String optionId) =>
      optionId.split(';').first == goal
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect('dead_end_entered');

  @override
  String answerOf(MazeTrial trial) => goal;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      MazePlayArea(
        key: ValueKey(props.trial),
        props: props,
        trial: props.trial as MazeTrial,
      );
}

/// What the maze canvas shows, updated from the widget.
class MazeLook {
  MazeLook({required this.colors});

  PathColors colors;

  /// Cells lit as a hint (next step, a stretch, or the whole way).
  List<Cell> lit = const [];
}

/// The Flame game of `ENG.MAZE`; paused, one frame per change (§2.4).
class MazeGame extends FlameGame {
  MazeGame({
    required this.walk,
    required this.look,
    required this.input,
    required this.onCell,
  }) {
    paused = true;
  }

  final MazeWalk walk;
  final MazeLook look;
  final MazeInput input;

  /// The finger tapped [cell] or was dragged into it.
  final ValueChanged<Cell> onCell;

  @override
  Color backgroundColor() => look.colors.board.withValues(alpha: 0);

  @override
  Future<void> onLoad() async {
    await add(_MazeSurface(this));
    unawaited(mounted.then((_) => _firstFrame()));
  }

  /// Puts the board in the tree before the first paint. Flame does that on
  /// an update, and a paused game never gets one: without this the board
  /// stays empty and takes no touch until something rebuilds the play area.
  void _firstFrame() => isAttached ? redraw() : update(0);

  /// Draws one new frame.
  void redraw() => stepEngine();
}

class _MazeSurface extends PositionComponent with TapCallbacks, DragCallbacks {
  _MazeSurface(this.game);

  final MazeGame game;

  Maze get maze => game.walk.maze;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  double get _cw => size.x / maze.cols;
  double get _ch => size.y / maze.rows;

  Cell? _cellAt(Vector2 p) {
    final c = (col: (p.x / _cw).floor(), row: (p.y / _ch).floor());
    return maze.inside(c) ? c : null;
  }

  Offset _centre(Cell c) => Offset((c.col + 0.5) * _cw, (c.row + 0.5) * _ch);

  @override
  bool containsLocalPoint(Vector2 point) => true;

  /// The cell the dragging finger was in last: a wall is touched once, not
  /// at every small movement along it.
  Cell? _last;

  final FingerTrail _finger = FingerTrail();

  @override
  void onTapUp(TapUpEvent event) {
    if (game.input == MazeInput.pad) return;
    final c = _cellAt(event.localPosition);
    if (c != null) game.onCell(c);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _last = null;
    _finger.start(event);
    _dragTo(event.localPosition);
  }

  /// A quick finger skips cells: the way between two touches is walked in
  /// steps smaller than a cell.
  @override
  void onDragUpdate(DragUpdateEvent event) {
    final from = _finger.at;
    final way = _finger.move(event) - from;
    final steps = max(1, (way.length / (min(_cw, _ch) * 0.25)).ceil());
    for (var i = 1; i <= steps; i++) {
      _dragTo(from + way * (i / steps));
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _last = null;
  }

  void _dragTo(Vector2 at) {
    if (game.input == MazeInput.pad) return;
    final c = _cellAt(at);
    if (c == null || c == _last) return;
    _last = c;
    if (c != game.walk.position) game.onCell(c);
  }

  @override
  void render(Canvas canvas) {
    final c = game.look.colors;
    final lit = game.look.lit;
    final light = Paint()..color = c.hint.withValues(alpha: 0.45);
    for (final cell in lit) {
      canvas.drawCircle(_centre(cell), min(_cw, _ch) * 0.2, light);
    }
    // The goal cell.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          maze.goal.col * _cw + _cw * 0.08,
          maze.goal.row * _ch + _ch * 0.08,
          _cw * 0.84,
          _ch * 0.84,
        ),
        Radius.circular(min(_cw, _ch) * 0.2),
      ),
      Paint()..color = c.start.withValues(alpha: 0.25),
    );
    final wall = Paint()
      ..color = c.wall
      ..strokeWidth = max(3, min(_cw, _ch) * 0.08)
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < maze.rows; row++) {
      for (var col = 0; col < maze.cols; col++) {
        final here = (col: col, row: row);
        final x = col * _cw;
        final y = row * _ch;
        final right = (col: col + 1, row: row);
        final below = (col: col, row: row + 1);
        if (col + 1 == maze.cols || !maze.isOpen(here, right)) {
          canvas.drawLine(Offset(x + _cw, y), Offset(x + _cw, y + _ch), wall);
        }
        if (row + 1 == maze.rows || !maze.isOpen(here, below)) {
          canvas.drawLine(Offset(x, y + _ch), Offset(x + _cw, y + _ch), wall);
        }
        if (col == 0) canvas.drawLine(Offset(x, y), Offset(x, y + _ch), wall);
        if (row == 0) canvas.drawLine(Offset(x, y), Offset(x + _cw, y), wall);
      }
    }
  }
}

/// Play area of `ENG.MAZE`: the Flame maze with the character and the
/// goal pictures on top, and arrow buttons for `pad` input and switch
/// access (BK-094).
class MazePlayArea extends StatefulWidget {
  const MazePlayArea({super.key, required this.props, required this.trial});

  final PlayAreaProps props;
  final MazeTrial trial;

  @override
  State<MazePlayArea> createState() => _MazePlayAreaState();
}

class _MazePlayAreaState extends State<MazePlayArea> {
  late final MazeWalk _walk = MazeWalk(widget.trial.buildMaze());
  MazeGame? _game;
  MazeLook? _look;
  bool _sent = false;

  bool get _active =>
      widget.props.phase == RunnerPhase.play ||
      widget.props.phase == RunnerPhase.modelling;

  void _after() {
    if (!mounted) return;
    _game?.redraw();
    if (_walk.atGoal && !_sent && _active) {
      _sent = true;
      widget.props.onChoose(
        MazePreset.optionOf(
          deadEnds: _walk.deadEndsEntered,
          walls: _walk.wallContacts,
        ),
      );
    }
    setState(() {});
  }

  void _toCell(Cell c) {
    if (!_active) return;
    _walk.moveTo(c);
    _after();
  }

  void _move(MazeMove m) {
    if (!_active) return;
    _walk.move(m);
    _after();
  }

  List<Cell> _lit() {
    final level = widget.props.hintLevel;
    if (_walk.atGoal) return const [];
    final way = _walk.maze.solution(_walk.position);
    if (widget.props.phase == RunnerPhase.modelling) return way.sublist(1);
    if (level >= 3) return way.sublist(1, min(way.length, 4));
    if (level >= 2) return way.sublist(1, 2);
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final props = widget.props;
    final access = MotorAccessScope.of(context);
    final trial = widget.trial;
    final maze = _walk.maze;
    final showPad = trial.input == MazeInput.pad || access.scanning;
    final look = _look ??= MazeLook(colors: PathColors.of(context));
    look
      ..colors = PathColors.of(context)
      ..lit = _lit();
    final game = _game ??= MazeGame(
      walk: _walk,
      look: look,
      input: trial.input,
      onCell: _toCell,
    );
    game.redraw();
    return LayoutBuilder(
      builder: (context, box) {
        final pad = showPad ? props.targetSize * 3.2 : 0.0;
        final wide = box.maxWidth > box.maxHeight;
        final availW = wide ? box.maxWidth - pad - 12 : box.maxWidth;
        final availH = wide ? box.maxHeight : box.maxHeight - pad - 12;
        // Square cells, as big as the space allows.
        final cell = max(0.0, min(availW / maze.cols, availH / maze.rows));
        final w = cell * maze.cols;
        final h = cell * maze.rows;
        // The pictures have an empty edge of their own, so they may be as
        // big as the cell (BK-149, C85).
        Widget token(Cell at, String itemId, Key key) => AnimatedPositioned(
          key: key,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : BinaaMotion.short,
          left: at.col * cell,
          top: at.row * cell,
          width: cell,
          height: cell,
          child: IgnorePointer(
            child: FaceView(
              face: ItemFace(itemId, scale: 0.95),
              size: cell,
              props: props,
            ),
          ),
        );
        final board = Directionality(
          // Mazes are never mirrored (catalog §2.8).
          textDirection: TextDirection.ltr,
          child: SizedBox(
            key: const Key('mazeBoard'),
            width: w,
            height: h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: look.colors.board,
                borderRadius: BorderRadius.circular(cell * 0.12),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !_active || trial.input == MazeInput.pad,
                      child: GameWidget(game: game),
                    ),
                  ),
                  token(maze.goal, trial.goalItemId, const Key('mazeGoal')),
                  token(
                    _walk.position,
                    trial.characterItemId,
                    const Key('mazeCharacter'),
                  ),
                ],
              ),
            ),
          ),
        );
        final children = [
          board,
          if (showPad) ...[
            const SizedBox(width: 12, height: 12),
            _DirectionPad(
              size: props.targetSize,
              enabled: _active && !_walk.atGoal,
              hint: _nextMove(),
              onMove: _move,
            ),
          ],
        ];
        return Center(
          child: wide
              ? Row(mainAxisSize: MainAxisSize.min, children: children)
              : Column(mainAxisSize: MainAxisSize.min, children: children),
        );
      },
    );
  }

  /// The arrow of the next step, lit from hint 2 on.
  MazeMove? _nextMove() {
    if (widget.props.hintLevel < 2 &&
        widget.props.phase != RunnerPhase.modelling) {
      return null;
    }
    final next = _walk.nextOnWay;
    if (next == null) return null;
    for (final m in MazeMove.values) {
      if (_walk.position.col + m.dc == next.col &&
          _walk.position.row + m.dr == next.row) {
        return m;
      }
    }
    return null;
  }
}

/// Four arrow buttons in their real directions (never mirrored).
class _DirectionPad extends StatelessWidget {
  const _DirectionPad({
    required this.size,
    required this.enabled,
    required this.hint,
    required this.onMove,
  });

  final double size;
  final bool enabled;
  final MazeMove? hint;
  final ValueChanged<MazeMove> onMove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    Widget arrow(MazeMove m, IconData icon, String label) {
      final lit = hint == m;
      return ScanTarget(
        onActivate: enabled ? () => onMove(m) : null,
        borderRadius: BorderRadius.circular(size * 0.3),
        child: SizedBox(
          width: size,
          height: size,
          child: Semantics(
            button: true,
            label: label,
            child: IconButton.filled(
              key: Key('mazeMove_${m.name}'),
              tooltip: label,
              onPressed: enabled ? () => onMove(m) : null,
              style: IconButton.styleFrom(
                backgroundColor: lit ? palette.hintGlow : tokens.primary,
                foregroundColor: tokens.onPrimary,
              ),
              icon: Icon(icon, size: size * 0.55),
            ),
          ),
        ),
      );
    }

    final gap = SizedBox(width: size * 0.1, height: size * 0.1);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(MazeMove.up, Icons.arrow_upward, l10n.playMoveUp),
          gap,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              arrow(MazeMove.left, Icons.arrow_back, l10n.playMoveLeft),
              SizedBox(width: size * 1.1),
              arrow(MazeMove.right, Icons.arrow_forward, l10n.playMoveRight),
            ],
          ),
          gap,
          arrow(MazeMove.down, Icons.arrow_downward, l10n.playMoveDown),
        ],
      ),
    );
  }
}
