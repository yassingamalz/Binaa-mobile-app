import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'effects.dart';
import 'motion.dart';
import 'spacing.dart';

/// Visual mode of the app (NFR-A11Y-05, NFR-A11Y-06; D33: guardians may
/// switch the comfort settings).
enum BinaaThemeMode {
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
/// Read with [BinaaTokens.of]. Static token classes ([BinaaColors],
/// [BinaaShadows], [BinaaGradients]) hold the standard-mode values; widgets
/// that must follow the low-stimulation and high-contrast modes read the
/// same roles from here.
///
/// [Suggestion – pending BK-019 approval] Brand values are estimates until
/// the vector logo (AR-001) arrives.
@immutable
class BinaaTokens extends ThemeExtension<BinaaTokens> {
  const BinaaTokens({
    required this.mode,
    required this.primary,
    required this.onPrimary,
    required this.primaryDark,
    required this.primaryLight,
    required this.secondary,
    required this.secondaryDeep,
    required this.tertiary,
    required this.tertiaryLight,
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
    required this.wavePurple,
    required this.waveOrange,
    required this.waveLilac,
    required this.paintedSky,
    required this.decorativeWaves,
    required this.idleAnimations,
    required this.celebrationEffects,
    required this.durationShort,
    required this.durationMedium,
  });

  /// Standard mode: the values of [BinaaColors], [BinaaShadows] and
  /// [BinaaGradients].
  static const BinaaTokens standard = BinaaTokens(
    mode: BinaaThemeMode.standard,
    primary: BinaaColors.primary,
    onPrimary: BinaaColors.white,
    primaryDark: BinaaColors.primaryDark,
    primaryLight: BinaaColors.primaryLight,
    secondary: BinaaColors.secondary,
    secondaryDeep: BinaaColors.secondaryDeep,
    tertiary: BinaaColors.tertiary,
    tertiaryLight: BinaaColors.tertiaryLight,
    onTertiary: BinaaColors.ink,
    surface: BinaaColors.surfaceBlush,
    surfaceCard: BinaaColors.white,
    surfaceTint: BinaaColors.surfaceLilac,
    backgroundTop: BinaaColors.surfaceLavender,
    backgroundBottom: BinaaColors.surfaceWarm,
    ink: BinaaColors.ink,
    inkMuted: BinaaColors.inkMuted,
    outline: BinaaColors.outlineSoft,
    outlineStrong: BinaaColors.outlineStrong,
    outlineWidth: 1,
    progress: BinaaColors.progress,
    progressTrack: BinaaColors.progressTrack,
    star: BinaaColors.star,
    success: BinaaColors.success,
    error: BinaaColors.error,
    focus: BinaaColors.focus,
    focusWidth: 3,
    placeholder: BinaaColors.placeholder,
    onPlaceholder: BinaaColors.onPlaceholder,
    cardShadow: BinaaShadows.soft,
    buttonShadow: BinaaShadows.button,
    primaryButtonGradient: BinaaGradients.primaryButton,
    wavePurple: BinaaGradients.wavePurple,
    waveOrange: BinaaGradients.waveOrange,
    waveLilac: BinaaGradients.waveLilac,
    paintedSky: BinaaGradients.paintedSky,
    decorativeWaves: true,
    idleAnimations: true,
    celebrationEffects: true,
    durationShort: BinaaMotion.short,
    durationMedium: BinaaMotion.medium,
  );

  /// Low-stimulation mode [Suggestion]: muted brand colours, one flat warm
  /// background, no shadows, gradients, waves, idle animations or
  /// celebration effects. Text contrast stays at least AA.
  static const BinaaTokens lowStimulation = BinaaTokens(
    mode: BinaaThemeMode.lowStimulation,
    primary: Color(0xFF6D3A7E),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF57305F),
    primaryLight: Color(0xFF85559A),
    secondary: Color(0xFFB8689A),
    secondaryDeep: Color(0xFFA04A7C),
    tertiary: Color(0xFFD9A35B),
    tertiaryLight: Color(0xFFEBCFA4),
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
    cardShadow: BinaaShadows.none,
    buttonShadow: BinaaShadows.none,
    primaryButtonGradient: null,
    wavePurple: _flatWarm,
    waveOrange: _flatWarm,
    waveLilac: _flatWarm,
    paintedSky: _flatWhite,
    decorativeWaves: false,
    idleAnimations: false,
    celebrationEffects: false,
    durationShort: BinaaMotion.fade,
    durationMedium: BinaaMotion.fade,
  );

  /// High-contrast mode [Suggestion]: black text on white, dark brand
  /// fills with white text, 2 dp black outlines, no gradients or waves.
  /// Text targets WCAG AAA (7:1).
  static const BinaaTokens highContrast = BinaaTokens(
    mode: BinaaThemeMode.highContrast,
    primary: Color(0xFF4A0060),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF2E003C),
    primaryLight: Color(0xFF6A0088),
    secondary: Color(0xFF8A0052),
    secondaryDeep: Color(0xFF8A0052),
    tertiary: Color(0xFF7A3E00),
    tertiaryLight: Color(0xFF7A3E00),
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
    cardShadow: BinaaShadows.none,
    buttonShadow: BinaaShadows.none,
    primaryButtonGradient: null,
    wavePurple: _flatWhite,
    waveOrange: _flatWhite,
    waveLilac: _flatWhite,
    paintedSky: _flatWhite,
    decorativeWaves: false,
    idleAnimations: true,
    celebrationEffects: true,
    durationShort: BinaaMotion.short,
    durationMedium: BinaaMotion.medium,
  );

  /// The flat "gradients" of the two calm modes: one colour, the same as
  /// what is behind them (waves: the background, sky: the card), so a wave
  /// or sky painted in these modes adds nothing to the picture.
  static const LinearGradient _flatWarm = LinearGradient(
    colors: [Color(0xFFF8F5F3), Color(0xFFF8F5F3)],
  );
  static const LinearGradient _flatWhite = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );

  /// Token set of one [mode].
  static BinaaTokens forMode(BinaaThemeMode mode) => switch (mode) {
    BinaaThemeMode.standard => standard,
    BinaaThemeMode.lowStimulation => lowStimulation,
    BinaaThemeMode.highContrast => highContrast,
  };

  /// Combines the two comfort settings (they are independent toggles):
  /// high contrast decides the colours and outlines, low stimulation
  /// decides decoration and motion.
  static BinaaTokens resolve({
    required bool lowStimulation,
    required bool highContrast,
  }) {
    if (highContrast && lowStimulation) {
      return BinaaTokens.highContrast.copyWith(
        idleAnimations: false,
        celebrationEffects: false,
        durationShort: BinaaMotion.fade,
        durationMedium: BinaaMotion.fade,
      );
    }
    if (highContrast) return BinaaTokens.highContrast;
    if (lowStimulation) return BinaaTokens.lowStimulation;
    return BinaaTokens.standard;
  }

  /// Tokens of the nearest theme; standard tokens when the theme has none.
  static BinaaTokens of(BuildContext context) =>
      Theme.of(context).extension<BinaaTokens>() ?? standard;

  final BinaaThemeMode mode;

  /// Main brand fill (buttons, selected rail item).
  final Color primary;

  /// Text and icons on [primary], [secondaryDeep] and gradients.
  final Color onPrimary;

  /// Headlines and pressed states.
  final Color primaryDark;

  /// Bright purple highlight (decoration, gradients).
  final Color primaryLight;

  /// Magenta for decoration and large shapes.
  final Color secondary;

  /// Magenta fill that carries [onPrimary] text or icons.
  final Color secondaryDeep;

  /// Orange accent (icons, decoration).
  final Color tertiary;

  /// Light orange highlight (decorative waves).
  final Color tertiaryLight;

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

  /// Decorative waves: main purple, orange, and the faint lilac wash behind
  /// content. Painted only when [decorativeWaves] is on; in the other modes
  /// they are flat in the background colour.
  final LinearGradient wavePurple;
  final LinearGradient waveOrange;
  final LinearGradient waveLilac;

  /// Painted sky behind a card picture; flat in the card colour in
  /// low-stimulation and high-contrast mode.
  final LinearGradient paintedSky;

  /// Whether the decorative waves are painted (`BinaaWaveBackground`).
  final bool decorativeWaves;

  /// Whether looping idle animations (breathing mascot, floating icons)
  /// may run.
  final bool idleAnimations;

  /// Calm mode (low stimulation, with or without high contrast): a plain
  /// background without waves and a small picture instead of a painted
  /// scene, on every screen (U06).
  bool get calm => !decorativeWaves && !idleAnimations;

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
  BoxDecoration cardDecoration({double radius = BinaaRadius.lg}) =>
      BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: Border.all(color: outline, width: outlineWidth),
        boxShadow: cardShadow,
      );

  /// Decoration of the primary (gradient) button in this mode.
  BoxDecoration primaryButtonDecoration({double radius = BinaaRadius.xl}) =>
      BoxDecoration(
        color: primaryButtonGradient == null ? primary : null,
        gradient: primaryButtonGradient,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: mode == BinaaThemeMode.highContrast
            ? Border.all(color: ink, width: outlineWidth)
            : null,
        boxShadow: buttonShadow,
      );

  @override
  BinaaTokens copyWith({
    BinaaThemeMode? mode,
    Color? primary,
    Color? onPrimary,
    Color? primaryDark,
    Color? primaryLight,
    Color? secondary,
    Color? secondaryDeep,
    Color? tertiary,
    Color? tertiaryLight,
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
    LinearGradient? wavePurple,
    LinearGradient? waveOrange,
    LinearGradient? waveLilac,
    LinearGradient? paintedSky,
    bool? decorativeWaves,
    bool? idleAnimations,
    bool? celebrationEffects,
    Duration? durationShort,
    Duration? durationMedium,
  }) {
    return BinaaTokens(
      mode: mode ?? this.mode,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      secondary: secondary ?? this.secondary,
      secondaryDeep: secondaryDeep ?? this.secondaryDeep,
      tertiary: tertiary ?? this.tertiary,
      tertiaryLight: tertiaryLight ?? this.tertiaryLight,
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
      wavePurple: wavePurple ?? this.wavePurple,
      waveOrange: waveOrange ?? this.waveOrange,
      waveLilac: waveLilac ?? this.waveLilac,
      paintedSky: paintedSky ?? this.paintedSky,
      decorativeWaves: decorativeWaves ?? this.decorativeWaves,
      idleAnimations: idleAnimations ?? this.idleAnimations,
      celebrationEffects: celebrationEffects ?? this.celebrationEffects,
      durationShort: durationShort ?? this.durationShort,
      durationMedium: durationMedium ?? this.durationMedium,
    );
  }

  @override
  BinaaTokens lerp(BinaaTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final step = t < 0.5 ? this : other;
    return BinaaTokens(
      mode: step.mode,
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      primaryDark: c(primaryDark, other.primaryDark),
      primaryLight: c(primaryLight, other.primaryLight),
      secondary: c(secondary, other.secondary),
      secondaryDeep: c(secondaryDeep, other.secondaryDeep),
      tertiary: c(tertiary, other.tertiary),
      tertiaryLight: c(tertiaryLight, other.tertiaryLight),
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
      wavePurple: step.wavePurple,
      waveOrange: step.waveOrange,
      waveLilac: step.waveLilac,
      paintedSky: step.paintedSky,
      decorativeWaves: step.decorativeWaves,
      idleAnimations: step.idleAnimations,
      celebrationEffects: step.celebrationEffects,
      durationShort: step.durationShort,
      durationMedium: step.durationMedium,
    );
  }
}
