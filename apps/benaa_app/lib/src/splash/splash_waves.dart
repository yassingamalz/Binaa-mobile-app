import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'splash_layout.dart';

/// One wave band of the splash (BK-102): the outline of its top edge in the
/// reference and the travelling ripple that moves it.
@immutable
class SplashWaveBand {
  const SplashWaveBand({
    required this.edge,
    required this.amplitude,
    required this.waves,
    required this.direction,
    required this.offset,
  });

  /// Top edge in the reference: (x as a share of the width 0..1, y in
  /// reference pixels). Traced on BK-102_01.
  final List<(double, double)> edge;

  /// Height of the ripple in reference pixels.
  final double amplitude;

  /// Ripples across the screen width.
  final double waves;

  /// Travel direction of the ripple (+1 or -1).
  final double direction;

  /// Phase offset, so the bands do not move in step.
  final double offset;

  /// Top edge at [u] (share of the width) for the animation [phase]
  /// (radians), in reference pixels.
  double y(double u, double phase) =>
      _catmullRom(edge, u) +
      amplitude *
          math.sin(2 * math.pi * waves * u - direction * phase + offset);
}

/// Smooth curve through [points] (sorted by x), flat outside them.
double _catmullRom(List<(double, double)> points, double x) {
  if (x <= points.first.$1) return points.first.$2;
  if (x >= points.last.$1) return points.last.$2;
  var i = 0;
  while (points[i + 1].$1 < x) {
    i++;
  }
  final p1 = points[i];
  final p2 = points[i + 1];
  final p0 = i == 0 ? p1 : points[i - 1];
  final p3 = i + 2 < points.length ? points[i + 2] : p2;
  final t = (x - p1.$1) / (p2.$1 - p1.$1);
  final t2 = t * t;
  final t3 = t2 * t;
  return 0.5 *
      (2 * p1.$2 +
          (-p0.$2 + p2.$2) * t +
          (2 * p0.$2 - 5 * p1.$2 + 4 * p2.$2 - p3.$2) * t2 +
          (-p0.$2 + 3 * p1.$2 - 3 * p2.$2 + p3.$2) * t3);
}

/// The bands of the reference, back to front.
abstract final class SplashWaveBands {
  /// Light yellow band in the bottom end corner.
  static const yellow = SplashWaveBand(
    edge: [
      (0.40, 1650),
      (0.50, 1622),
      (0.60, 1597),
      (0.68, 1572),
      (0.76, 1530),
      (0.84, 1482),
      (0.91, 1452),
      (0.96, 1440),
      (1.00, 1434),
    ],
    amplitude: 9,
    waves: 0.9,
    direction: 1,
    offset: 0,
  );

  /// Lilac to light magenta band rising to the start corner.
  static const lilac = SplashWaveBand(
    edge: [
      (0.00, 1474),
      (0.085, 1494),
      (0.17, 1531),
      (0.26, 1576),
      (0.34, 1600),
      (0.45, 1605),
      (0.55, 1612),
      (0.66, 1624),
      (0.76, 1612),
      (0.85, 1566),
      (0.93, 1530),
      (1.00, 1508),
    ],
    amplitude: 11,
    waves: 1.2,
    direction: -1,
    offset: 1.7,
  );

  /// Deep purple wave at the very bottom.
  static const purple = SplashWaveBand(
    edge: [
      (0.00, 1525),
      (0.085, 1533),
      (0.17, 1556),
      (0.255, 1586),
      (0.34, 1612),
      (0.425, 1633),
      (0.51, 1644),
      (0.60, 1634),
      (0.72, 1620),
      (0.81, 1594),
      (0.89, 1556),
      (0.94, 1534),
      (1.00, 1512),
    ],
    amplitude: 9,
    waves: 0.8,
    direction: 1,
    offset: 3.1,
  );

  /// Top of the cream band: the scene fades into it between these two
  /// lines (reference pixels, just below the boy's legs).
  static const double creamFadeTop = 1436;
  static const double creamFadeBottom = 1452;
}

/// Paints the cream band under the scene and the yellow, lilac and purple
/// wave bands of the reference across the whole screen width. [phase]
/// (radians) moves the ripples sideways. Purely decorative.
class SplashWavesPainter extends CustomPainter {
  SplashWavesPainter({required this.palette, required this.phase});

  final BenaaSplashPalette palette;
  final double phase;

  static const int _samples = 72;

  Path _band(SplashWaveBand band, Size size, double scale) {
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i <= _samples; i++) {
      final u = i / _samples;
      path.lineTo(u * size.width, band.y(u, phase) * scale);
    }
    return path
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = SplashLayout(size).scale;
    final w = size.width;
    final h = size.height;

    // Cream band: the bottom of the scene (and the boy's legs) fades into
    // it, as in the reference.
    final fadeTop = SplashWaveBands.creamFadeTop * scale;
    final fadeBottom = SplashWaveBands.creamFadeBottom * scale;
    final cream = Rect.fromLTRB(0, fadeTop, w, h);
    canvas.drawRect(
      cream,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.cream.withValues(alpha: 0),
            palette.cream,
            palette.creamLight,
          ],
          stops: [0, (fadeBottom - fadeTop) / cream.height, 1],
        ).createShader(cream),
    );

    void fill(Path path, Gradient gradient) {
      canvas.drawPath(
        path,
        Paint()..shader = gradient.createShader(path.getBounds()),
      );
    }

    fill(
      _band(SplashWaveBands.yellow, size, scale),
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.yellowLight, palette.yellow],
      ),
    );
    fill(
      _band(SplashWaveBands.lilac, size, scale),
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.lilac, palette.magentaLight],
      ),
    );
    fill(
      _band(SplashWaveBands.purple, size, scale),
      LinearGradient(
        colors: [palette.purpleDeep, palette.purple, palette.purpleDeep],
      ),
    );
  }

  @override
  bool shouldRepaint(SplashWavesPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.palette != palette;
}
