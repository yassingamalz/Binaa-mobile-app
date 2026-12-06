import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// Soft shadows (elevation). [Suggestion – pending BK-019 approval]
///
/// Only two levels: one low, diffuse shadow keeps the calm look of the
/// references. Low-stimulation and high-contrast modes use [none] (see
/// `BenaaTokens.cardShadow`). Shadow colour is [BenaaColors.primaryDark] at
/// 8 % / 16 % opacity, never black.
abstract final class BenaaShadows {
  /// Flat (level 0): low-stimulation and high-contrast modes.
  static const List<BoxShadow> none = [];

  /// Cards and tiles.
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x1468027C), blurRadius: 16, offset: Offset(0, 4)),
  ];

  /// Primary buttons.
  static const List<BoxShadow> button = [
    BoxShadow(color: Color(0x2968027C), blurRadius: 12, offset: Offset(0, 4)),
  ];
}

/// Gradients of buttons, backgrounds and decorative waves.
abstract final class BenaaGradients {
  /// Primary button fill (purple to dark purple).
  static const LinearGradient primaryButton = LinearGradient(
    colors: [BenaaColors.primary, BenaaColors.primaryDark],
  );

  /// Calm background of the child and welcome screens.
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BenaaColors.surfaceLavender, BenaaColors.surfaceWarm],
  );

  /// Main decorative wave (purple to magenta).
  static const LinearGradient wavePurple = LinearGradient(
    colors: [BenaaColors.primary, BenaaColors.secondary],
  );

  /// Secondary decorative wave (orange to light orange).
  static const LinearGradient waveOrange = LinearGradient(
    colors: [BenaaColors.tertiary, BenaaColors.tertiaryLight],
  );

  /// Faint lilac wave behind content.
  static const LinearGradient waveLilac = LinearGradient(
    colors: [Color(0x33C77DDB), Color(0x14C77DDB)],
  );

  /// Painted sky of the training card (child home, BK-034): light blue at
  /// the top fading to a pale green-white horizon. Standard mode only.
  static const LinearGradient paintedSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF8FCBF4), Color(0xFFCDE8FA), Color(0xFFEAF5E2)],
    stops: [0, 0.55, 1],
  );
}
