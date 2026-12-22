import 'dart:math' as math;

import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../play/activity_catalog.dart';

/// Card picture of a path game (BK-131, C29): the line to follow with its
/// green start dot (`ENG.TRACE`), or the character, a winding way and the
/// goal (`ENG.MAZE`). Drawn with the engine's own shapes and colours.
///
/// The first of the activity's `paths` is the one on the card.
class PathCardPicture extends StatelessWidget {
  const PathCardPicture({super.key, required this.activity});

  final LoadedActivity activity;

  static bool handles(LoadedActivity activity) =>
      activity.preset is TracePreset || activity.preset is MazePreset;

  @override
  Widget build(BuildContext context) {
    final colors = PathColors.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        if (activity.preset is TracePreset) {
          final side = math.min(box.maxWidth, box.maxHeight);
          final shape =
              traceShapeWire[TracePreset.params(activity.config).paths.first]!;
          // A line goes across the card.
          final wide = lineShapes.contains(shape)
              ? math.min(box.maxWidth, side * 1.6)
              : side;
          return Center(
            child: CustomPaint(
              key: const Key('cardPath'),
              size: Size(wide, side),
              painter: _PathPainter(
                points: shapePoints(
                  shape,
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
                colors: colors,
                width: side * 0.1,
                traced: 0.45,
              ),
            ),
          );
        }
        final maze = MazePreset.params(activity.config);
        final side = math.min(box.maxHeight * 0.7, box.maxWidth * 0.32);
        Widget thing(String id, int i) => ItemPicture(
          key: Key('cardItem_$i'),
          item: activity.content.item(id),
          size: side,
          assetRoot: contentAssetRoot,
        );
        final fromRight = maze.startAtRight;
        final row = [
          thing(maze.character, 0),
          Expanded(
            child: CustomPaint(
              key: const Key('cardPath'),
              size: Size.infinite,
              painter: _PathPainter(
                points: _winding(maze.cols, fromRight: fromRight),
                colors: colors,
                width: side * 0.13,
                traced: 0,
                startDot: false,
              ),
            ),
          ),
          thing(maze.goal, 1),
        ];
        return Center(
          child: SizedBox(
            height: side * 1.5,
            // The maze is not mirrored: its start corner is in the config.
            child: Row(
              textDirection: TextDirection.ltr,
              children: fromRight ? row.reversed.toList() : row,
            ),
          ),
        );
      },
    );
  }

  /// A way with right angles; a wider maze has more bends.
  static List<Offset> _winding(int cols, {required bool fromRight}) {
    final bends = cols > 5 ? 4 : 2;
    final out = <Offset>[const Offset(0.1, 0.5)];
    for (var i = 1; i <= bends; i++) {
      final x = 0.1 + 0.8 * i / (bends + 1);
      out
        ..add(Offset(x, out.last.dy))
        ..add(Offset(x, i == bends ? 0.5 : (i.isOdd ? 0.2 : 0.8)));
    }
    out.add(const Offset(0.9, 0.5));
    return [for (final p in out) fromRight ? Offset(1 - p.dx, p.dy) : p];
  }
}

/// Dots along [points] (unit square), the first part already drawn, and
/// the start dot.
class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.points,
    required this.colors,
    required this.width,
    required this.traced,
    this.startDot = true,
  });

  final List<Offset> points;
  final PathColors colors;
  final double width;

  /// Share of the path that is already drawn (0–1).
  final double traced;
  final bool startDot;

  @override
  void paint(Canvas canvas, Size size) {
    final line = [
      for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
    ];
    final dots = resample(line, width * 1.6);
    final done = (dots.length * traced).round();
    final paint = Paint()..color = colors.guide;
    for (final p in dots.skip(done)) {
      canvas.drawCircle(p, width * 0.36, paint);
    }
    if (done > 1) {
      final fine = resample(line, width * 0.2);
      final path = Path()..moveTo(line.first.dx, line.first.dy);
      for (final p in fine.take((fine.length * traced).round())) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (startDot) {
      canvas
        ..drawCircle(line.first, width * 1.25, Paint()..color = colors.board)
        ..drawCircle(line.first, width, Paint()..color = colors.start);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.points != points ||
      old.colors.ink != colors.ink ||
      old.colors.guide != colors.guide ||
      old.width != width;
}
