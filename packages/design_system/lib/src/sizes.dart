/// Minimum sizes (CLAUDE.md section 9).
abstract final class BenaaSizes {
  /// Minimum touch target for every interactive element (Material: 48 dp;
  /// Apple: 44 pt).
  static const double minTouchTarget = 48;

  /// [Suggestion] Minimum touch target for child game elements.
  static const double childTouchTarget = 64;

  /// [Suggestion] Minimum gap between two child game targets, so that a
  /// near-miss does not hit a neighbour (NFR-A11Y-02).
  static const double childTargetGap = 16;

  /// [Suggestion] Size of the always-visible audio replay control in play
  /// (NFR-A11Y-08).
  static const double replayButton = 72;

  /// Standard icon size in adult screens and the rail.
  static const double icon = 24;

  /// Icon size in child screens (rail, tiles, game controls).
  static const double iconChild = 32;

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
