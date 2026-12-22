import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The two wave sets of the portrait entry screens (BK-103): the same
/// shapes family, traced on each reference.
enum WelcomeWaveSet {
  /// Welcome A02 (BK-103_01b).
  welcome,

  /// Picker A04 and the portrait coming-soon page (BK-103_02b): magenta
  /// back wave on the corner side, gold and deep orange on the other side.
  picker,
}

/// The painted wave layers of the welcome screen (BK-103), back to front.
enum WelcomeWaveLayer {
  /// Top corner: orange band behind the magenta one.
  cornerOrange,

  /// Top corner: magenta wave.
  cornerMagenta,

  /// Top corner: deep purple wave in the very corner.
  cornerPurple,

  /// Bottom band: light pink wave in the middle.
  bandPink,

  /// Bottom band: light lilac-violet wave on the corner side.
  bandLilac,

  /// Bottom band: deep purple wave on the corner side.
  bandPurple,

  /// Bottom band: light yellow-orange wave on the opposite side.
  bandYellow,

  /// Bottom band: orange wave on the opposite side.
  bandOrange,
}

/// One wave edge of the reference: its outline and the gentle ripple that
/// moves it.
///
/// Points are in the pixels of the reference background
/// `BK-103_01b_welcome_portrait_background.png` (941 × 1672), corner wave
/// on the left as in Arabic. Each list starts and ends beyond the screen
/// edge (negative y for the corner, below 1672 for the band), so the
/// ripple only moves the place where the wave meets the edge.
@immutable
class WelcomeWaveEdge {
  const WelcomeWaveEdge({
    required this.layer,
    required this.points,
    required this.amplitude,
    required this.waves,
    required this.direction,
    required this.offset,
  });

  final WelcomeWaveLayer layer;

  /// Outline (x, y) in reference pixels, sorted by x.
  final List<(double, double)> points;

  /// Height of the ripple in reference pixels.
  final double amplitude;

  /// Ripples across the reference width.
  final double waves;

  /// Travel direction of the ripple (+1 or -1).
  final double direction;

  /// Phase offset, so the layers do not move in step.
  final double offset;

  /// Whether the layer hangs from the top edge (corner) or stands on the
  /// bottom edge (band).
  bool get top => layer.index <= WelcomeWaveLayer.cornerPurple.index;

  double get firstX => points.first.$1;
  double get lastX => points.last.$1;

  /// Edge at [x] (reference pixels) for the animation [phase] (radians).
  double y(double x, double phase) =>
      _catmullRom(points, x) +
      amplitude *
          math.sin(
            2 * math.pi * waves * x / WelcomeWaves.referenceWidth -
                direction * phase +
                offset,
          );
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

/// Geometry of the welcome waves: the edges traced on the reference and
/// how they are scaled to a screen.
abstract final class WelcomeWaves {
  /// Size of the reference background.
  static const double referenceWidth = 941;
  static const double referenceHeight = 1672;

  /// One slow ripple cycle (well below [BinaaMotion.maxLoopsPerSecond]).
  static const Duration period = Duration(seconds: 6);

  static double _phase = 0;
  static final Expando<bool> _tracked = Expando<bool>();

  /// Where the wave cycle is now (0..1), shared by the screens that show
  /// the waves (welcome, picker): the next screen goes on from here, so the
  /// waves do not jump when it opens (user choice A, 2026-12-08).
  static double get phase => _phase;

  /// Starts [controller] (duration [period]) from the shared [phase] and
  /// keeps the shared phase up to date while it runs.
  static void repeatShared(AnimationController controller) {
    if (_tracked[controller] != true) {
      _tracked[controller] = true;
      controller.addListener(() => _phase = controller.value);
    }
    controller
      ..value = _phase
      ..repeat();
  }

  /// Back to the start of the cycle (tests start from the same picture).
  @visibleForTesting
  static void resetPhase() => _phase = 0;

  /// The edges, back to front (traced on BK-103_01b).
  static const List<WelcomeWaveEdge> edges = [
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerOrange,
      points: [
        (0, 150),
        (100, 118),
        (200, 88),
        (250, 75),
        (275, 67),
        (300, 61),
        (325, 53),
        (350, 44),
        (375, 35),
        (400, 25),
        (425, 15),
        (450, 5),
        (470, -4),
        (520, -30),
      ],
      amplitude: 4,
      waves: 1.1,
      direction: 1,
      offset: 0.6,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerMagenta,
      points: [
        (0, 229),
        (25, 197),
        (50, 173),
        (75, 155),
        (100, 141),
        (125, 130),
        (150, 120),
        (175, 110),
        (200, 99),
        (225, 87),
        (250, 73),
        (275, 58),
        (300, 40),
        (325, 21),
        (345, 2),
        (390, -30),
      ],
      amplitude: 5,
      waves: 0.9,
      direction: -1,
      offset: 2.2,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerPurple,
      points: [
        (0, 114),
        (25, 106),
        (50, 99),
        (75, 90),
        (100, 80),
        (125, 70),
        (150, 58),
        (175, 46),
        (200, 32),
        (225, 16),
        (245, 2),
        (290, -30),
      ],
      amplitude: 4,
      waves: 1.3,
      direction: 1,
      offset: 4.1,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandPink,
      points: [
        (180, 1700),
        (220, 1650),
        (270, 1632),
        (300, 1632),
        (330, 1633),
        (360, 1635),
        (390, 1639),
        (420, 1643),
        (450, 1650),
        (480, 1655),
        (510, 1662),
        (540, 1672),
        (580, 1700),
      ],
      amplitude: 5,
      waves: 1.2,
      direction: -1,
      offset: 1.3,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandLilac,
      points: [
        (0, 1567),
        (60, 1567),
        (90, 1573),
        (120, 1579),
        (150, 1588),
        (180, 1599),
        (210, 1612),
        (240, 1626),
        (270, 1643),
        (300, 1654),
        (330, 1665),
        (350, 1675),
        (390, 1700),
      ],
      amplitude: 6,
      waves: 0.8,
      direction: 1,
      offset: 0,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandPurple,
      points: [
        (0, 1583),
        (30, 1587),
        (60, 1594),
        (90, 1602),
        (120, 1613),
        (150, 1627),
        (180, 1642),
        (210, 1657),
        (240, 1672),
        (280, 1700),
      ],
      amplitude: 5,
      waves: 1.1,
      direction: -1,
      offset: 2.8,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandYellow,
      points: [
        (450, 1700),
        (480, 1662),
        (510, 1644),
        (540, 1630),
        (570, 1619),
        (600, 1611),
        (630, 1605),
        (660, 1602),
        (690, 1602),
        (720, 1603),
        (750, 1603),
        (780, 1597),
        (810, 1582),
        (840, 1562),
        (870, 1540),
        (900, 1521),
        (930, 1507),
        (941, 1503),
      ],
      amplitude: 6,
      waves: 0.9,
      direction: 1,
      offset: 3.6,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandOrange,
      points: [
        (610, 1700),
        (660, 1667),
        (690, 1656),
        (720, 1642),
        (750, 1626),
        (780, 1611),
        (810, 1599),
        (840, 1588),
        (870, 1580),
        (900, 1574),
        (930, 1572),
        (941, 1572),
      ],
      amplitude: 5,
      waves: 1.2,
      direction: -1,
      offset: 5,
    ),
  ];

  /// The edges of the picker A04, back to front (traced on BK-103_02b,
  /// same reference size; the layers keep the welcome names: `bandPink`
  /// is the magenta back wave, `bandYellow` the gold one).
  static const List<WelcomeWaveEdge> pickerEdges = [
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerOrange,
      points: [
        (0, 200),
        (50, 170),
        (75, 153),
        (100, 138),
        (125, 122),
        (150, 105),
        (175, 87),
        (200, 70),
        (225, 55),
        (250, 42),
        (275, 32),
        (300, 22),
        (325, 14),
        (350, 8),
        (375, 2),
        (430, -30),
      ],
      amplitude: 4,
      waves: 1.1,
      direction: 1,
      offset: 0.6,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerMagenta,
      points: [
        (0, 177),
        (25, 172),
        (50, 163),
        (75, 148),
        (100, 130),
        (125, 108),
        (150, 85),
        (175, 60),
        (200, 32),
        (225, 6),
        (270, -30),
      ],
      amplitude: 4,
      waves: 0.9,
      direction: -1,
      offset: 2.2,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.cornerPurple,
      points: [
        (0, 113),
        (25, 112),
        (50, 107),
        (75, 100),
        (100, 89),
        (125, 80),
        (150, 68),
        (175, 50),
        (200, 25),
        (225, 2),
        (270, -30),
      ],
      amplitude: 3,
      waves: 1.3,
      direction: 1,
      offset: 4.1,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandPink,
      points: [
        (0, 1547),
        (30, 1546),
        (60, 1548),
        (90, 1554),
        (120, 1562),
        (150, 1573),
        (180, 1585),
        (210, 1598),
        (240, 1611),
        (270, 1624),
        (300, 1633),
        (360, 1648),
        (420, 1659),
        (480, 1664),
        (540, 1670),
        (600, 1700),
      ],
      amplitude: 5,
      waves: 1.2,
      direction: -1,
      offset: 1.3,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandLilac,
      points: [
        (280, 1700),
        (330, 1652),
        (380, 1644),
        (430, 1645),
        (480, 1652),
        (530, 1663),
        (570, 1672),
        (620, 1700),
      ],
      amplitude: 4,
      waves: 0.8,
      direction: 1,
      offset: 0,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandPurple,
      points: [
        (0, 1602),
        (40, 1592),
        (90, 1585),
        (130, 1591),
        (180, 1613),
        (240, 1638),
        (300, 1648),
        (360, 1655),
        (420, 1664),
        (470, 1672),
        (530, 1700),
      ],
      amplitude: 5,
      waves: 1.1,
      direction: -1,
      offset: 2.8,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandYellow,
      points: [
        (470, 1700),
        (510, 1660),
        (540, 1651),
        (570, 1645),
        (600, 1639),
        (630, 1631),
        (660, 1622),
        (690, 1611),
        (720, 1599),
        (750, 1585),
        (780, 1570),
        (810, 1555),
        (840, 1541),
        (870, 1530),
        (900, 1522),
        (941, 1516),
      ],
      amplitude: 6,
      waves: 0.9,
      direction: 1,
      offset: 3.6,
    ),
    WelcomeWaveEdge(
      layer: WelcomeWaveLayer.bandOrange,
      points: [
        (530, 1700),
        (570, 1669),
        (600, 1667),
        (630, 1663),
        (660, 1657),
        (690, 1649),
        (720, 1639),
        (750, 1627),
        (780, 1614),
        (810, 1602),
        (840, 1592),
        (870, 1585),
        (900, 1581),
        (941, 1579),
      ],
      amplitude: 5,
      waves: 1.2,
      direction: -1,
      offset: 5,
    ),
  ];

  /// The edges of [set], back to front.
  static List<WelcomeWaveEdge> edgesOf(WelcomeWaveSet set) => switch (set) {
    WelcomeWaveSet.welcome => edges,
    WelcomeWaveSet.picker => pickerEdges,
  };

  /// Screen pixels per reference pixel, across.
  static double xScale(Size size) => size.width / referenceWidth;

  /// Screen pixels per reference pixel, down: the width scale in portrait;
  /// on wide screens (landscape) the waves stay low so they do not fill
  /// the screen, and are only stretched across.
  static double yScale(Size size) =>
      math.min(size.width / referenceWidth, size.height / 1100);

  /// The corner wave is stretched across at most 1.4 times its height.
  static double cornerXScale(Size size) =>
      math.min(xScale(size), yScale(size) * 1.4);

  /// Outline of one layer on a screen of [size] at [phase]; [mirror] puts
  /// the corner on the right (English, D46).
  static Path path(
    WelcomeWaveEdge edge,
    Size size, {
    double phase = 0,
    bool mirror = false,
  }) {
    final w = size.width;
    final h = size.height;
    final ys = yScale(size);
    final xs = edge.top ? cornerXScale(size) : xScale(size);
    double sx(double x) => mirror ? w - x * xs : x * xs;
    double sy(double y) => edge.top ? y * ys : h - (referenceHeight - y) * ys;
    const samples = 64;
    final from = edge.firstX;
    final to = edge.lastX;
    // Corner layers close along the top edge, band layers along the bottom
    // edge (a bit outside the screen).
    final closeY = edge.top ? -h : 2 * h;
    final path = Path()..moveTo(sx(from), closeY);
    if (from == 0) path.lineTo(sx(0), sy(edge.y(0, phase)));
    for (var i = 0; i <= samples; i++) {
      final x = from + (to - from) * i / samples;
      path.lineTo(sx(x), sy(edge.y(x, phase)));
    }
    if (to >= referenceWidth) {
      // Band layers that reach the opposite edge continue to it.
      path.lineTo(mirror ? 0 : w, sy(edge.y(referenceWidth, phase)));
      path.lineTo(mirror ? 0 : w, closeY);
    } else {
      path.lineTo(sx(to), closeY);
    }
    return path..close();
  }

  /// All layers on a screen of [size], back to front.
  static List<(WelcomeWaveLayer, Path)> paths(
    Size size, {
    double phase = 0,
    bool mirror = false,
    WelcomeWaveSet set = WelcomeWaveSet.welcome,
  }) => [
    for (final edge in edgesOf(set))
      (edge.layer, path(edge, size, phase: phase, mirror: mirror)),
  ];

  /// Height of the bottom band (above the screen bottom) between [left]
  /// and [right] (screen x), at any phase. Content placed above it never
  /// touches the waves.
  static double bandHeight(
    Size size,
    double left,
    double right, {
    WelcomeWaveSet set = WelcomeWaveSet.welcome,
  }) {
    final xs = xScale(size);
    final ys = yScale(size);
    var top = referenceHeight;
    for (final edge in edgesOf(set).where((e) => !e.top)) {
      // Both sides, so the result holds in Arabic and in English.
      for (final (a, b) in [
        (left, right),
        (size.width - right, size.width - left),
      ]) {
        final from = math.max(a / xs, edge.firstX);
        final to = math.min(b / xs, edge.lastX);
        if (to < from) continue;
        for (var i = 0; i <= 24; i++) {
          final x = from + (to - from) * i / 24;
          top = math.min(top, _catmullRom(edge.points, x) - edge.amplitude);
        }
      }
    }
    return math.max(0, (referenceHeight - top) * ys);
  }

  /// Depth of the corner wave below the screen top between [left] and
  /// [right] (screen x, corner on the left), at any phase.
  static double cornerDepth(
    Size size,
    double left,
    double right, {
    WelcomeWaveSet set = WelcomeWaveSet.welcome,
  }) {
    final xs = cornerXScale(size);
    final ys = yScale(size);
    var bottom = 0.0;
    for (final edge in edgesOf(set).where((e) => e.top)) {
      final from = math.max(left / xs, 0.0);
      final to = math.min(right / xs, edge.lastX);
      if (to < from) continue;
      for (var i = 0; i <= 24; i++) {
        final x = from + (to - from) * i / 24;
        bottom = math.max(bottom, _catmullRom(edge.points, x) + edge.amplitude);
      }
    }
    return bottom * ys;
  }
}

/// Paints the top corner wave and the bottom wave band of the welcome
/// screen, or of the picker when [picker] is given ([WelcomeWaveSet]).
/// [phase] (radians) moves the ripples; [mirror] puts the corner on the
/// right (English). Purely decorative.
class WelcomeWavesPainter extends CustomPainter {
  WelcomeWavesPainter({
    required this.palette,
    required this.phase,
    required this.mirror,
    this.picker,
    this.outlineWidth = 2,
    this.band = true,
  });

  /// False: only the top corner wave, no bottom band (adult pages, UX U20).
  final bool band;

  final BinaaWelcomePalette palette;
  final double phase;
  final bool mirror;

  /// Colours of the picker waves; null = the welcome waves.
  final BinaaPickerPalette? picker;

  /// The wave set painted.
  WelcomeWaveSet get set =>
      picker == null ? WelcomeWaveSet.welcome : WelcomeWaveSet.picker;

  /// Width of the high-contrast outline.
  final double outlineWidth;

  Gradient _gradient(WelcomeWaveLayer layer) {
    final p = palette;
    // Gradients run from the corner side; mirrored with the layout.
    final start = mirror ? Alignment.centerRight : Alignment.centerLeft;
    final end = mirror ? Alignment.centerLeft : Alignment.centerRight;
    final k = picker;
    if (k != null) {
      switch (layer) {
        case WelcomeWaveLayer.bandPink:
          return LinearGradient(
            begin: start,
            end: end,
            colors: [k.bandMagenta, k.bandMagentaDeep],
          );
        case WelcomeWaveLayer.bandYellow:
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [k.bandGold, k.bandGold],
          );
        case WelcomeWaveLayer.bandOrange:
          return LinearGradient(
            begin: start,
            end: end,
            colors: [p.bandOrange, k.bandOrangeDeep],
          );
        default:
          break;
      }
    }
    return switch (layer) {
      WelcomeWaveLayer.cornerOrange => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.cornerOrange, p.cornerOrangeLight],
      ),
      WelcomeWaveLayer.cornerMagenta => LinearGradient(
        begin: start,
        end: end,
        colors: [p.cornerMagenta, p.cornerMagentaLight],
      ),
      WelcomeWaveLayer.cornerPurple => LinearGradient(
        begin: start,
        end: end,
        colors: [p.cornerPurple, p.cornerPurpleLight],
      ),
      WelcomeWaveLayer.bandPink => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.bandPink, p.bandPink],
      ),
      WelcomeWaveLayer.bandLilac => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.bandLilac, p.bandLilacDeep],
      ),
      WelcomeWaveLayer.bandPurple => LinearGradient(
        begin: start,
        end: end,
        colors: [p.bandPurple, p.bandPurpleLight],
      ),
      WelcomeWaveLayer.bandYellow => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.bandYellowLight, p.bandYellow],
      ),
      WelcomeWaveLayer.bandOrange => LinearGradient(
        begin: start,
        end: end,
        colors: [p.bandOrangeLight, p.bandOrange],
      ),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final outline = palette.waveOutline;
    for (final (layer, path) in WelcomeWaves.paths(
      size,
      phase: phase,
      mirror: mirror,
      set: set,
    )) {
      if (!band && layer.index > WelcomeWaveLayer.cornerPurple.index) continue;
      final bounds = path.getBounds().intersect(Offset.zero & size);
      if (bounds.isEmpty) continue;
      canvas.drawPath(
        path,
        Paint()..shader = _gradient(layer).createShader(bounds),
      );
      if (outline != null) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = outlineWidth
            ..color = outline,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WelcomeWavesPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.mirror != mirror ||
      oldDelegate.palette != palette ||
      oldDelegate.picker != picker ||
      oldDelegate.outlineWidth != outlineWidth ||
      oldDelegate.band != band;
}
