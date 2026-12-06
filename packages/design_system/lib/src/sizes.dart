/// Minimum sizes (CLAUDE.md section 9).
abstract final class BenaaSizes {
  /// Minimum touch target for every interactive element (Material: 48 dp;
  /// Apple: 44 pt).
  static const double minTouchTarget = 48;

  /// [Suggestion] Minimum touch target for child game elements.
  static const double childTouchTarget = 64;

  /// Readable line length limit for text blocks on wide screens.
  static const double maxContentWidth = 960;

  /// Width of the child navigation rail on phones (short side < 600).
  static const double railWidthCompact = 76;

  /// Width of the child navigation rail on tablets.
  static const double railWidth = 96;

  /// Height of primary and outlined buttons.
  static const double buttonHeight = 56;

  /// Height of progress bars.
  static const double progressBarHeight = 8;
}
