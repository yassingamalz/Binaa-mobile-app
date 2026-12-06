import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'effects.dart';
import 'motion.dart';
import 'spacing.dart';

/// Visual mode of the app (NFR-A11Y-05, NFR-A11Y-06; D33: guardians may
/// switch the comfort settings).
enum BenaaThemeMode {
  /// Default look of the references (gradients, soft waves, shadows).
  standard,

  /// Calm look: muted colours, flat backgrounds, no shadows, no idle
  /// animations or celebration effects.
  lowStimulation,

  /// Strong contrast: black text on white, dark brand fills, 2 dp black
  /// outlines, no gradients or decorative waves. Targets 7:1 for text.
  highContrast,
}

/// Mode-dependent design tokens, attached to the theme as a
/// [ThemeExtension].
///
/// Read with [BenaaTokens.of]. Static token classes ([BenaaColors],
/// [BenaaShadows], [BenaaGradients]) hold the standard-mode values; widgets
/// that must follow the low-stimulation and high-contrast modes read the
/// same roles from here.
///
/// [Suggestion – pending BK-019 approval] Brand values are estimates until
/// the vector logo (AR-001) arrives.
@immutable
class BenaaTokens extends ThemeExtension<BenaaTokens> {
  const BenaaTokens({
    required this.mode,
    required this.primary,
    required this.onPrimary,
    required this.primaryDark,
    required this.secondary,
    required this.secondaryDeep,
    required this.tertiary,
    required this.onTertiary,
    required this.surface,
    required this.surfaceCard,
    required this.surfaceTint,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.ink,
    required this.inkMuted,
    required this.outline,
    required this.outlineStrong,
    required this.outlineWidth,
    required this.progress,
    required this.progressTrack,
    required this.star,
    required this.success,
    required this.error,
    required this.focus,
    required this.focusWidth,
    required this.placeholder,
    required this.onPlaceholder,
    required this.cardShadow,
    required this.buttonShadow,
    required this.primaryButtonGradient,
    required this.decorativeWaves,
    required this.idleAnimations,
    required this.celebrationEffects,
    required this.durationShort,
    required this.durationMedium,
  });

  /// Standard mode: the values of [BenaaColors], [BenaaShadows] and
  /// [BenaaGradients].
  static const BenaaTokens standard = BenaaTokens(
    mode: BenaaThemeMode.standard,
    primary: BenaaColors.primary,
    onPrimary: BenaaColors.white,
    primaryDark: BenaaColors.primaryDark,
    secondary: BenaaColors.secondary,
    secondaryDeep: BenaaColors.secondaryDeep,
    tertiary: BenaaColors.tertiary,
    onTertiary: BenaaColors.ink,
    surface: BenaaColors.surfaceBlush,
    surfaceCard: BenaaColors.white,
    surfaceTint: BenaaColors.surfaceLilac,
    backgroundTop: BenaaColors.surfaceLavender,
    backgroundBottom: BenaaColors.surfaceWarm,
    ink: BenaaColors.ink,
    inkMuted: BenaaColors.inkMuted,
    outline: BenaaColors.outlineSoft,
    outlineStrong: BenaaColors.outlineStrong,
    outlineWidth: 1,
    progress: BenaaColors.progress,
    progressTrack: BenaaColors.progressTrack,
    star: BenaaColors.star,
    success: BenaaColors.success,
    error: BenaaColors.error,
    focus: BenaaColors.focus,
    focusWidth: 3,
    placeholder: BenaaColors.placeholder,
    onPlaceholder: BenaaColors.onPlaceholder,
    cardShadow: BenaaShadows.soft,
    buttonShadow: BenaaShadows.button,
    primaryButtonGradient: BenaaGradients.primaryButton,
    decorativeWaves: true,
    idleAnimations: true,
    celebrationEffects: true,
    durationShort: BenaaMotion.short,
    durationMedium: BenaaMotion.medium,
  );

  /// Low-stimulation mode [Suggestion]: muted brand colours, one flat warm
  /// background, no shadows, gradients, waves, idle animations or
  /// celebration effects. Text contrast stays at least AA.
  static const BenaaTokens lowStimulation = BenaaTokens(
    mode: BenaaThemeMode.lowStimulation,
    primary: Color(0xFF6D3A7E),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF57305F),
    secondary: Color(0xFFB8689A),
    secondaryDeep: Color(0xFFA04A7C),
    tertiary: Color(0xFFD9A35B),
    onTertiary: Color(0xFF3B2A45),
    surface: Color(0xFFF8F5F3),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceTint: Color(0xFFF1ECF2),
    backgroundTop: Color(0xFFF8F5F3),
    backgroundBottom: Color(0xFFF8F5F3),
    ink: Color(0xFF3B2A45),
    inkMuted: Color(0xFF66596E),
    outline: Color(0xFFE6E0E8),
    outlineStrong: Color(0xFF8A7A94),
    outlineWidth: 1,
    progress: Color(0xFF3F7F5A),
    progressTrack: Color(0xFFE4E0E6),
    star: Color(0xFFE3B65C),
    success: Color(0xFF3F7F5A),
    error: Color(0xFFA2423A),
    focus: Color(0xFF1D5FBF),
    focusWidth: 3,
    placeholder: Color(0xFFE2DFE4),
    onPlaceholder: Color(0xFF55505C),
    cardShadow: BenaaShadows.none,
    buttonShadow: BenaaShadows.none,
    primaryButtonGradient: null,
    decorativeWaves: false,
    idleAnimations: false,
    celebrationEffects: false,
    durationShort: BenaaMotion.fade,
    durationMedium: BenaaMotion.fade,
  );

  /// High-contrast mode [Suggestion]: black text on white, dark brand
  /// fills with white text, 2 dp black outlines, no gradients or waves.
  /// Text targets WCAG AAA (7:1).
  static const BenaaTokens highContrast = BenaaTokens(
    mode: BenaaThemeMode.highContrast,
    primary: Color(0xFF4A0060),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF2E003C),
    secondary: Color(0xFF8A0052),
    secondaryDeep: Color(0xFF8A0052),
    tertiary: Color(0xFF7A3E00),
    onTertiary: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceTint: Color(0xFFF2E6F7),
    backgroundTop: Color(0xFFFFFFFF),
    backgroundBottom: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    inkMuted: Color(0xFF1F1F1F),
    outline: Color(0xFF000000),
    outlineStrong: Color(0xFF000000),
    outlineWidth: 2,
    progress: Color(0xFF00632B),
    progressTrack: Color(0xFFE0E0E0),
    star: Color(0xFF8A5300),
    success: Color(0xFF00632B),
    error: Color(0xFF8C0009),
    focus: Color(0xFF000000),
    focusWidth: 4,
    placeholder: Color(0xFFE0E0E0),
    onPlaceholder: Color(0xFF000000),
    cardShadow: BenaaShadows.none,
    buttonShadow: BenaaShadows.none,
    primaryButtonGradient: null,
    decorativeWaves: false,
    idleAnimations: true,
    celebrationEffects: true,
    durationShort: BenaaMotion.short,
    durationMedium: BenaaMotion.medium,
  );

  /// Token set of one [mode].
  static BenaaTokens forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  /// Combines the two comfort settings (they are independent toggles):
  /// high contrast decides the colours and outlines, low stimulation
  /// decides decoration and motion.
  static BenaaTokens resolve({
    required bool lowStimulation,
    required bool highContrast,
  }) {
    if (highContrast && lowStimulation) {
      return BenaaTokens.highContrast.copyWith(
        idleAnimations: false,
        celebrationEffects: false,
        durationShort: BenaaMotion.fade,
        durationMedium: BenaaMotion.fade,
      );
    }
    if (highContrast) return BenaaTokens.highContrast;
    if (lowStimulation) return BenaaTokens.lowStimulation;
    return BenaaTokens.standard;
  }

  /// Tokens of the nearest theme; standard tokens when the theme has none.
  static BenaaTokens of(BuildContext context) =>
      Theme.of(context).extension<BenaaTokens>() ?? standard;

  final BenaaThemeMode mode;

  /// Main brand fill (buttons, selected rail item).
  final Color primary;

  /// Text and icons on [primary], [secondaryDeep] and gradients.
  final Color onPrimary;

  /// Headlines and pressed states.
  final Color primaryDark;

  /// Magenta for decoration and large shapes.
  final Color secondary;

  /// Magenta fill that carries [onPrimary] text or icons.
  final Color secondaryDeep;

  /// Orange accent (icons, decoration).
  final Color tertiary;

  /// Text and icons on [tertiary].
  final Color onTertiary;

  /// Scaffold background.
  final Color surface;

  /// Cards, tiles, dialogs, rail.
  final Color surfaceCard;

  /// Tinted / selected surfaces (chips, tip card).
  final Color surfaceTint;

  /// Top and bottom of the child-screen background gradient (equal values
  /// mean a flat background).
  final Color backgroundTop;
  final Color backgroundBottom;

  /// Main text.
  final Color ink;

  /// Secondary text.
  final Color inkMuted;

  /// Decorative card outline.
  final Color outline;

  /// Boundary of interactive components without fill (≥ 3:1).
  final Color outlineStrong;

  /// Width of card and component outlines.
  final double outlineWidth;

  final Color progress;
  final Color progressTrack;
  final Color star;
  final Color success;
  final Color error;

  /// Focus ring colour and width (keyboard, switch access).
  final Color focus;
  final double focusWidth;

  final Color placeholder;
  final Color onPlaceholder;

  /// Shadows of cards and buttons (empty list = flat).
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> buttonShadow;

  /// Gradient of the primary button; `null` means a flat [primary] fill.
  final Gradient? primaryButtonGradient;

  /// Whether the decorative waves are painted (`BenaaWaveBackground`).
  final bool decorativeWaves;

  /// Whether looping idle animations (breathing mascot, floating icons)
  /// may run.
  final bool idleAnimations;

  /// Whether reward effects (confetti, particles, bounces) may run.
  final bool celebrationEffects;

  /// Durations of small state changes and of enter / exit transitions.
  final Duration durationShort;
  final Duration durationMedium;

  /// Background gradient of the child and welcome screens.
  LinearGradient get backgroundGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundTop, backgroundBottom],
  );

  /// Decoration of a card or tile in this mode.
  BoxDecoration cardDecoration({double radius = BenaaRadius.lg}) =>
      BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: Border.all(color: outline, width: outlineWidth),
        boxShadow: cardShadow,
      );

  /// Decoration of the primary (gradient) button in this mode.
  BoxDecoration primaryButtonDecoration({double radius = BenaaRadius.xl}) =>
      BoxDecoration(
        color: primaryButtonGradient == null ? primary : null,
        gradient: primaryButtonGradient,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: mode == BenaaThemeMode.highContrast
            ? Border.all(color: ink, width: outlineWidth)
            : null,
        boxShadow: buttonShadow,
      );

  @override
  BenaaTokens copyWith({
    BenaaThemeMode? mode,
    Color? primary,
    Color? onPrimary,
    Color? primaryDark,
    Color? secondary,
    Color? secondaryDeep,
    Color? tertiary,
    Color? onTertiary,
    Color? surface,
    Color? surfaceCard,
    Color? surfaceTint,
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? ink,
    Color? inkMuted,
    Color? outline,
    Color? outlineStrong,
    double? outlineWidth,
    Color? progress,
    Color? progressTrack,
    Color? star,
    Color? success,
    Color? error,
    Color? focus,
    double? focusWidth,
    Color? placeholder,
    Color? onPlaceholder,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? buttonShadow,
    Gradient? primaryButtonGradient,
    bool clearPrimaryButtonGradient = false,
    bool? decorativeWaves,
    bool? idleAnimations,
    bool? celebrationEffects,
    Duration? durationShort,
    Duration? durationMedium,
  }) {
    return BenaaTokens(
      mode: mode ?? this.mode,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDark: primaryDark ?? this.primaryDark,
      secondary: secondary ?? this.secondary,
      secondaryDeep: secondaryDeep ?? this.secondaryDeep,
      tertiary: tertiary ?? this.tertiary,
      onTertiary: onTertiary ?? this.onTertiary,
      surface: surface ?? this.surface,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceTint: surfaceTint ?? this.surfaceTint,
      backgroundTop: backgroundTop ?? this.backgroundTop,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      outlineWidth: outlineWidth ?? this.outlineWidth,
      progress: progress ?? this.progress,
      progressTrack: progressTrack ?? this.progressTrack,
      star: star ?? this.star,
      success: success ?? this.success,
      error: error ?? this.error,
      focus: focus ?? this.focus,
      focusWidth: focusWidth ?? this.focusWidth,
      placeholder: placeholder ?? this.placeholder,
      onPlaceholder: onPlaceholder ?? this.onPlaceholder,
      cardShadow: cardShadow ?? this.cardShadow,
      buttonShadow: buttonShadow ?? this.buttonShadow,
      primaryButtonGradient: clearPrimaryButtonGradient
          ? null
          : primaryButtonGradient ?? this.primaryButtonGradient,
      decorativeWaves: decorativeWaves ?? this.decorativeWaves,
      idleAnimations: idleAnimations ?? this.idleAnimations,
      celebrationEffects: celebrationEffects ?? this.celebrationEffects,
      durationShort: durationShort ?? this.durationShort,
      durationMedium: durationMedium ?? this.durationMedium,
    );
  }

  @override
  BenaaTokens lerp(BenaaTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final step = t < 0.5 ? this : other;
    return BenaaTokens(
      mode: step.mode,
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      primaryDark: c(primaryDark, other.primaryDark),
      secondary: c(secondary, other.secondary),
      secondaryDeep: c(secondaryDeep, other.secondaryDeep),
      tertiary: c(tertiary, other.tertiary),
      onTertiary: c(onTertiary, other.onTertiary),
      surface: c(surface, other.surface),
      surfaceCard: c(surfaceCard, other.surfaceCard),
      surfaceTint: c(surfaceTint, other.surfaceTint),
      backgroundTop: c(backgroundTop, other.backgroundTop),
      backgroundBottom: c(backgroundBottom, other.backgroundBottom),
      ink: c(ink, other.ink),
      inkMuted: c(inkMuted, other.inkMuted),
      outline: c(outline, other.outline),
      outlineStrong: c(outlineStrong, other.outlineStrong),
      outlineWidth: lerpDouble(outlineWidth, other.outlineWidth, t)!,
      progress: c(progress, other.progress),
      progressTrack: c(progressTrack, other.progressTrack),
      star: c(star, other.star),
      success: c(success, other.success),
      error: c(error, other.error),
      focus: c(focus, other.focus),
      focusWidth: lerpDouble(focusWidth, other.focusWidth, t)!,
      placeholder: c(placeholder, other.placeholder),
      onPlaceholder: c(onPlaceholder, other.onPlaceholder),
      cardShadow: step.cardShadow,
      buttonShadow: step.buttonShadow,
      primaryButtonGradient: step.primaryButtonGradient,
      decorativeWaves: step.decorativeWaves,
      idleAnimations: step.idleAnimations,
      celebrationEffects: step.celebrationEffects,
      durationShort: step.durationShort,
      durationMedium: step.durationMedium,
    );
  }
}
