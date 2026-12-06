/// Bundled font family.
///
/// [Suggestion – pending BK-019] Cairo (SIL Open Font License 1.1) covers
/// Arabic and Latin in one family, so mixed text looks consistent.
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
  ];
}
