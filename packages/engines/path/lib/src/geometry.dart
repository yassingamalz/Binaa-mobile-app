/// Pure geometry of the Path family (no Flutter widgets, no Flame): the
/// shapes to trace, tracing progress, and grid mazes. The Flame games only
/// draw these models and forward the finger to them, so the rules are
/// tested without a game loop.
library;

import 'dart:collection';
import 'dart:math';
import 'dart:ui' show Offset;

/// Shapes the trace engine draws in code (catalog §4.2 #11 `pathId`).
/// Letters and numerals need a stroke source from a teacher/specialist
/// (catalog Q19) and are not built yet.
enum TraceShape { line, zigzag, wave, circle, square, triangle }

/// Shapes that are written along a line: they start at the start edge
/// (right in Arabic, catalog §2.8).
const Set<TraceShape> lineShapes = {
  TraceShape.line,
  TraceShape.zigzag,
  TraceShape.wave,
};

/// The polyline of [shape] in the unit square (0–1), drawn from the
/// left; [rtl] starts line shapes on the right.
List<Offset> shapePoints(TraceShape shape, {bool rtl = false}) {
  const m = 0.14;
  List<Offset> points;
  switch (shape) {
    case TraceShape.line:
      points = const [Offset(m, 0.5), Offset(1 - m, 0.5)];
    case TraceShape.zigzag:
      points = [
        for (var i = 0; i <= 4; i++)
          Offset(m + i * (1 - 2 * m) / 4, i.isEven ? 0.68 : 0.32),
      ];
    case TraceShape.wave:
      points = [
        for (var i = 0; i <= 40; i++)
          Offset(m + i * (1 - 2 * m) / 40, 0.5 + 0.18 * sin(i / 40 * 2 * pi)),
      ];
    case TraceShape.circle:
      // Starts at the top and goes the way a clock's hands go.
      points = [
        for (var i = 0; i <= 48; i++)
          Offset(
            0.5 + 0.34 * sin(i / 48 * 2 * pi),
            0.5 - 0.34 * cos(i / 48 * 2 * pi),
          ),
      ];
    case TraceShape.square:
      points = const [
        Offset(0.2, 0.2),
        Offset(0.8, 0.2),
        Offset(0.8, 0.8),
        Offset(0.2, 0.8),
        Offset(0.2, 0.2),
      ];
    case TraceShape.triangle:
      points = const [
        Offset(0.5, 0.16),
        Offset(0.84, 0.8),
        Offset(0.16, 0.8),
        Offset(0.5, 0.16),
      ];
  }
  if (rtl && lineShapes.contains(shape)) {
    points = [for (final p in points) Offset(1 - p.dx, p.dy)];
  }
  return points;
}

/// [points] resampled every [step] along the line (unit coordinates).
List<Offset> resample(List<Offset> points, double step) {
  final out = <Offset>[points.first];
  var carry = 0.0;
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    final len = (b - a).distance;
    var t = step - carry;
    while (t <= len) {
      out.add(Offset.lerp(a, b, t / len)!);
      t += step;
    }
    carry = len - (t - step);
  }
  if ((out.last - points.last).distance > step * 0.25) out.add(points.last);
  return out;
}

/// Distance from [p] to the segment [a]–[b].
double segmentDistance(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

/// How far the child has traced one path. Coordinates are unit (0–1).
///
/// The finger moves the progress forward when it reaches the next
/// checkpoint within [tolerance]; leaving the line only counts an
/// excursion (`off_path`, a count, never a failure). Lifting the finger
/// keeps the progress: the child goes on from there.
class TraceProgress {
  TraceProgress(List<Offset> line, {required this.tolerance})
    : checkpoints = resample(line, 0.035);

  final List<Offset> checkpoints;

  /// Hit distance around the line (unit).
  double tolerance;

  int _reached = 0;
  bool _drawing = false;
  bool _away = false;
  int offPath = 0;
  int wrongStarts = 0;

  /// Index of the last checkpoint reached.
  int get reached => _reached;

  bool get complete => _reached >= checkpoints.length - 1;

  /// Share of the path done, 0–1.
  double get done => _reached / (checkpoints.length - 1);

  /// Where the child continues (the start dot before the first stroke).
  Offset get next => checkpoints[_reached];

  bool get drawing => _drawing;

  /// A finger touches at [p]: drawing starts only near [next].
  bool down(Offset p) {
    if (complete) return false;
    if ((p - next).distance <= tolerance * 1.4) {
      _drawing = true;
      _away = false;
      return true;
    }
    wrongStarts++;
    return false;
  }

  /// The finger moved to [p].
  void move(Offset p) {
    if (!_drawing || complete) return;
    var advanced = false;
    // Look a few checkpoints ahead so a fast finger is not lost.
    for (var k = _reached + 1; k < min(checkpoints.length, _reached + 5); k++) {
      if ((p - checkpoints[k]).distance <= tolerance) {
        _reached = k;
        advanced = true;
      }
    }
    if (advanced) {
      _away = false;
      return;
    }
    final a = checkpoints[_reached];
    final b = checkpoints[min(_reached + 1, checkpoints.length - 1)];
    final away = segmentDistance(p, a, b) > tolerance * 1.6;
    if (away && !_away) offPath++;
    _away = away;
  }

  void up() {
    _drawing = false;
    _away = false;
  }

  /// One step for switch access (BK-094): an eighth of the path.
  void step() {
    if (complete) return;
    final n = max(1, ((checkpoints.length - 1) / 8).ceil());
    _reached = min(checkpoints.length - 1, _reached + n);
  }

  /// The part already traced, for drawing.
  List<Offset> get tracedPoints => checkpoints.sublist(0, _reached + 1);
}

/// A cell of a grid maze (column, row).
typedef Cell = ({int col, int row});

/// A move on the maze (the child's real directions; mazes are never
/// mirrored, catalog §2.8).
enum MazeMove {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const MazeMove(this.dc, this.dr);
  final int dc;
  final int dr;
}

/// A perfect maze (one way between any two cells) generated from a
/// [Random], so the same seed always gives the same maze.
class Maze {
  Maze._(this.cols, this.rows, this._open, this.start, this.goal);

  /// Recursive backtracker on a [cols] × [rows] grid; start top-left,
  /// goal bottom-right (start corner from the activity, catalog §4.2 #22).
  factory Maze.generate(
    int cols,
    int rows,
    Random random, {
    bool startAtRight = false,
  }) {
    final open = <int>{};
    final seen = <Cell>{};
    final stack = <Cell>[];
    final first = (col: 0, row: 0);
    seen.add(first);
    stack.add(first);
    while (stack.isNotEmpty) {
      final c = stack.last;
      final options = [
        for (final m in MazeMove.values)
          if (_inside((col: c.col + m.dc, row: c.row + m.dr), cols, rows) &&
              !seen.contains((col: c.col + m.dc, row: c.row + m.dr)))
            (col: c.col + m.dc, row: c.row + m.dr),
      ];
      if (options.isEmpty) {
        stack.removeLast();
        continue;
      }
      final n = options[random.nextInt(options.length)];
      open.add(_edge(c, n, cols));
      seen.add(n);
      stack.add(n);
    }
    final start = startAtRight ? (col: cols - 1, row: 0) : (col: 0, row: 0);
    final goal = startAtRight
        ? (col: 0, row: rows - 1)
        : (col: cols - 1, row: rows - 1);
    return Maze._(cols, rows, open, start, goal);
  }

  final int cols;
  final int rows;
  final Set<int> _open;
  final Cell start;
  final Cell goal;

  static bool _inside(Cell c, int cols, int rows) =>
      c.col >= 0 && c.row >= 0 && c.col < cols && c.row < rows;

  static int _edge(Cell a, Cell b, int cols) {
    final ia = a.row * cols + a.col;
    final ib = b.row * cols + b.col;
    return ia < ib ? ia * 100000 + ib : ib * 100000 + ia;
  }

  bool inside(Cell c) => _inside(c, cols, rows);

  /// True when the child can go from [a] to the neighbour [b].
  bool isOpen(Cell a, Cell b) => _open.contains(_edge(a, b, cols));

  /// Open neighbours of [c].
  List<Cell> neighbours(Cell c) => [
    for (final m in MazeMove.values)
      if (inside((col: c.col + m.dc, row: c.row + m.dr)) &&
          isOpen(c, (col: c.col + m.dc, row: c.row + m.dr)))
        (col: c.col + m.dc, row: c.row + m.dr),
  ];

  /// The way from [from] to the goal (both included).
  List<Cell> solution(Cell from) {
    final prev = <Cell, Cell>{};
    final queue = Queue<Cell>()..add(from);
    final seen = {from};
    while (queue.isNotEmpty) {
      final c = queue.removeFirst();
      if (c == goal) break;
      for (final n in neighbours(c)) {
        if (seen.add(n)) {
          prev[n] = c;
          queue.add(n);
        }
      }
    }
    final path = [goal];
    while (path.last != from) {
      path.add(prev[path.last]!);
    }
    return path.reversed.toList();
  }

  /// Cells with one way in that are not the goal or the start.
  bool isDeadEnd(Cell c) =>
      c != goal && c != start && neighbours(c).length == 1;
}

/// The child's walk through a [Maze]: no penalty for walls, only counts
/// (`dead_end_entered`, `wall_contact`, catalog §4.2 #22).
class MazeWalk {
  MazeWalk(this.maze) : position = maze.start;

  final Maze maze;
  Cell position;
  final Set<Cell> _deadEnds = {};
  int wallContacts = 0;

  int get deadEndsEntered => _deadEnds.length;

  bool get atGoal => position == maze.goal;

  /// Moves one cell; false (and one wall contact) when a wall is there.
  bool move(MazeMove m) {
    if (atGoal) return false;
    final to = (col: position.col + m.dc, row: position.row + m.dr);
    if (!maze.inside(to) || !maze.isOpen(position, to)) {
      wallContacts++;
      return false;
    }
    position = to;
    if (maze.isDeadEnd(to)) _deadEnds.add(to);
    return true;
  }

  /// Moves towards the cell [to] (drag or tap): the next cell, or one
  /// farther along the same open corridor. False when a wall is in the way
  /// or [to] is somewhere else (the child still finds the way alone).
  bool moveTo(Cell to) {
    final dc = to.col - position.col;
    final dr = to.row - position.row;
    if ((dc == 0) != (dr == 0) && dc.abs() + dr.abs() > 1) {
      final step = MazeMove.values.firstWhere(
        (m) => m.dc == dc.sign && m.dr == dr.sign,
      );
      final cells = [
        for (var i = 0; i <= dc.abs() + dr.abs(); i++)
          (col: position.col + step.dc * i, row: position.row + step.dr * i),
      ];
      for (var i = 0; i + 1 < cells.length; i++) {
        if (!maze.isOpen(cells[i], cells[i + 1])) return false;
      }
      for (var i = 0; i + 1 < cells.length; i++) {
        move(step);
      }
      return true;
    }
    for (final m in MazeMove.values) {
      if (position.col + m.dc == to.col && position.row + m.dr == to.row) {
        return move(m);
      }
    }
    return false;
  }

  /// The next cell on the way to the goal (hint).
  Cell? get nextOnWay {
    final way = maze.solution(position);
    return way.length > 1 ? way[1] : null;
  }
}
