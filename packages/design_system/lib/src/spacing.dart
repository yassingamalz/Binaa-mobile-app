/// Spacing scale in logical pixels (4 dp grid).
///
/// [Suggestion – pending BK-019 approval] Values follow the common Material
/// 4/8 dp grid. See `docs/10-design-system.md` section 5.
abstract final class BenaaSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
}

/// Corner radii in logical pixels. [Suggestion – pending BK-019 approval]
///
/// Soft, rounded shapes as in the references: chips and small controls
/// [sm], inner tiles [md], cards and world tiles [lg], hero cards and pill
/// buttons [xl] (pill = height / 2).
abstract final class BenaaRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}
