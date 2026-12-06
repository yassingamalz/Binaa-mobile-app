/// Material 3 window size classes (CLAUDE.md section 9).
enum WindowSizeClass {
  /// Width below 600 dp (phones in portrait).
  compact,

  /// Width 600–839 dp (phones in landscape, small tablets in portrait).
  medium,

  /// Width 840 dp and above (tablets in landscape, large tablets).
  expanded;

  /// Size class for a given logical [width].
  static WindowSizeClass fromWidth(double width) {
    if (width < BenaaBreakpoints.medium) return WindowSizeClass.compact;
    if (width < BenaaBreakpoints.expanded) return WindowSizeClass.medium;
    return WindowSizeClass.expanded;
  }
}

/// Breakpoint widths in logical pixels.
abstract final class BenaaBreakpoints {
  /// Smallest width of the medium class.
  static const double medium = 600;

  /// Smallest width of the expanded class.
  static const double expanded = 840;
}
