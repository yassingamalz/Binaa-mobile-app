import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Which reference screen the waves are drawn for.
enum SceneWaveLayout {
  /// BK-032_03: purple wave bottom-left, orange hill bottom-right, faint
  /// lilac waves at the top.
  childHome,

  /// BK-032_05: purple corner top-left, big purple wave bottom-left (over
  /// the mascot's legs), orange waves bottom-right and top-right.
  skillsWorld,

  /// C05_01 / C06_01 (game screens, D71): purple corner top-left, orange
  /// corner top-right and an orange wave bottom-right; the hills along
  /// the bottom are an illustration.
  play,
}

/// Decorative waves painted in the corners exactly where the references
/// have them (BK-033).
///
/// Unlike `BenaaWaveBackground` (design system) this paints the waves only,
/// with a transparent background, so it can sit *above* an illustration
/// (skills mascot) as in the references. Colours come from
/// the design-system gradient tokens.
///
/// The shapes are drawn in the geometry of the references; [mirror] flips
/// them horizontally: Arabic child screens (rail on the right, D46). The
/// welcome screen has its own moving waves since BK-103
/// (`welcome/welcome_waves.dart`).
///
/// Follows [BenaaTokens.decorativeWaves]: nothing is painted in
/// low-stimulation and high-contrast mode. Purely decorative: no semantics,
/// no hit testing.
class SceneWaves extends StatelessWidget {
  const SceneWaves({
    super.key,
    required this.layout,
    this.mirror = false,
    this.front = false,
  });

  final SceneWaveLayout layout;
  final bool mirror;

  /// Child screens: false paints the layers behind the content, true only
  /// the purple wave in the bottom-left corner that the references draw in
  /// front of the rail and the mascot.
  final bool front;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    if (!tokens.decorativeWaves) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _SceneWavePainter(
            layout: layout,
            mirror: mirror,
            front: front,
            tokens: tokens,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// One painted wave: its outline (in the coordinates of the painted area,
/// already mirrored), its gradient and an optional opacity.
@immutable
class SceneWaveShape {
  const SceneWaveShape(this.path, this.gradient, [this.alpha]);

  final Path path;
  final Gradient gradient;

  /// Opacity of the layer; null = opaque.
  final double? alpha;

  /// Strongest opacity of the layer (layer opacity x gradient colours).
  double get opacity =>
      (alpha ?? 1) *
      gradient.colors.map((c) => c.a).reduce((a, b) => a > b ? a : b);

  /// Faint washes (opacity of at most 35 %) are background tints: text may
  /// sit on them. Every other wave is solid and must never touch text,
  /// buttons or the language switch (BK-095 layout checks).
  bool get solid => opacity > 0.35;
}

/// The waves of [layout] for an area of [size] (the shapes [SceneWaves]
/// paints). Used by the painter and by the BK-095 overlap checks.
List<SceneWaveShape> sceneWaveShapes(
  SceneWaveLayout layout,
  Size size, {
  bool mirror = false,
  bool front = false,
  BenaaTokens tokens = BenaaTokens.standard,
}) {
  if (size.isEmpty) return const [];
  final builder = _WaveBuilder(front: front, tokens: tokens);
  final w = size.width;
  final h = size.height;
  switch (layout) {
    case SceneWaveLayout.childHome:
      builder._childHome(w, h);
    case SceneWaveLayout.skillsWorld:
      builder._skillsWorld(w, h);
    case SceneWaveLayout.play:
      builder._play(w, h);
  }
  if (!mirror) return builder.shapes;
  final flip = Matrix4.identity()
    ..translateByDouble(w, 0, 0, 1)
    ..scaleByDouble(-1, 1, 1, 1);
  return [
    for (final shape in builder.shapes)
      SceneWaveShape(
        shape.path.transform(flip.storage),
        shape.gradient,
        shape.alpha,
      ),
  ];
}

class _SceneWavePainter extends CustomPainter {
  _SceneWavePainter({
    required this.layout,
    required this.mirror,
    required this.front,
    required this.tokens,
  });

  final SceneWaveLayout layout;
  final bool mirror;
  final bool front;
  final BenaaTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (mirror) {
      // Flip the canvas (not the paths) so the gradients mirror too.
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    for (final shape in sceneWaveShapes(
      layout,
      size,
      front: front,
      tokens: tokens,
    )) {
      final bounds = shape.path.getBounds();
      final paint = Paint()..shader = shape.gradient.createShader(bounds);
      if (shape.alpha != null) {
        canvas.saveLayer(
          bounds,
          // Layer opacity: only the alpha of the colour matters.
          Paint()..color = tokens.surfaceCard.withValues(alpha: shape.alpha!),
        );
        canvas.drawPath(shape.path, paint);
        canvas.restore();
      } else {
        canvas.drawPath(shape.path, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SceneWavePainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.mirror != mirror ||
      oldDelegate.front != front ||
      oldDelegate.tokens != tokens;
}

/// Builds the wave outlines in the geometry of the references.
class _WaveBuilder {
  _WaveBuilder({required this.front, required this.tokens});

  final bool front;

  /// Mode tokens. Waves are painted in standard mode only
  /// ([BenaaTokens.decorativeWaves]); the light brand tints and the lilac
  /// wash have no mode token yet and come from the design-system brand
  /// constants (standard values).
  final BenaaTokens tokens;
  final List<SceneWaveShape> shapes = [];

  LinearGradient get _magentaPurple => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [tokens.secondary, tokens.primary],
  );

  LinearGradient get _purpleMagenta => LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [tokens.primaryDark, BenaaColors.primaryLight],
  );

  LinearGradient get _orange => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [BenaaColors.tertiaryLight, tokens.tertiary],
  );

  LinearGradient get _orangeSoft => LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [tokens.tertiary, BenaaColors.tertiaryLight],
  );

  void _fill(Path path, Gradient gradient, [double? alpha]) =>
      shapes.add(SceneWaveShape(path, gradient, alpha));

  void _childHome(double w, double h) {
    if (front) {
      // Purple wave in front of the rail's bottom corner.
      _fill(
        Path()
          ..moveTo(0, h * 0.95)
          ..quadraticBezierTo(w * 0.10, h * 0.925, w * 0.18, h * 0.965)
          ..quadraticBezierTo(w * 0.22, h * 0.99, w * 0.27, h)
          ..lineTo(0, h)
          ..close(),
        _purpleMagenta,
      );
      return;
    }
    // Faint lilac waves at the top.
    _fill(
      Path()
        ..moveTo(w * 0.20, 0)
        ..quadraticBezierTo(w * 0.32, h * 0.20, w * 0.52, h * 0.12)
        ..quadraticBezierTo(w * 0.62, h * 0.08, w * 0.70, 0)
        ..close(),
      BenaaGradients.waveLilac,
    );
    // Bottom left: lilac band and purple wave.
    _fill(
      Path()
        ..moveTo(0, h * 0.82)
        ..quadraticBezierTo(w * 0.18, h * 0.86, w * 0.30, h * 0.94)
        ..quadraticBezierTo(w * 0.36, h * 0.98, w * 0.44, h)
        ..lineTo(0, h)
        ..close(),
      _magentaPurple,
      0.25,
    );
    // Bottom right: orange / yellow hill.
    _fill(
      Path()
        ..moveTo(w * 0.68, h)
        ..quadraticBezierTo(w * 0.84, h * 0.88, w, h * 0.84)
        ..lineTo(w, h)
        ..close(),
      _orange,
      0.75,
    );
  }

  void _skillsWorld(double w, double h) {
    if (front) {
      // Big purple wave in front of the rail corner and the mascot's feet.
      _fill(
        Path()
          ..moveTo(0, h * 0.95)
          ..quadraticBezierTo(w * 0.14, h * 0.87, w * 0.27, h * 0.93)
          ..quadraticBezierTo(w * 0.34, h * 0.975, w * 0.42, h)
          ..lineTo(0, h)
          ..close(),
        _purpleMagenta,
      );
      return;
    }
    // Top left: purple corner (partly behind the rail).
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.21, 0)
        ..quadraticBezierTo(w * 0.15, h * 0.05, w * 0.09, h * 0.09)
        ..quadraticBezierTo(w * 0.04, h * 0.12, 0, h * 0.14)
        ..close(),
      _magentaPurple,
    );
    // Top right: small orange sliver.
    _fill(
      Path()
        ..moveTo(w * 0.86, 0)
        ..quadraticBezierTo(w * 0.94, h * 0.05, w, h * 0.04)
        ..lineTo(w, 0)
        ..close(),
      _orangeSoft,
      0.7,
    );
    // Bottom left: lilac band and the big purple wave.
    _fill(
      Path()
        ..moveTo(0, h * 0.84)
        ..quadraticBezierTo(w * 0.24, h * 0.84, w * 0.42, h * 0.93)
        ..quadraticBezierTo(w * 0.52, h * 0.98, w * 0.62, h)
        ..lineTo(0, h)
        ..close(),
      _magentaPurple,
      0.3,
    );
    // Bottom right: orange wave.
    _fill(
      Path()
        ..moveTo(w * 0.80, h)
        ..quadraticBezierTo(w * 0.92, h * 0.96, w, h * 0.86)
        ..lineTo(w, h)
        ..close(),
      _orangeSoft,
    );
  }

  void _play(double w, double h) {
    if (front) return;
    // Top left: purple corner.
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.23, 0)
        ..quadraticBezierTo(w * 0.16, h * 0.06, w * 0.09, h * 0.13)
        ..quadraticBezierTo(w * 0.04, h * 0.18, 0, h * 0.21)
        ..close(),
      _magentaPurple,
    );
    // Top right: orange corner.
    _fill(
      Path()
        ..moveTo(w * 0.76, 0)
        ..quadraticBezierTo(w * 0.86, h * 0.04, w * 0.92, h * 0.11)
        ..quadraticBezierTo(w * 0.96, h * 0.16, w, h * 0.18)
        ..lineTo(w, 0)
        ..close(),
      _orangeSoft,
    );
    // Bottom right: orange wave behind the hills.
    _fill(
      Path()
        ..moveTo(w * 0.70, h)
        ..quadraticBezierTo(w * 0.86, h * 0.9, w, h * 0.8)
        ..lineTo(w, h)
        ..close(),
      _orangeSoft,
      0.85,
    );
  }
}
