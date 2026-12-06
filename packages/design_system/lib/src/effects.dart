import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// Soft shadows. [Suggestion – pending BK-019] One low, diffuse shadow
/// keeps the calm look of the references (low stimulation).
abstract final class BenaaShadows {
  /// Cards and tiles.
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x146A1B9A), blurRadius: 16, offset: Offset(0, 4)),
  ];

  /// Primary buttons.
  static const List<BoxShadow> button = [
    BoxShadow(color: Color(0x296A1B9A), blurRadius: 12, offset: Offset(0, 4)),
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
    colors: [BenaaColors.tertiary, Color(0xFFFFC46B)],
  );

  /// Faint lilac wave behind content.
  static const LinearGradient waveLilac = LinearGradient(
    colors: [Color(0x33C77DDB), Color(0x14C77DDB)],
  );
}
