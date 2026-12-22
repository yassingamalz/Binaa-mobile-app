import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../welcome/welcome_waves.dart';
import 'binaa_logo.dart';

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
  /// on every phone, one larger set on tablets (D61 C, [BinaaFixedSizes]).
  static double scale(Size size, EdgeInsets padding) =>
      BinaaFixedSizes.scale(referenceWidth, size);

  /// Height of the logo box (the logo file, transparent margin included).
  static double logoHeight(Size size, EdgeInsets padding) =>
      math.max(267 * scale(size, padding) * 1.28, 96);

  /// Top of the logo: just under the status bar, clear of the corner wave.
  static double logoTop(Size size, EdgeInsets padding) {
    final logoWidth = logoHeight(size, padding) * binaaLogoAspectRatio;
    final left = (size.width - logoWidth) / 2;
    return math.max(
      padding.top + BinaaSpacing.xxs,
      WelcomeWaves.cornerDepth(size, left, left + logoWidth) + BinaaSpacing.xs,
    );
  }

  /// Clear gap between the logo and the text under it, so the text never
  /// touches the logo (phone test 2026-12-08).
  static double gapBelowLogo(Size size, EdgeInsets padding) =>
      math.max(36 * scale(size, padding), BinaaSpacing.md + BinaaSpacing.xs);
}
