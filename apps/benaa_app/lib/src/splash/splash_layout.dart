import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Geometry of the splash screen A01 (BK-102), in the pixels of the
/// reference `design/references/BK-102/BK-102_01_splash_reference.png`
/// (941 × 1672).
///
/// The painted scene `splash_scene.png` is the top 941 × 1455 of the
/// reference. The whole reference composition (scene + bottom bands) is
/// scaled to the screen height: on phones, which are taller than the
/// reference, the sides of the scene are cropped a little (cover); on
/// tablets and in landscape the scene stays a centred column and the sky,
/// hills and bands continue beside it. The logo and the boy are always
/// fully visible.
@immutable
class SplashLayout {
  SplashLayout(this.size)
    : scale = size.height / referenceHeight,
      assert(!size.isEmpty);

  /// Width and height of the reference image.
  static const double referenceWidth = 941;
  static const double referenceHeight = 1672;

  /// Height of the painted scene (the reference cropped above the bar).
  static const double sceneHeight = 1455;

  /// Logo and boy inside the scene (reference pixels).
  static const Rect logoInReference = Rect.fromLTRB(330, 112, 668, 610);
  static const Rect boyInReference = Rect.fromLTRB(170, 622, 756, 1440);

  /// Loading bar of the reference: white frame 524 × 52, centred at y 1496.
  static const double barWidthReference = 524;
  static const double barHeightReference = 52;
  static const double barCenterYReference = 1496;

  /// The bar never takes more than this share of the screen width.
  static const double maxBarWidthShare = 0.72;

  final Size size;

  /// Screen pixels per reference pixel.
  final double scale;

  /// Width of the scaled reference composition.
  double get canvasWidth => referenceWidth * scale;

  /// Whether the screen is wider than the scene (tablets, landscape): the
  /// sides then show a fading mirror strip of the scene and the token sky.
  bool get wide => canvasWidth < size.width - 0.5;

  /// The painted scene on the screen (wider than the screen on phones).
  Rect get sceneRect => Rect.fromLTWH(
    (size.width - canvasWidth) / 2,
    0,
    canvasWidth,
    sceneHeight * scale,
  );

  /// A rectangle of the reference (pixels) on the screen.
  Rect toScreen(Rect reference) => Rect.fromLTRB(
    sceneRect.left + reference.left * scale,
    reference.top * scale,
    sceneRect.left + reference.right * scale,
    reference.bottom * scale,
  );

  Rect get logoRect => toScreen(logoInReference);
  Rect get boyRect => toScreen(boyInReference);

  /// The loading bar (white frame) on the screen, centred horizontally.
  Rect get barRect {
    final width = math.min(
      barWidthReference * scale,
      size.width * maxBarWidthShare,
    );
    final height = barHeightReference * scale;
    return Rect.fromCenter(
      center: Offset(size.width / 2, barCenterYReference * scale),
      width: width,
      height: height,
    );
  }
}
