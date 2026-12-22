import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'breakpoints.dart';
import 'spacing.dart';

/// Sizes of text, buttons and logos on the child and entry screens (D61,
/// user choice C of 2026-12-08): the same on every phone – the size they
/// have on the iPhone-class phone the references were fitted on – and one
/// larger set on tablets. Pictures, waves and spaces still follow the
/// screen.
abstract final class BinaaFixedSizes {
  /// Width (dp) of the phone whose sizes every phone gets.
  static const double phoneWidth = 393;

  /// Tablets (short side ≥ 600): this much larger than phones (user
  /// choice of 2026-12-08: ×1.5).
  static const double tabletFactor = 1.5;

  /// Screen dp per pixel of a reference [referenceWidth] px wide, for
  /// text, buttons and logos on a screen of [size]. A phone narrower than
  /// [phoneWidth] gets a little less, so that nothing is cut or wraps.
  static double scale(double referenceWidth, Size size) =>
      size.shortestSide < BinaaBreakpoints.medium
      ? math.min(size.shortestSide, phoneWidth) / referenceWidth
      : phoneWidth / referenceWidth * tabletFactor;

  /// Factor `f` of [BinaaChildTypeScale] and [BinaaChildSizes] on a screen
  /// of [size]: 1 on the 393-dp phone, a little less on narrower phones,
  /// 1.5 on tablets.
  static double factor(Size size) => scale(phoneWidth, size);
}

/// Type scale of the child screens (BK-097): font sizes on the 393-dp
/// phone, multiplied by [BinaaFixedSizes.factor] in the screens. The
/// weights come from `BinaaFonts` (`extraBold` for everything
/// but [lead], [hint] and [subtitle], D69).
///
/// Larger than `BinaaTypeScale` on purpose: a child reads few, big words.
abstract final class BinaaChildTypeScale {
  /// One word that fills its card («قريبًا», coming-soon page).
  static const double splashWord = 48;

  /// Title of the main card ("today's training", C01).
  static const double heroTitle = 38;

  /// Title of a page and the greeting (C01, C02, one world).
  static const double pageTitle = 30;

  /// Title of a calm message (empty state).
  static const double messageTitle = 26;

  /// Label of the one main button of a screen.
  static const double buttonLarge = 24;

  /// Label of the buttons on cards and in messages.
  static const double button = 22;

  /// Label of two buttons side by side.
  static const double buttonSmall = 18;

  /// Number of a counter (stars, badges).
  static const double counter = 22;

  /// Title of an activity card.
  static const double cardTitle = 20;

  /// Line under the title of the main card.
  static const double lead = 19;

  /// Explanation of a message.
  static const double body = 18;

  /// Hint under a message.
  static const double hint = 17;

  /// Line under the title of a page.
  static const double subtitle = 16;

  /// Name on a world tile and text of small pills.
  static const double tileLabel = 15;

  /// Labels of the navigation rail on phones and on tablets (before the
  /// factor).
  static const double railLabelPhone = 14;
  static const double railLabelTablet = 15;
}

/// Layout metrics of the child screens (BK-097): dp on the 393-dp phone,
/// multiplied by [BinaaFixedSizes.factor] in the screens, except the rail
/// widths and the page margins, which are final dp values.
abstract final class BinaaChildSizes {
  /// Round avatar of the greeting.
  static const double avatar = 72;

  /// Corner radius of the big cards and of the world tiles.
  static const double cardRadius = 28;
  static const double tileRadius = 24;

  /// Widest world tile.
  static const double tileMaxWidth = 136;

  /// Width of a world tile without games yet ("later", U14).
  static const double tileLaterWidth = 78;

  /// Widest activity card.
  static const double activityCardMaxWidth = 240;

  /// Gap between cards or counters, and between world tiles.
  static const double cardGap = 16;
  static const double tileGap = 12;

  /// Height of the buttons on cards (the screens keep at least the touch
  /// target).
  static const double buttonHeight = 50;

  /// Height of the back button (at least the child touch target).
  static const double backButton = 52;

  /// Height, width and icon of a counter pill.
  static const double counterHeight = 44;
  static const double counterWidth = 132;
  static const double counterIcon = 30;

  /// Icon of a world beside its title.
  static const double titleIcon = 44;

  /// Golden rays beside a page title, and their gap to it.
  static const double titleRays = 26;
  static const double titleRaysGap = 12;

  /// Icon of a rail item.
  static const double railIcon = 34;

  /// Width of the items column of the child rail (D68 B), without the
  /// safe-area inset.
  static const double railWidthPhone = 84;
  static const double railWidthTablet = 126;

  /// Margin beside, and above and below, the content of a page; [compact]
  /// = phone (short side < 600).
  static double pageSide({required bool compact}) =>
      compact ? BinaaSpacing.md : BinaaSpacing.xl;
  static double pageVertical({required bool compact}) =>
      compact ? BinaaSpacing.sm : BinaaSpacing.lg;
}
