import 'package:material_ui/material_ui.dart';

import 'sizes.dart';
import 'spacing.dart';
import 'tokens.dart';
import 'typography.dart';

/// Builds the Benaa Material 3 themes from the design tokens.
///
/// One builder ([fromTokens]) serves the three modes, so every component
/// follows the same rules; [BenaaTokens] is attached as a theme extension
/// for custom widgets (`BenaaTokens.of(context)`).
abstract final class BenaaTheme {
  /// Standard (default) theme.
  static ThemeData light() => fromTokens(BenaaTokens.standard);

  /// Low-stimulation theme (NFR-A11Y-06).
  static ThemeData lowStimulation() => fromTokens(BenaaTokens.lowStimulation);

  /// High-contrast theme (NFR-A11Y-05).
  static ThemeData highContrast() => fromTokens(BenaaTokens.highContrast);

  /// Theme of one [mode].
  static ThemeData forMode(BenaaThemeMode mode) =>
      fromTokens(BenaaTokens.forMode(mode));

  /// Theme for the two independent comfort settings (D33).
  static ThemeData resolve({
    required bool lowStimulation,
    required bool highContrast,
  }) => fromTokens(
    BenaaTokens.resolve(
      lowStimulation: lowStimulation,
      highContrast: highContrast,
    ),
  );

  /// Builds a theme from any token set.
  static ThemeData fromTokens(BenaaTokens t) {
    final highContrast = t.mode == BenaaThemeMode.highContrast;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: t.primary,
      contrastLevel: highContrast ? 1 : 0,
      primary: t.primary,
      onPrimary: t.onPrimary,
      primaryContainer: t.primaryDark,
      onPrimaryContainer: t.onPrimary,
      secondary: t.secondaryDeep,
      onSecondary: t.onPrimary,
      tertiary: t.tertiary,
      onTertiary: t.onTertiary,
      error: t.error,
      onError: t.onPrimary,
      surface: t.surface,
      onSurface: t.ink,
      onSurfaceVariant: t.inkMuted,
      surfaceContainerLowest: t.surfaceCard,
      surfaceContainerHighest: t.surfaceTint,
      outline: t.outlineStrong,
      outlineVariant: t.outline,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: BenaaFonts.family,
      package: BenaaFonts.package,
      scaffoldBackgroundColor: t.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      focusColor: t.focus.withValues(alpha: 0.24),
      extensions: [t],
    );

    TextStyle? style(
      TextStyle? s,
      double size,
      FontWeight weight,
      Color color,
    ) => s?.copyWith(fontSize: size, fontWeight: weight, color: color);

    final b = base.textTheme;
    final textTheme = b.copyWith(
      displaySmall: style(
        b.displaySmall,
        BenaaTypeScale.displaySmall,
        BenaaFonts.extraBold,
        t.primaryDark,
      ),
      headlineMedium: style(
        b.headlineMedium,
        BenaaTypeScale.headlineMedium,
        BenaaFonts.extraBold,
        t.primaryDark,
      ),
      headlineSmall: style(
        b.headlineSmall,
        BenaaTypeScale.headlineSmall,
        BenaaFonts.extraBold,
        t.primaryDark,
      ),
      titleLarge: style(
        b.titleLarge,
        BenaaTypeScale.titleLarge,
        BenaaFonts.semiBold,
        t.primaryDark,
      ),
      titleMedium: style(
        b.titleMedium,
        BenaaTypeScale.titleMedium,
        BenaaFonts.semiBold,
        t.ink,
      ),
      titleSmall: style(
        b.titleSmall,
        BenaaTypeScale.titleSmall,
        BenaaFonts.semiBold,
        t.ink,
      ),
      bodyLarge: style(
        b.bodyLarge,
        BenaaTypeScale.bodyLarge,
        BenaaFonts.regular,
        t.inkMuted,
      ),
      bodyMedium: style(
        b.bodyMedium,
        BenaaTypeScale.bodyMedium,
        BenaaFonts.regular,
        t.inkMuted,
      ),
      bodySmall: style(
        b.bodySmall,
        BenaaTypeScale.bodySmall,
        BenaaFonts.regular,
        t.inkMuted,
      ),
      labelLarge: b.labelLarge?.copyWith(
        fontSize: BenaaTypeScale.labelLarge,
        fontWeight: BenaaFonts.extraBold,
      ),
      // Material's default w500 is not bundled; use the bundled 600.
      labelMedium: b.labelMedium?.copyWith(
        fontSize: BenaaTypeScale.labelMedium,
        fontWeight: BenaaFonts.semiBold,
      ),
      labelSmall: b.labelSmall?.copyWith(
        fontSize: BenaaTypeScale.labelSmall,
        fontWeight: BenaaFonts.semiBold,
      ),
    );

    final outlineSide = BorderSide(
      color: t.outlineStrong,
      width: t.outlineWidth,
    );
    const buttonMinimum = Size(
      BenaaSizes.minTouchTarget,
      BenaaSizes.buttonHeight,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: BenaaSpacing.lg);
    final hcButtonSide = highContrast
        ? BorderSide(color: t.ink, width: t.outlineWidth)
        : BorderSide.none;

    return base.copyWith(
      textTheme: textTheme,
      // Flat cards with a soft outline: calm look (low stimulation) and
      // deterministic golden images (no blurred shadows). High contrast:
      // 2 dp black outline.
      cardTheme: CardThemeData(
        color: t.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BenaaRadius.lg),
          side: BorderSide(color: t.outline, width: t.outlineWidth),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.progress,
        linearTrackColor: t.progressTrack,
        linearMinHeight: BenaaSizes.progressBarHeight,
        borderRadius: BorderRadius.circular(BenaaRadius.sm),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.primary,
          foregroundColor: t.onPrimary,
          minimumSize: buttonMinimum,
          padding: buttonPadding,
          shape: const StadiumBorder(),
          side: hcButtonSide,
          textStyle: textTheme.titleMedium,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.surfaceCard,
          foregroundColor: t.primaryDark,
          minimumSize: buttonMinimum,
          padding: buttonPadding,
          elevation: 0,
          shape: const StadiumBorder(),
          side: highContrast ? outlineSide : BorderSide.none,
          textStyle: textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.primaryDark,
          minimumSize: buttonMinimum,
          padding: buttonPadding,
          side: BorderSide(
            color: highContrast ? t.ink : t.primary,
            width: t.outlineWidth,
          ),
          shape: const StadiumBorder(),
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.primaryDark,
          minimumSize: const Size(
            BenaaSizes.minTouchTarget,
            BenaaSizes.minTouchTarget,
          ),
          textStyle: textTheme.titleSmall,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: t.primaryDark,
          minimumSize: const Size(
            BenaaSizes.minTouchTarget,
            BenaaSizes.minTouchTarget,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceCard,
        selectedColor: t.surfaceTint,
        checkmarkColor: t.primaryDark,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: t.ink,
          fontWeight: BenaaFonts.semiBold,
        ),
        side: outlineSide,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: BenaaSpacing.sm,
          vertical: BenaaSpacing.xs,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: highContrast ? 0 : 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BenaaRadius.xl),
          side: highContrast ? outlineSide : BorderSide.none,
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: t.surfaceCard,
        indicatorColor: t.primary,
        selectedIconTheme: IconThemeData(
          color: t.onPrimary,
          size: BenaaSizes.iconChild,
        ),
        unselectedIconTheme: IconThemeData(
          color: t.tertiary,
          size: BenaaSizes.iconChild,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: t.primaryDark,
          fontWeight: BenaaFonts.extraBold,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: t.ink,
          fontWeight: BenaaFonts.semiBold,
        ),
        minWidth: BenaaSizes.railWidthCompact,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(BenaaSizes.minTouchTarget, BenaaSizes.minTouchTarget),
          ),
          side: WidgetStatePropertyAll(outlineSide),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: BenaaFonts.semiBold),
          ),
        ),
      ),
    );
  }
}
