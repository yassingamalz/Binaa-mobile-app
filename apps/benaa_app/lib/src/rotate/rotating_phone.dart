import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// A phone drawn with the design tokens that turns from portrait to
/// landscape, with two curved arrows showing the way (BK-109).
///
/// One cycle of [animation] (0 → 1): portrait with the arrows, a calm
/// quarter turn, landscape for a moment, then the phone fades and comes
/// back upright. No flashing, no bounce.
class RotatingPhone extends StatelessWidget {
  const RotatingPhone({super.key, required this.animation, required this.size});

  /// One cycle in the standard and high-contrast modes.
  static const Duration period = Duration(milliseconds: 3600);

  /// One cycle in low-stimulation mode: the same turn, slower.
  static const Duration calmPeriod = Duration(milliseconds: 6000);

  /// The picture shown when "reduce motion" is on: portrait with the
  /// arrows.
  static const double stillValue = 0.1;

  final Animation<double> animation;

  /// Width and height of the square box.
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return SizedBox.square(
      dimension: size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PhonePainter(animation: animation, tokens: tokens),
        ),
      ),
    );
  }
}

/// Turn angle, phone opacity and arrow opacity at [t] of the cycle.
({double angle, double phone, double arrows}) rotatingPhoneFrame(double t) {
  double ramp(double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);
  const quarter = -math.pi / 2;
  if (t < 0.2) return (angle: 0, phone: 1, arrows: 1);
  if (t < 0.55) {
    return (
      angle: quarter * Curves.easeInOut.transform(ramp(0.2, 0.55)),
      phone: 1,
      arrows: 1,
    );
  }
  if (t < 0.85) {
    return (angle: quarter, phone: 1, arrows: 1 - ramp(0.55, 0.62));
  }
  if (t < 0.92) return (angle: quarter, phone: 1 - ramp(0.85, 0.92), arrows: 0);
  final back = ramp(0.92, 1);
  return (angle: 0, phone: back, arrows: back);
}

class _PhonePainter extends CustomPainter {
  _PhonePainter({required this.animation, required this.tokens})
    : super(repaint: animation);

  final Animation<double> animation;
  final BenaaTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = size.center(Offset.zero);
    final frame = rotatingPhoneFrame(animation.value);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;

    if (frame.arrows > 0) {
      _paintArrows(
        canvas,
        center,
        s,
        (highContrast ? tokens.ink : tokens.tertiary).withValues(
          alpha: frame.arrows,
        ),
      );
    }
    if (frame.phone <= 0) return;

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(frame.angle);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 0.34 * s, height: 0.6 * s),
      Radius.circular(0.06 * s),
    );
    final alpha = frame.phone;
    canvas
      ..drawRRect(
        body.shift(Offset(0, 0.015 * s)),
        Paint()
          ..color = tokens.primaryDark.withValues(
            alpha: (highContrast ? 0 : 0.12) * alpha,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawRRect(
        body,
        Paint()..color = tokens.surfaceCard.withValues(alpha: alpha),
      )
      ..drawRRect(
        body.deflate(0.03 * s),
        Paint()..color = tokens.surfaceTint.withValues(alpha: alpha),
      )
      ..drawRRect(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.03 * s, 3)
          ..color = (highContrast ? tokens.ink : tokens.primary).withValues(
            alpha: alpha,
          ),
      )
      // Speaker slot at the top of the phone.
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -0.255 * s),
            width: 0.08 * s,
            height: 0.012 * s,
          ),
          Radius.circular(0.01 * s),
        ),
        Paint()
          ..color = (highContrast ? tokens.ink : tokens.primary).withValues(
            alpha: alpha,
          ),
      );
    // A puzzle piece on the screen: the games are waiting.
    final icon = Icons.extension_rounded;
    final iconSize = 0.17 * s;
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: iconSize,
          color: (highContrast ? tokens.ink : tokens.secondary).withValues(
            alpha: alpha,
          ),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, Offset(-painter.width / 2, -painter.height / 2))
      ..dispose();
    canvas.restore();
  }

  /// Two arcs turning anticlockwise (right side up, left side down), like
  /// the phone.
  void _paintArrows(Canvas canvas, Offset center, double s, Color color) {
    final radius = 0.45 * s;
    final stroke = math.max(0.035 * s, 3.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (final start in const [-0.2, math.pi - 0.2]) {
      const sweep = -1.0;
      canvas.drawArc(rect, start, sweep, false, paint);
      final end = start + sweep;
      final tip = center + Offset(math.cos(end), math.sin(end)) * radius;
      // Direction of travel at the end of the arc (decreasing angle).
      final dir = Offset(math.sin(end), -math.cos(end));
      final normal = Offset(-dir.dy, dir.dx);
      final head = 0.07 * s;
      final path = Path()
        ..moveTo(tip.dx + dir.dx * head, tip.dy + dir.dy * head)
        ..lineTo(
          tip.dx + normal.dx * head * 0.75,
          tip.dy + normal.dy * head * 0.75,
        )
        ..lineTo(
          tip.dx - normal.dx * head * 0.75,
          tip.dy - normal.dy * head * 0.75,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_PhonePainter oldDelegate) =>
      oldDelegate.tokens != tokens || oldDelegate.animation != animation;
}
