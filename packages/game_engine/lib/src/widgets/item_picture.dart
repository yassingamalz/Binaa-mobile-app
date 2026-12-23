import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../content_set.dart';
import 'drawing_view.dart';

/// Draws one content item: a shape painted in code, or a picture of the
/// content bundle. A missing picture shows a labelled grey placeholder
/// with its path (development only; placeholders never ship, CLAUDE.md
/// §7). Content pictures are never mirrored in RTL (catalog §2.8).
class ItemPicture extends StatelessWidget {
  const ItemPicture({
    super.key,
    required this.item,
    required this.size,
    this.assetRoot = '',
  });

  final ContentItem item;
  final double size;

  /// Folder of the content bundle inside the app assets, e.g.
  /// `assets/content/`.
  final String assetRoot;

  @override
  Widget build(BuildContext context) {
    final visual = item.visual;
    return SizedBox.square(
      dimension: size,
      child: switch (visual) {
        ShapeVisual() => CustomPaint(
          painter: ShapePainter(
            shape: visual.shape,
            color: BinaaPlayPalette.of(BinaaTokens.of(context))
                .itemColor(visual.color.name),
            palette: BinaaPlayPalette.of(BinaaTokens.of(context)),
            glossy: BinaaTokens.of(context).mode == BinaaThemeMode.standard,
          ),
        ),
        DrawingVisual(:final drawing) => DrawingView(
          drawing: drawing,
          crop: true,
        ),
        ImageVisual() => Image.asset(
          '$assetRoot${visual.path}',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stack) =>
              _Placeholder(label: visual.path),
        ),
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      key: const Key('itemPlaceholder'),
      color: tokens.placeholder,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      child: Text(
        label,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(color: tokens.onPlaceholder, fontSize: 10),
      ),
    );
  }
}

/// Paints a [DrawnShape] centred in its box, with a soft highlight in
/// standard mode (the glossy look of the reference objects).
class ShapePainter extends CustomPainter {
  ShapePainter({
    required this.shape,
    required this.color,
    required this.palette,
    required this.glossy,
  });

  final DrawnShape shape;
  final Color color;
  final BinaaPlayPalette palette;
  final bool glossy;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final offset = Offset((size.width - s) / 2, (size.height - s) / 2);
    final path = shapePath(shape, s).shift(offset);
    final bounds = path.getBounds();
    final fill = Paint()..isAntiAlias = true;
    if (glossy) {
      fill.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, Colors.white, 0.18)!,
          color,
          Color.lerp(color, Colors.black, 0.16)!,
        ],
        stops: const [0, 0.55, 1],
      ).createShader(bounds);
    } else {
      fill.color = color;
    }
    canvas.drawPath(path, fill);
    if (glossy) {
      // Shine in the top start corner of the shape, clipped to it.
      canvas.save();
      canvas.clipPath(path);
      final shine = Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..isAntiAlias = true;
      canvas.drawOval(
        Rect.fromLTWH(
          bounds.left + bounds.width * 0.16,
          bounds.top + bounds.height * 0.1,
          bounds.width * 0.38,
          bounds.height * 0.22,
        ),
        shine,
      );
      canvas.restore();
    }
    final outline = palette.outline;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = outline == null ? s * 0.012 : math.max(2, s * 0.03)
        ..color = outline ?? palette.itemOutline
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(ShapePainter old) =>
      old.shape != shape ||
      old.color != color ||
      old.palette != palette ||
      old.glossy != glossy;
}

/// Outline of [shape] in a square of side [s] (8 % margin).
Path shapePath(DrawnShape shape, double s) {
  final m = s * 0.08;
  final r = Rect.fromLTWH(m, m, s - 2 * m, s - 2 * m);
  final c = r.center;
  switch (shape) {
    case DrawnShape.circle:
      return Path()..addOval(r.deflate(s * 0.02));
    case DrawnShape.square:
      return Path()..addRRect(
        RRect.fromRectAndRadius(r.deflate(s * 0.06), Radius.circular(s * 0.1)),
      );
    case DrawnShape.triangle:
      final top = Offset(c.dx, r.top + s * 0.02);
      final left = Offset(r.left, r.bottom - s * 0.06);
      final right = Offset(r.right, r.bottom - s * 0.06);
      return _rounded([top, right, left], s * 0.07);
    case DrawnShape.diamond:
      return _rounded([
        Offset(c.dx, r.top),
        Offset(r.right - s * 0.06, c.dy),
        Offset(c.dx, r.bottom),
        Offset(r.left + s * 0.06, c.dy),
      ], s * 0.06);
    case DrawnShape.star:
      final outer = r.width / 2;
      final inner = outer * 0.48;
      final points = <Offset>[];
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? outer : inner;
        final a = -math.pi / 2 + i * math.pi / 5;
        points.add(
          Offset(
            c.dx + radius * math.cos(a),
            c.dy + s * 0.04 + radius * math.sin(a),
          ),
        );
      }
      return _rounded(points, s * 0.035);
    case DrawnShape.heart:
      final w = r.width;
      final h = r.height;
      final x = r.left;
      final y = r.top + h * 0.06;
      return Path()
        ..moveTo(x + w / 2, y + h * 0.9)
        ..cubicTo(
          x + w * 0.1,
          y + h * 0.62,
          x - w * 0.02,
          y + h * 0.3,
          x + w * 0.2,
          y + h * 0.12,
        )
        ..cubicTo(
          x + w * 0.34,
          y + h * 0.02,
          x + w * 0.47,
          y + h * 0.1,
          x + w / 2,
          y + h * 0.24,
        )
        ..cubicTo(
          x + w * 0.53,
          y + h * 0.1,
          x + w * 0.66,
          y + h * 0.02,
          x + w * 0.8,
          y + h * 0.12,
        )
        ..cubicTo(
          x + w * 1.02,
          y + h * 0.3,
          x + w * 0.9,
          y + h * 0.62,
          x + w / 2,
          y + h * 0.9,
        )
        ..close();
  }
}

/// Polygon through [points] with corners rounded by [radius].
Path _rounded(List<Offset> points, double radius) {
  final path = Path();
  final n = points.length;
  for (var i = 0; i < n; i++) {
    final prev = points[(i - 1 + n) % n];
    final p = points[i];
    final next = points[(i + 1) % n];
    final a = p + _towards(p, prev, radius);
    final b = p + _towards(p, next, radius);
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
  }
  return path..close();
}

Offset _towards(Offset from, Offset to, double distance) {
  final d = to - from;
  final len = d.distance;
  if (len == 0) return Offset.zero;
  return d * (math.min(distance, len / 2) / len);
}
