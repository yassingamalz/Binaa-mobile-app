import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Soft rays and sparkles around a world icon (references BK-032_05 and
/// _03, BK-034): short rounded strokes on both sides of the icon and two
/// small four-point sparkles, in the world's accent colour.
///
/// BK-095: everything is painted inside this widget's box; the icon is
/// drawn at [iconShare] of the box in the middle and the rays use the ring
/// around it, so they never leave the tile or touch its title.
///
/// Decorative only: painted in standard mode, hidden in low-stimulation and
/// high-contrast mode (no extra visual noise; the icon then uses the whole
/// box). Symmetric, so it needs no RTL mirroring.
class WorldRays extends StatelessWidget {
  const WorldRays({
    super.key,
    required this.color,
    required this.child,
    this.iconShare = 0.74,
  });

  /// Accent colour of the world.
  final Color color;

  /// The world icon.
  final Widget child;

  /// Size of the icon as a share of the box.
  final double iconShare;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    if (tokens.mode != BenaaThemeMode.standard) return child;
    return CustomPaint(
      painter: _RaysPainter(color, iconShare),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: iconShare,
          heightFactor: iconShare,
          child: child,
        ),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color, this.iconShare);

  final Color color;
  final double iconShare;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = size.shortestSide;
    final center = size.center(Offset.zero);
    final strokeWidth = math.max(unit * 0.04, 1.5);
    final stroke = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    // Rays in the ring between the icon and the box edge (minus the round
    // stroke caps), a little above the middle (the icons sit low).
    final rx = size.width / 2;
    final ry = size.height / 2;
    final inner = iconShare * 0.98;
    const angles = [-38.0, -8.0, 22.0];
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < angles.length; i++) {
        final a = angles[i] * math.pi / 180;
        final dir = Offset(side * math.cos(a), math.sin(a));
        final start = inner + (i == 1 ? 0.03 : 0);
        final end = 1 - strokeWidth / unit - (i == 1 ? 0 : 0.05);
        if (end <= start) continue;
        canvas.drawLine(
          center + Offset(dir.dx * rx * start, dir.dy * ry * start),
          center + Offset(dir.dx * rx * end, dir.dy * ry * end),
          stroke,
        );
      }
    }
    // Two sparkles: top start and lower end, inside the box.
    final fill = Paint()..color = color.withValues(alpha: 0.55);
    _sparkle(canvas, center + Offset(-rx * 0.66, -ry * 0.8), unit * 0.06, fill);
    _sparkle(canvas, center + Offset(rx * 0.72, ry * 0.72), unit * 0.045, fill);
  }

  void _sparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final w = r * 0.28;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + w * 0.4, c.dy - w * 0.4, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + w * 0.4, c.dy + w * 0.4, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - w * 0.4, c.dy + w * 0.4, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - w * 0.4, c.dy - w * 0.4, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.iconShare != iconShare;
}

/// Painted sky of the training card (BK-034): sky gradient and soft clouds
/// drawn in code. The clouds gather on the end side (the mascot side);
/// the start side stays calm behind the text.
class PaintedSky extends StatelessWidget {
  const PaintedSky({super.key});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: DecoratedBox(
          // Standard mode only (the card is flat in the other modes); the
          // sky has no mode token yet.
          decoration: const BoxDecoration(gradient: BenaaGradients.paintedSky),
          child: CustomPaint(
            painter: _CloudsPainter(
              mirror: rtl,
              color: BenaaTokens.of(context).surfaceCard,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _CloudsPainter extends CustomPainter {
  _CloudsPainter({required this.mirror, required this.color});

  /// Geometry is drawn for the mascot on the right (LTR end side) and
  /// mirrored in RTL.
  final bool mirror;

  /// Cloud colour (card surface).
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final h = size.height;
    final w = size.width;
    _cloud(canvas, Offset(w * 0.93, h * 0.22), h * 0.11, 0.9);
    _cloud(canvas, Offset(w * 0.62, h * 0.12), h * 0.08, 0.75);
    _cloud(canvas, Offset(w * 0.78, h * 0.48), h * 0.07, 0.6);
    _cloud(canvas, Offset(w * 0.40, h * 0.30), h * 0.06, 0.45);
    canvas.restore();
  }

  /// A soft cloud of overlapping circles with a flat base.
  void _cloud(Canvas canvas, Offset c, double r, double alpha) {
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12);
    final path = Path()
      ..addOval(
        Rect.fromCircle(
          center: c + Offset(-r * 1.1, r * 0.25),
          radius: r * 0.7,
        ),
      )
      ..addOval(Rect.fromCircle(center: c, radius: r))
      ..addOval(
        Rect.fromCircle(center: c + Offset(r * 1.0, r * 0.2), radius: r * 0.78),
      )
      ..addOval(
        Rect.fromCircle(center: c + Offset(r * 1.8, r * 0.45), radius: r * 0.5),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            c.dx - r * 1.7,
            c.dy + r * 0.2,
            c.dx + r * 2.2,
            c.dy + r * 0.95,
          ),
          Radius.circular(r * 0.4),
        ),
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CloudsPainter oldDelegate) =>
      oldDelegate.mirror != mirror || oldDelegate.color != color;
}
