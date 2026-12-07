import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Colours of the splash screen A01 (BK-102, reference
/// `design/references/BK-102/BK-102_01_splash_reference.png`).
///
/// The splash shows the painted scene (logo, boy, clouds, hills) and paints
/// in code the soft wave bands at the bottom (cream, light yellow, lilac,
/// purple), the loading bar on the cream band and, on screens wider than
/// the scene, the sky and hills on its sides. The values were sampled from
/// the reference. [Suggestion – pending BK-102 approval]
///
/// One palette per [BenaaThemeMode]: low stimulation mutes every tint and
/// drops the shadow, high contrast uses dark solid fills, a white track and
/// a black outline around the bar. Read it with [BenaaSplashPalette.of].
@immutable
class BenaaSplashPalette {
  const BenaaSplashPalette({
    required this.skyTop,
    required this.skyMiddle,
    required this.skyLow,
    required this.hillLight,
    required this.hill,
    required this.cream,
    required this.creamLight,
    required this.yellow,
    required this.yellowLight,
    required this.lilac,
    required this.magentaLight,
    required this.purple,
    required this.purpleDeep,
    required this.barFrame,
    required this.barTrack,
    required this.barFillHighlight,
    required this.barFill,
    required this.barFillShade,
    required this.barShadow,
    required this.barOutline,
  });

  /// Standard mode: the colours of the reference.
  static const BenaaSplashPalette standard = BenaaSplashPalette(
    skyTop: Color(0xFFDDAAFB),
    skyMiddle: Color(0xFFF3E3FC),
    skyLow: Color(0xFFF1E4FC),
    hillLight: Color(0xFFD5EBA6),
    hill: Color(0xFF8EC44C),
    cream: Color(0xFFFEF2DC),
    creamLight: Color(0xFFFEF9EE),
    yellow: Color(0xFFFFDC86),
    yellowLight: Color(0xFFFEE9B4),
    lilac: Color(0xFFE2B6F6),
    magentaLight: Color(0xFFD860E2),
    purple: Color(0xFFA63ADF),
    purpleDeep: Color(0xFF9230D8),
    barFrame: Color(0xFFFFFFFF),
    barTrack: Color(0xFFECD7F8),
    barFillHighlight: Color(0xFFD94CE5),
    barFill: Color(0xFFA02AC7),
    barFillShade: Color(0xFF831AB5),
    barShadow: Color(0x3D7B0192),
    barOutline: null,
  );

  /// Low-stimulation mode: muted tints, flat bar, no shadow.
  static const BenaaSplashPalette lowStimulation = BenaaSplashPalette(
    skyTop: Color(0xFFEDE4F1),
    skyMiddle: Color(0xFFF5F0F6),
    skyLow: Color(0xFFF5F1F5),
    hillLight: Color(0xFFE3EAD6),
    hill: Color(0xFFB4C59E),
    cream: Color(0xFFF9F3EA),
    creamLight: Color(0xFFFBF8F2),
    yellow: Color(0xFFEDE0C0),
    yellowLight: Color(0xFFF3EBD6),
    lilac: Color(0xFFE2D5E8),
    magentaLight: Color(0xFFC3A6CC),
    purple: Color(0xFF9A7CA8),
    purpleDeep: Color(0xFF8A6C98),
    barFrame: Color(0xFFFFFFFF),
    barTrack: Color(0xFFE4E0E6),
    barFillHighlight: Color(0xFF6D3A7E),
    barFill: Color(0xFF6D3A7E),
    barFillShade: Color(0xFF6D3A7E),
    barShadow: Color(0x00000000),
    barOutline: null,
  );

  /// High-contrast mode: dark solid fills, white track, black outline.
  static const BenaaSplashPalette highContrast = BenaaSplashPalette(
    skyTop: Color(0xFFFFFFFF),
    skyMiddle: Color(0xFFFFFFFF),
    skyLow: Color(0xFFFFFFFF),
    hillLight: Color(0xFFFFFFFF),
    hill: Color(0xFFFFFFFF),
    cream: Color(0xFFFFFFFF),
    creamLight: Color(0xFFFFFFFF),
    yellow: Color(0xFFFFD45C),
    yellowLight: Color(0xFFFFD45C),
    lilac: Color(0xFF7A2E99),
    magentaLight: Color(0xFF6A1F8A),
    purple: Color(0xFF4A0060),
    purpleDeep: Color(0xFF2E003C),
    barFrame: Color(0xFFFFFFFF),
    barTrack: Color(0xFFFFFFFF),
    barFillHighlight: Color(0xFF4A0060),
    barFill: Color(0xFF4A0060),
    barFillShade: Color(0xFF4A0060),
    barShadow: Color(0x00000000),
    barOutline: Color(0xFF000000),
  );

  /// Palette of one [mode].
  static BenaaSplashPalette forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  /// Palette that matches the mode of [tokens].
  static BenaaSplashPalette of(BenaaTokens tokens) => forMode(tokens.mode);

  /// Sky beside the scene on wide screens: top (purple-lilac corner), the
  /// light middle and the low sky just above the hills.
  final Color skyTop;
  final Color skyMiddle;
  final Color skyLow;

  /// Hills beside the scene on wide screens (light top, green below).
  final Color hillLight;
  final Color hill;

  /// Cream / ivory band under the boy (the loading bar sits on it): edges
  /// and lighter centre.
  final Color cream;
  final Color creamLight;

  /// Light yellow band (bottom end corner of the reference).
  final Color yellow;
  final Color yellowLight;

  /// Light lilac top of the start-side band.
  final Color lilac;

  /// Light magenta-purple band above the deep purple wave.
  final Color magentaLight;

  /// Deep purple wave at the very bottom.
  final Color purple;
  final Color purpleDeep;

  /// White rounded frame of the loading bar.
  final Color barFrame;

  /// Light lilac track inside the frame.
  final Color barTrack;

  /// Vertical gradient of the bar fill: light top edge, body, dark bottom.
  final Color barFillHighlight;
  final Color barFill;
  final Color barFillShade;

  /// Soft shadow under the bar (transparent = no shadow).
  final Color barShadow;

  /// Clear outline around the bar frame and the fill (high contrast);
  /// null = none.
  final Color? barOutline;

  /// Whether the bar casts a shadow.
  bool get hasBarShadow => barShadow.a > 0;
}
