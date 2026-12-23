import 'dart:math';

import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shapes', () {
    test('every shape stays inside the unit square', () {
      for (final shape in TraceShape.values) {
        for (final p in shapePoints(shape)) {
          expect(p.dx, inInclusiveRange(0, 1), reason: '$shape');
          expect(p.dy, inInclusiveRange(0, 1), reason: '$shape');
        }
      }
    });

    test('line shapes start at the right in Arabic (§2.8)', () {
      for (final shape in lineShapes) {
        expect(shapePoints(shape).first.dx, lessThan(0.5));
        expect(shapePoints(shape, rtl: true).first.dx, greaterThan(0.5));
      }
      // Closed shapes are not mirrored.
      expect(
        shapePoints(TraceShape.circle, rtl: true),
        shapePoints(TraceShape.circle),
      );
    });
  });

  group('TraceProgress', () {
    TraceProgress line() =>
        TraceProgress(shapePoints(TraceShape.line), tolerance: 0.08);

    test('drawing starts only at the start dot', () {
      final t = line();
      expect(t.down(const Offset(0.5, 0.5)), isFalse);
      expect(t.wrongStarts, 1);
      expect(t.down(t.next), isTrue);
    });

    test('following the line completes it', () {
      final t = line()..down(const Offset(0.14, 0.5));
      for (var x = 0.14; x <= 0.87; x += 0.02) {
        t.move(Offset(x, 0.5));
      }
      expect(t.complete, isTrue);
      expect(t.offPath, 0);
      expect(t.done, 1);
    });

    test('leaving the line counts one excursion and waits', () {
      final t = line()..down(const Offset(0.14, 0.5));
      t
        ..move(const Offset(0.2, 0.5))
        ..move(const Offset(0.3, 0.9))
        ..move(const Offset(0.4, 0.9))
        ..move(const Offset(0.6, 0.9));
      expect(t.offPath, 1);
      final reached = t.reached;
      expect(t.complete, isFalse);
      // Lifting keeps the progress.
      t.up();
      expect(t.reached, reached);
    });

    test('switch steps finish the path in eight steps or fewer', () {
      for (final shape in TraceShape.values) {
        final t = TraceProgress(shapePoints(shape), tolerance: 0.08);
        var steps = 0;
        while (!t.complete) {
          t.step();
          steps++;
        }
        expect(steps, lessThanOrEqualTo(8), reason: '$shape');
      }
    });
  });

  group('Maze', () {
    test('the same seed gives the same maze', () {
      final a = Maze.generate(6, 5, Random(7));
      final b = Maze.generate(6, 5, Random(7));
      expect(a.solution(a.start), b.solution(b.start));
    });

    test('every cell can be reached (a perfect maze)', () {
      final m = Maze.generate(8, 8, Random(3));
      for (var r = 0; r < 8; r++) {
        for (var c = 0; c < 8; c++) {
          final way = m.solution((col: c, row: r));
          expect(way.last, m.goal);
        }
      }
    });

    test('start corner from the activity', () {
      final m = Maze.generate(4, 4, Random(1), startAtRight: true);
      expect(m.start, (col: 3, row: 0));
      expect(m.goal, (col: 0, row: 3));
    });

    test('walls stop the walk and are only counted', () {
      final m = Maze.generate(5, 5, Random(9));
      final walk = MazeWalk(m);
      // Up from the top row is always a wall.
      expect(walk.move(MazeMove.up), isFalse);
      expect(walk.wallContacts, 1);
      expect(walk.position, m.start);
    });

    test('following the way reaches the goal', () {
      final m = Maze.generate(7, 6, Random(4));
      final walk = MazeWalk(m);
      var guard = 0;
      while (!walk.atGoal && guard++ < 100) {
        expect(walk.moveTo(walk.nextOnWay!), isTrue);
      }
      expect(walk.atGoal, isTrue);
      expect(walk.wallContacts, 0);
      expect(walk.deadEndsEntered, 0);
    });
  });

  test('a far cell of the same open corridor is reached in one go (C67)', () {
    var corridors = 0;
    for (var seed = 0; seed < 30; seed++) {
      final maze = Maze.generate(5, 5, Random(seed));
      final way = maze.solution(maze.start);
      final (a, b) = (way[1], way[2]);
      final straight = (b.col == maze.start.col) || (b.row == maze.start.row);
      final walk = MazeWalk(maze);
      expect(walk.moveTo(b), straight, reason: 'seed $seed');
      expect(walk.position, straight ? b : maze.start);
      expect(walk.wallContacts, 0);
      if (straight) corridors++;
      // The goal itself: the child still has to find the way.
      final other = MazeWalk(maze);
      if (a.col != maze.goal.col && a.row != maze.goal.row) {
        other.moveTo(maze.goal);
        expect(other.position, maze.start);
      }
    }
    expect(corridors, greaterThan(0));
  });
}
