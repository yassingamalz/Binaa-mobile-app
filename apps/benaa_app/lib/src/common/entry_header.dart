import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../welcome/welcome_waves.dart';
import 'benaa_logo.dart';

/// The logo of the portrait entry screens – welcome A02 and picker A04 –
/// at the same size and place on both, so it does not move when the
/// picker opens (user choice A, 2026-12-08). Sizes from the welcome
/// reference (BK-103_01, 864 × 1536 px).
abstract final class EntryHeader {
  /// Width of the welcome reference.
  static const double referenceWidth = 864;

  /// Height of the welcome reference.
  static const double referenceHeight = 1536;

  /// Scale of the welcome reference for text, buttons and logo: the same
  /// on every phone, one larger set on tablets (D61 C, [FixedSizes]).
  static double scale(Size size, EdgeInsets padding) =>
      FixedSizes.scale(referenceWidth, size);

  /// Height of the logo box (the logo file, transparent margin included).
  static double logoHeight(Size size, EdgeInsets padding) =>
      math.max(267 * scale(size, padding) * 1.28, 96);

  /// Top of the logo: just under the status bar, clear of the corner wave.
  static double logoTop(Size size, EdgeInsets padding) {
    final logoWidth = logoHeight(size, padding) * benaaLogoAspectRatio;
    final left = (size.width - logoWidth) / 2;
    return math.max(
      padding.top + BenaaSpacing.xxs,
      WelcomeWaves.cornerDepth(size, left, left + logoWidth) + BenaaSpacing.xs,
    );
  }

  /// Clear gap between the logo and the text under it, so the text never
  /// touches the logo (phone test 2026-12-08).
  static double gapBelowLogo(Size size, EdgeInsets padding) =>
      math.max(36 * scale(size, padding), BenaaSpacing.md + BenaaSpacing.xs);
}

/// Sizes of text, buttons and logos on the entry screens (D61, user choice
/// C of 2026-12-08): the same on every phone – the size they have on the
/// iPhone-class phone the references were fitted on – and one slightly
/// larger set on tablets. Pictures, waves and spaces still follow the
/// screen.
abstract final class FixedSizes {
  /// Width (dp) of the phone whose sizes every phone gets.
  static const double phoneWidth = 393;

  /// Tablets (short side ≥ 600): this much larger than phones (user
  /// choice of 2026-12-08: ×1.5).
  static const double tabletFactor = 1.5;

  /// Screen dp per pixel of a reference [referenceWidth] px wide, for
  /// text, buttons and logos on a screen of [size]. A phone narrower than
  /// [phoneWidth] gets a little less, so that nothing is cut or wraps.
  static double scale(double referenceWidth, Size size) =>
      size.shortestSide < BenaaBreakpoints.medium
          ? math.min(size.shortestSide, phoneWidth) / referenceWidth
          : phoneWidth / referenceWidth * tabletFactor;
}
