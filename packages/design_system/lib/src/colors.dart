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

  // --- BK-032 additions --------------------------------------------------
  // [Suggestion – pending BK-019] Picked to match the user's ChatGPT
  // references in design/references/BK-032/; provisional like the palette
  // above.

  /// Very light lavender: top of the child-screen background.
  static const Color surfaceLavender = Color(0xFFF7EFFA);

  /// Very light warm white: bottom of the child-screen background.
  static const Color surfaceWarm = Color(0xFFFDF5F3);

  /// Light lilac of the selected / tinted surfaces (chips, tip card).
  static const Color surfaceLilac = Color(0xFFF0E4F6);

  /// Main text colour (deep plum), used for titles on light surfaces.
  static const Color ink = Color(0xFF3E1450);

  /// Secondary text colour.
  static const Color inkMuted = Color(0xFF6E5F78);

  /// Thin outlines of cards and chips.
  static const Color outlineSoft = Color(0xFFEADCEF);

  /// Fill of progress bars (calm green, as in the references).
  static const Color progress = Color(0xFF3DBE6C);

  /// Track behind progress bars.
  static const Color progressTrack = Color(0xFFE6E0EA);

  /// Stars and the "stars" statistic.
  static const Color star = Color(0xFFFFC23D);

  /// "Completed" tick.
  static const Color success = Color(0xFF34B36A);

  /// Grey box of illustration placeholders (D25; placeholders never ship).
  static const Color placeholder = Color(0xFFDCD8E0);

  /// Text on illustration placeholders.
  static const Color onPlaceholder = Color(0xFF55505C);
}
