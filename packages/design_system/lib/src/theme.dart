import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'sizes.dart';
import 'spacing.dart';
import 'typography.dart';

/// Builds the Benaa Material 3 theme from the design tokens.
abstract final class BenaaTheme {
  /// Light theme (the only theme until low-stimulation and high-contrast
  /// modes are designed).
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: BenaaColors.primary,
      primary: BenaaColors.primary,
      onPrimary: BenaaColors.white,
      primaryContainer: BenaaColors.primaryDark,
      onPrimaryContainer: BenaaColors.white,
      secondary: BenaaColors.secondary,
      onSecondary: BenaaColors.white,
      tertiary: BenaaColors.tertiary,
      surface: BenaaColors.surfaceBlush,
      surfaceContainerLowest: BenaaColors.white,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: BenaaFonts.family,
      package: BenaaFonts.package,
      scaffoldBackgroundColor: BenaaColors.surfaceBlush,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );

    final textTheme = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: BenaaColors.primaryDark,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: BenaaColors.primaryDark,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: BenaaColors.primaryDark,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: BenaaColors.primaryDark,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      // Flat cards with a soft outline: calm look (low stimulation) and
      // deterministic golden images (no blurred shadows).
      cardTheme: CardThemeData(
        color: BenaaColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BenaaRadius.lg),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(BenaaSizes.minTouchTarget, BenaaSizes.minTouchTarget),
          ),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
