/// Minimum sizes (CLAUDE.md section 9).
abstract final class BenaaSizes {
  /// Minimum touch target for every interactive element (Material: 48 dp;
  /// Apple: 44 pt).
  static const double minTouchTarget = 48;

  /// [Suggestion] Minimum touch target for child game elements.
  static const double childTouchTarget = 64;

  /// Readable line length limit for text blocks on wide screens.
  static const double maxContentWidth = 960;
}
