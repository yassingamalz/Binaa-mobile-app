import 'package:material_ui/material_ui.dart';

/// Brand colours estimated from `assets/brand/logo.jpg`.
///
/// **[Assumption – pending BK-019 and AR-001]** These hex values are
/// estimates picked from the raster logo. They are replaced when the user
/// provides the vector logo (AR-001) and the design system is approved
/// (BK-019).
abstract final class BenaaColors {
  /// Purple of the leaf and the word mark.
  static const Color primary = Color(0xFF8E24AA);

  /// Darker purple for text and pressed states on light surfaces.
  static const Color primaryDark = Color(0xFF6A1B9A);

  /// Magenta of the lower petals.
  static const Color secondary = Color(0xFFE91E8C);

  /// Orange of the middle petal.
  static const Color tertiary = Color(0xFFF7941D);

  /// Blush of the face silhouette, used as the app surface.
  static const Color surfaceBlush = Color(0xFFFBE3DE);

  /// Plain white for cards and tiles on the blush surface.
  static const Color white = Color(0xFFFFFFFF);

  /// Background behind the raster logo (the logo file has a black square).
  static const Color logoBackground = Color(0xFF000000);
}
