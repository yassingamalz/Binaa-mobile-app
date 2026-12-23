import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../drawing.dart';

/// The outline of [part] in units of the drawing.
Path drawingPartPath(DrawingPart part) {
  final path = Path();
  for (final shape in part.shapes) {
    switch (shape) {
      case RectShape(:final x, :final y, :final w, :final h, :final r):
        path.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
        );
      case EllipseShape(:final cx, :final cy, :final rx, :final ry):
        path.addOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: rx * 2,
            height: ry * 2,
          ),
        );
      case PathShape(:final steps):
        for (final PathStep(:command, numbers: n) in steps) {
          switch (command) {
            case 'M':
              path.moveTo(n[0], n[1]);
            case 'L':
              path.lineTo(n[0], n[1]);
            case 'Q':
              path.quadraticBezierTo(n[0], n[1], n[2], n[3]);
            case 'C':
              path.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
            default:
              path.close();
          }
        }
    }
  }
  return path;
}

/// The colour of [part] in the current mode.
Color drawingPartColor(DrawingPart part, BinaaTokens tokens) {
  final palette = BinaaPlayPalette.of(tokens);
  final base = switch (part.color) {
    DrawingColor.ink => tokens.ink,
    DrawingColor.white => palette.cardFill,
    final c => palette.itemColor(c.name),
  };
  if (part.tint == 0) return base;
  return Color.lerp(
    base,
    part.tint > 0 ? Colors.white : Colors.black,
    part.tint.abs(),
  )!;
}

/// Where a drawing sits in a box of [size]: as large as possible, centred.
({double scale, Offset offset}) drawingFit(
  Drawing drawing,
  Size size, {
  bool crop = false,
  Set<String>? only,
}) {
  final box = crop ? drawing.boxOf(only) : null;
  final w = box?.width ?? drawing.width;
  final h = box?.height ?? drawing.height;
  if (w <= 0 || h <= 0) return (scale: 0, offset: Offset.zero);
  // Room for the outline of a cropped part.
  final margin = crop ? size.shortestSide * 0.04 : 0.0;
  final scale = math.max(
    0.0,
    math.min((size.width - 2 * margin) / w, (size.height - 2 * margin) / h),
  );
  return (
    scale: scale,
    offset: Offset(
      (size.width - w * scale) / 2 - (box?.left ?? 0) * scale,
      (size.height - h * scale) / 2 - (box?.top ?? 0) * scale,
    ),
  );
}

/// Draws a [Drawing] (BK-130). Never mirrored in RTL (catalog §2.8).
class DrawingView extends StatelessWidget {
  const DrawingView({
    super.key,
    required this.drawing,
    this.fills,
    this.only,
    this.crop = false,
    this.ghost,
    this.highlight = const {},
    this.glow = 1,
    this.strongOutline = false,
  });

  final Drawing drawing;

  /// Colours the child gave to the parts; a part without one is white, as
  /// in a colouring book. Null = every part in its own colour.
  final Map<String, Color>? fills;

  /// Only these parts are drawn; null = all.
  final Set<String>? only;

  /// Zooms to the parts that are drawn instead of the whole picture.
  final bool crop;

  /// A part shown only as a dashed outline: its place.
  final String? ghost;

  /// Parts with a glowing outline (hints).
  final Set<String> highlight;

  /// Strength of that outline, 0–1 (a calm pulse).
  final double glow;

  /// Clear dark outlines, as in a colouring book.
  final bool strongOutline;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _DrawingPainter(view: this, tokens: tokens),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter({required this.view, required this.tokens});

  final DrawingView view;
  final BinaaTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = BinaaPlayPalette.of(tokens);
    final drawing = view.drawing;
    final fit = drawingFit(drawing, size, crop: view.crop, only: view.only);
    if (fit.scale <= 0) return;
    canvas
      ..save()
      ..translate(fit.offset.dx, fit.offset.dy)
      ..scale(fit.scale);
    // Line widths in dp, whatever the scale of the drawing.
    final unit = 1 / fit.scale;
    final side = size.shortestSide;
    final outline = palette.outline;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth =
          unit *
          (view.strongOutline || outline != null
              ? math.max(1.5, side * 0.012)
              : math.max(1, side * 0.008))
      ..color =
          outline ?? (view.strongOutline ? tokens.ink : palette.itemOutline);
    for (final part in drawing.parts) {
      if (!(view.only?.contains(part.partId) ?? true)) continue;
      final path = drawingPartPath(part);
      final own = drawingPartColor(part, tokens);
      final fills = view.fills;
      canvas
        ..drawPath(
          path,
          Paint()
            ..color = fills == null || part.fixed
                ? own
                : fills[part.partId] ?? palette.cardFill,
        )
        ..drawPath(path, line);
    }
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = unit * math.max(4, side * 0.028)
      ..color = palette.hintGlow.withValues(
        alpha: palette.hintGlow.a * view.glow,
      );
    for (final part in drawing.parts) {
      if (view.highlight.contains(part.partId)) {
        canvas.drawPath(drawingPartPath(part), glow);
      }
    }
    final ghost = view.ghost;
    if (ghost != null) {
      final dashes = Path();
      for (final m in drawingPartPath(drawing.part(ghost)).computeMetrics()) {
        for (var at = 0.0; at < m.length; at += 13 * unit) {
          dashes.addPath(m.extractPath(at, at + 8 * unit), Offset.zero);
        }
      }
      canvas.drawPath(
        dashes,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = unit * math.max(2, side * 0.012)
          ..color = tokens.inkMuted,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.view != view || old.tokens != tokens;
}
