import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Which reference screen the waves are drawn for.
enum SceneWaveLayout {
  /// BK-032_01: big magenta / purple corner top-left with an orange band,
  /// purple wave bottom-left, orange wave bottom-right.
  welcome,

  /// BK-032_01 adapted to portrait: the same top-left corner (sized by the
  /// width) and thin bottom waves, so the buttons stay clear.
  welcomePortrait,

  /// BK-032_03: purple wave bottom-left, orange hill bottom-right, faint
  /// lilac waves at the top.
  childHome,

  /// BK-032_05: purple corner top-left, big purple wave bottom-left (over
  /// the mascot's legs), orange waves bottom-right and top-right.
  skillsWorld,
}

/// Decorative waves painted in the corners exactly where the references
/// have them (BK-033).
///
/// Unlike `BenaaWaveBackground` (design system) this paints the waves only,
/// with a transparent background, so it can sit *above* an illustration
/// (welcome hero, skills mascot) as in the references. Colours come from
/// the design-system gradient tokens.
///
/// The shapes are drawn in the geometry of the references; [mirror] flips
/// them horizontally: English welcome (hero on the right) and Arabic child
/// screens (rail on the right, D46).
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
  /// front of the rail and the mascot. Ignored by [SceneWaveLayout.welcome]
  /// (one layer above the hero, below the text).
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
    case SceneWaveLayout.welcome:
      builder._welcome(w, h);
    case SceneWaveLayout.welcomePortrait:
      builder._welcomePortrait(w, h);
    case SceneWaveLayout.childHome:
      builder._childHome(w, h);
    case SceneWaveLayout.skillsWorld:
      builder._skillsWorld(w, h);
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

  void _welcome(double w, double h) {
    // Faint lilac wash, top right (behind the logo).
    _fill(
      Path()
        ..moveTo(w * 0.60, 0)
        ..quadraticBezierTo(w * 0.70, h * 0.30, w, h * 0.34)
        ..lineTo(w, 0)
        ..close(),
      BenaaGradients.waveLilac,
    );

    // Top left: soft pink tail down the left edge.
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.20, 0)
        ..quadraticBezierTo(w * 0.04, h * 0.18, 0, h * 0.46)
        ..close(),
      _magentaPurple,
      0.35,
    );
    // Top left: orange band under the purple corner.
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.34, 0)
        ..quadraticBezierTo(w * 0.27, h * 0.09, w * 0.15, h * 0.13)
        ..quadraticBezierTo(w * 0.05, h * 0.16, 0, h * 0.27)
        ..close(),
      _orange,
    );
    // Top left: magenta to purple corner.
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.25, 0)
        ..quadraticBezierTo(w * 0.20, h * 0.08, w * 0.11, h * 0.12)
        ..quadraticBezierTo(w * 0.03, h * 0.15, 0, h * 0.25)
        ..close(),
      _magentaPurple,
    );

    // Bottom left: light magenta band, then the purple wave.
    _fill(
      Path()
        ..moveTo(0, h * 0.80)
        ..quadraticBezierTo(w * 0.20, h * 0.80, w * 0.38, h * 0.90)
        ..quadraticBezierTo(w * 0.50, h * 0.97, w * 0.66, h)
        ..lineTo(0, h)
        ..close(),
      _magentaPurple,
      0.35,
    );
    _fill(
      Path()
        ..moveTo(0, h * 0.85)
        ..quadraticBezierTo(w * 0.14, h * 0.83, w * 0.28, h * 0.91)
        ..quadraticBezierTo(w * 0.44, h * 0.99, w * 0.60, h)
        ..lineTo(0, h)
        ..close(),
      _purpleMagenta,
    );

    // Bottom right: orange wave, low in the corner under the buttons
    // (BK-095: clear of the text column).
    _fill(
      Path()
        ..moveTo(w * 0.80, h)
        ..quadraticBezierTo(w * 0.92, h * 0.97, w, h * 0.86)
        ..lineTo(w, h)
        ..close(),
      _orangeSoft,
      0.55,
    );
    _fill(
      Path()
        ..moveTo(w * 0.86, h)
        ..quadraticBezierTo(w * 0.94, h * 0.975, w, h * 0.905)
        ..lineTo(w, h)
        ..close(),
      _orangeSoft,
    );
  }

  void _welcomePortrait(double w, double h) {
    // Top corners: the landscape shapes on a band as tall as 3/4 of the
    // width.
    final band = w * 0.75;
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.52, 0)
        ..quadraticBezierTo(w * 0.40, band * 0.12, w * 0.22, band * 0.17)
        ..quadraticBezierTo(w * 0.07, band * 0.21, 0, band * 0.36)
        ..close(),
      _orange,
    );
    _fill(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.40, 0)
        ..quadraticBezierTo(w * 0.30, band * 0.10, w * 0.16, band * 0.15)
        ..quadraticBezierTo(w * 0.05, band * 0.19, 0, band * 0.32)
        ..close(),
      _magentaPurple,
    );
    // Bottom: thin purple wave on the left, orange on the right.
    _fill(
      Path()
        ..moveTo(0, h - w * 0.10)
        ..quadraticBezierTo(w * 0.25, h - w * 0.08, w * 0.50, h - w * 0.02)
        ..quadraticBezierTo(w * 0.60, h, w * 0.70, h)
        ..lineTo(0, h)
        ..close(),
      _purpleMagenta,
    );
    _fill(
      Path()
        ..moveTo(w * 0.75, h)
        ..quadraticBezierTo(w * 0.90, h - w * 0.02, w, h - w * 0.10)
        ..lineTo(w, h)
        ..close(),
      _orangeSoft,
    );
  }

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
}
