import 'package:material_ui/material_ui.dart';

import 'sizes.dart';
import 'spacing.dart';
import 'tokens.dart';
import 'typography.dart';

/// Builds the Binaa Material 3 themes from the design tokens.
///
/// One builder ([fromTokens]) serves the three modes, so every component
/// follows the same rules; [BinaaTokens] is attached as a theme extension
/// for custom widgets (`BinaaTokens.of(context)`).
abstract final class BinaaTheme {
  /// Standard (default) theme.
  static ThemeData light() => fromTokens(BinaaTokens.standard);

  /// Low-stimulation theme (NFR-A11Y-06).
  static ThemeData lowStimulation() => fromTokens(BinaaTokens.lowStimulation);

  /// High-contrast theme (NFR-A11Y-05).
  static ThemeData highContrast() => fromTokens(BinaaTokens.highContrast);

  /// Theme of one [mode].
  static ThemeData forMode(BinaaThemeMode mode) =>
      fromTokens(BinaaTokens.forMode(mode));

  /// Theme for the two independent comfort settings (D33).
  static ThemeData resolve({
    required bool lowStimulation,
    required bool highContrast,
  }) => fromTokens(
    BinaaTokens.resolve(
      lowStimulation: lowStimulation,
      highContrast: highContrast,
    ),
  );

  /// Builds a theme from any token set.
  static ThemeData fromTokens(BinaaTokens t) {
    final highContrast = t.mode == BinaaThemeMode.highContrast;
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
      fontFamily: BinaaFonts.family,
      package: BinaaFonts.package,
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
        BinaaTypeScale.displaySmall,
        BinaaFonts.extraBold,
        t.primaryDark,
      ),
      headlineMedium: style(
        b.headlineMedium,
        BinaaTypeScale.headlineMedium,
        BinaaFonts.extraBold,
        t.primaryDark,
      ),
      headlineSmall: style(
        b.headlineSmall,
        BinaaTypeScale.headlineSmall,
        BinaaFonts.extraBold,
        t.primaryDark,
      ),
      titleLarge: style(
        b.titleLarge,
        BinaaTypeScale.titleLarge,
        BinaaFonts.semiBold,
        t.primaryDark,
      ),
      titleMedium: style(
        b.titleMedium,
        BinaaTypeScale.titleMedium,
        BinaaFonts.semiBold,
        t.ink,
      ),
      titleSmall: style(
        b.titleSmall,
        BinaaTypeScale.titleSmall,
        BinaaFonts.semiBold,
        t.ink,
      ),
      bodyLarge: style(
        b.bodyLarge,
        BinaaTypeScale.bodyLarge,
        BinaaFonts.regular,
        t.inkMuted,
      ),
      bodyMedium: style(
        b.bodyMedium,
        BinaaTypeScale.bodyMedium,
        BinaaFonts.regular,
        t.inkMuted,
      ),
      bodySmall: style(
        b.bodySmall,
        BinaaTypeScale.bodySmall,
        BinaaFonts.regular,
        t.inkMuted,
      ),
      labelLarge: b.labelLarge?.copyWith(
        fontSize: BinaaTypeScale.labelLarge,
        fontWeight: BinaaFonts.extraBold,
      ),
      // Material's default w500 is not bundled; use the bundled 600.
      labelMedium: b.labelMedium?.copyWith(
        fontSize: BinaaTypeScale.labelMedium,
        fontWeight: BinaaFonts.semiBold,
      ),
      labelSmall: b.labelSmall?.copyWith(
        fontSize: BinaaTypeScale.labelSmall,
        fontWeight: BinaaFonts.semiBold,
      ),
    );

    final outlineSide = BorderSide(
      color: t.outlineStrong,
      width: t.outlineWidth,
    );
    const buttonMinimum = Size(
      BinaaSizes.minTouchTarget,
      BinaaSizes.buttonHeight,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: BinaaSpacing.lg);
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
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          side: BorderSide(color: t.outline, width: t.outlineWidth),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.progress,
        linearTrackColor: t.progressTrack,
        linearMinHeight: BinaaSizes.progressBarHeight,
        borderRadius: BorderRadius.circular(BinaaRadius.sm),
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
            BinaaSizes.minTouchTarget,
            BinaaSizes.minTouchTarget,
          ),
          textStyle: textTheme.titleSmall,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: t.primaryDark,
          minimumSize: const Size(
            BinaaSizes.minTouchTarget,
            BinaaSizes.minTouchTarget,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceCard,
        selectedColor: t.surfaceTint,
        checkmarkColor: t.primaryDark,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: t.ink,
          fontWeight: BinaaFonts.semiBold,
        ),
        side: outlineSide,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: BinaaSpacing.sm,
          vertical: BinaaSpacing.xs,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: highContrast ? 0 : 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BinaaRadius.xl),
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
          size: BinaaSizes.iconChild,
        ),
        unselectedIconTheme: IconThemeData(
          color: t.tertiary,
          size: BinaaSizes.iconChild,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: t.primaryDark,
          fontWeight: BinaaFonts.extraBold,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: t.ink,
          fontWeight: BinaaFonts.semiBold,
        ),
        minWidth: BinaaSizes.railWidthCompact,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(BinaaSizes.minTouchTarget, BinaaSizes.minTouchTarget),
          ),
          side: WidgetStatePropertyAll(outlineSide),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: BinaaFonts.semiBold),
          ),
        ),
      ),
    );
  }
}
