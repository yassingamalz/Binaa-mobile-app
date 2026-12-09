import 'package:material_ui/material_ui.dart';

/// Bundled font family.
///
/// [Suggestion – pending BK-019 approval] Cairo (SIL Open Font License 1.1)
/// covers Arabic and Latin in one family, so mixed text looks consistent.
abstract final class BenaaFonts {
  /// Family name declared in this package's pubspec.yaml.
  static const String family = 'Cairo';

  /// Package that bundles the font files.
  static const String package = 'benaa_design_system';

  /// Fully qualified family name, as used by the engine for package fonts.
  static const String qualifiedFamily = 'packages/$package/$family';

  /// Font asset paths (for loading the real font in golden tests).
  static const List<String> assets = [
    'packages/$package/fonts/cairo/Cairo-Regular.ttf',
    'packages/$package/fonts/cairo/Cairo-SemiBold.ttf',
    'packages/$package/fonts/cairo/Cairo-Bold.ttf',
    'packages/$package/fonts/cairo/Cairo-ExtraBold.ttf',
    'packages/$package/fonts/cairo/Cairo-Black.ttf',
  ];

  /// Bundled weights. Other weights are synthesised by the engine and
  /// must not be used.
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  /// Weight of the references (D69, user 2026-12-09: "Cairo 800"): titles,
  /// greetings, rail labels, tile names and buttons. Body text stays
  /// [regular] / [semiBold].
  static const FontWeight extraBold = FontWeight.w800;

  /// Heaviest bundled weight (Cairo Black, instanced at wght 900 from the
  /// same variable font). Only for big display titles (BK-103 picker
  /// title, user review 2026-12-07: "più bold").
  static const FontWeight black = FontWeight.w900;
}

/// Type scale in logical pixels (font size / weight), one scale for Arabic
/// and English. [Suggestion – pending BK-019 approval]
///
/// Sizes are the Material 3 defaults, so existing layouts keep their
/// metrics; text styles use the bundled 400 / 600 / 700 (900 only for big
/// display titles, [BenaaFonts.black]). Cairo has
/// tall Arabic ascenders and descenders, so the line height comes from the
/// font (no fixed `height`), which keeps diacritics unclipped.
abstract final class BenaaTypeScale {
  static const double displaySmall = 36;
  static const double headlineMedium = 28;
  static const double headlineSmall = 24;
  static const double titleLarge = 22;
  static const double titleMedium = 16;
  static const double titleSmall = 14;
  static const double bodyLarge = 16;
  static const double bodyMedium = 14;
  static const double bodySmall = 12;
  static const double labelLarge = 14;
  static const double labelMedium = 12;
  static const double labelSmall = 11;

  /// [Suggestion] Smallest text size in child screens (labels under rail
  /// icons on phones); child text is secondary to audio (NFR-A11Y-08).
  static const double childMinimum = 12;

  /// [Suggestion] Smallest body text size in adult screens.
  static const double adultBodyMinimum = 14;
}
