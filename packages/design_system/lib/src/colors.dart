import 'package:material_ui/material_ui.dart';

/// Colour tokens of the default (standard) mode.
///
/// Brand colours were sampled from the raster logo `assets/brand/logo.jpg`
/// in BK-019 (median of each hue cluster, black background excluded; see
/// `docs/10-design-system.md` section 2).
///
/// **[Assumption – pending AR-001]** The brand hex values are still
/// estimates: JPEG compression and the logo's own gradients shift the
/// sampled values. They are replaced when the user provides the vector
/// logo (AR-001).
///
/// Mode-aware code (low-stimulation, high-contrast) reads the same roles
/// from [BenaaTokens] instead (`BenaaTokens.of(context)`); the constants
/// here are the standard-mode values.
abstract final class BenaaColors {
  // --- Brand (logo) -------------------------------------------------------

  /// Purple of the leaf and the word mark (logo median). White text 9.3:1.
  static const Color primary = Color(0xFF7B0192);

  /// Darker purple (logo shadow side): headlines, pressed states.
  /// 11.1:1 on white.
  static const Color primaryDark = Color(0xFF68027C);

  /// Bright purple highlight of the leaf (decoration, gradients).
  static const Color primaryLight = Color(0xFF9403A8);

  /// Magenta of the lower petals (logo median). Decoration and large
  /// shapes only: white text on it is 3.7:1, below AA for body text.
  static const Color secondary = Color(0xFFFA17A2);

  /// Deeper magenta for fills that carry white text or icons (5.5:1).
  static const Color secondaryDeep = Color(0xFFC8077F);

  /// Orange of the middle petal (logo median). Text on it uses [ink]
  /// (6.6:1); never white text (2.2:1).
  static const Color tertiary = Color(0xFFFA9507);

  /// Light orange highlight (decorative waves).
  static const Color tertiaryLight = Color(0xFFFFC46B);

  /// Blush of the face silhouette in the logo (logo median).
  static const Color brandBlush = Color(0xFFFCD6D5);

  /// Plain white for cards and tiles.
  static const Color white = Color(0xFFFFFFFF);

  /// Background behind the raster logo (the logo file has a black square).
  static const Color logoBackground = Color(0xFF000000);

  // --- Surfaces ----------------------------------------------------------

  /// App surface: [brandBlush] mixed 50 % with white.
  static const Color surfaceBlush = Color(0xFFFDEAEA);

  /// Very light lavender: top of the child-screen background.
  static const Color surfaceLavender = Color(0xFFF7EFFA);

  /// Very light warm white: bottom of the child-screen background.
  static const Color surfaceWarm = Color(0xFFFDF5F3);

  /// Light lilac of the selected / tinted surfaces (chips, tip card).
  static const Color surfaceLilac = Color(0xFFF0E4F6);

  // --- Text and outlines -------------------------------------------------

  /// Main text colour (deep plum). 14.8:1 on white.
  static const Color ink = Color(0xFF3E1450);

  /// Secondary text colour. 5.9:1 on white, 4.8:1 on [surfaceLilac].
  static const Color inkMuted = Color(0xFF6E5F78);

  /// Thin decorative outlines of cards (not a component boundary).
  static const Color outlineSoft = Color(0xFFEADCEF);

  /// Boundary of interactive components that have no fill (outlined
  /// buttons, unselected chips): 4.3:1 on white (WCAG 1.4.11 needs 3:1).
  static const Color outlineStrong = Color(0xFF8C6FA0);

  // --- Feedback and status -----------------------------------------------

  /// Fill of progress bars (calm green). 3.2:1 against [progressTrack].
  static const Color progress = Color(0xFF1A904D);

  /// Track behind progress bars.
  static const Color progressTrack = Color(0xFFE6E0EA);

  /// Stars and the "stars" statistic. Decorative: always shown with a
  /// number or label, never the only carrier of meaning.
  static const Color star = Color(0xFFFFC23D);

  /// "Completed" tick. 4.1:1 on white.
  static const Color success = Color(0xFF1E8F4E);

  /// Errors in adult forms only (never as a punishment in child mode).
  static const Color error = Color(0xFFB3261E);

  /// Keyboard / switch-access focus ring. 6.1:1 on white.
  static const Color focus = Color(0xFF1D5FBF);

  /// Grey box of illustration placeholders (D25; placeholders never ship).
  static const Color placeholder = Color(0xFFDCD8E0);

  /// Text on illustration placeholders.
  static const Color onPlaceholder = Color(0xFF55505C);
}
