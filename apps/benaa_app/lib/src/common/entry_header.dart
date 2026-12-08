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

  /// Scale of the welcome reference on a screen of [size]: width / 864 on
  /// phones, min(width / 864, height / 1536) on tablets.
  static double scale(Size size, EdgeInsets padding) {
    final width = size.width - padding.horizontal;
    if (size.shortestSide < BenaaBreakpoints.medium) {
      return width / referenceWidth;
    }
    return math.min(
      width / referenceWidth,
      (size.height - padding.vertical) / referenceHeight,
    );
  }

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
