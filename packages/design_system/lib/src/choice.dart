import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Colours of the boy / girl choice screen A-GENDER (BK-110, D70) that the
/// picker palette does not have: the outdoor scene painted inside the two
/// cards (sky, cloud, hills, leaves), the white label pill and the mark of
/// the card chosen last time. Values sampled from the reference
/// `design/references/BK-110/BK-110_01b_gender_choice_no_text.png`; both
/// cards use the same colours (no blue for boys / pink for girls).
/// [Suggestion – pending BK-110 approval]
@immutable
class BenaaChoicePalette {
  const BenaaChoicePalette({
    required this.skyTop,
    required this.skyMiddle,
    required this.skyLow,
    required this.cloud,
    required this.hillFar,
    required this.hill,
    required this.hillNear,
    required this.leaf,
    required this.leafDark,
    required this.labelFill,
    required this.labelText,
    required this.labelShadow,
    required this.lastMark,
    required this.lastMarkIcon,
    required this.outline,
  });

  /// Standard mode: the colours of the reference.
  static const BenaaChoicePalette standard = BenaaChoicePalette(
    skyTop: Color(0xFFE2E1FC),
    skyMiddle: Color(0xFFF4E9FD),
    skyLow: Color(0xFFFEEEEE),
    cloud: Color(0xFFFBF2FD),
    hillFar: Color(0xFFE1DD5E),
    hill: Color(0xFFCFD44E),
    hillNear: Color(0xFFACD258),
    leaf: Color(0xFF91C43B),
    leafDark: Color(0xFF63AD3B),
    labelFill: Color(0xFFFAF0FC),
    labelText: Color(0xFF5C0868),
    labelShadow: Color(0x33A040C0),
    lastMark: Color(0xFF7B0192),
    lastMarkIcon: Color(0xFFFFFFFF),
    outline: null,
  );

  /// Low-stimulation mode: muted tints of the same scene.
  static const BenaaChoicePalette lowStimulation = BenaaChoicePalette(
    skyTop: Color(0xFFEEECF3),
    skyMiddle: Color(0xFFF5F1F6),
    skyLow: Color(0xFFF7F3F2),
    cloud: Color(0xFFFAF8FA),
    hillFar: Color(0xFFE6E4CB),
    hill: Color(0xFFDCDDBF),
    hillNear: Color(0xFFCAD4B4),
    leaf: Color(0xFFB9C8A2),
    leafDark: Color(0xFFA2B88E),
    labelFill: Color(0xFFFFFFFF),
    labelText: Color(0xFF57305F),
    labelShadow: Color(0x1F6D3A7E),
    lastMark: Color(0xFF6D3A7E),
    lastMarkIcon: Color(0xFFFFFFFF),
    outline: null,
  );

  /// High-contrast mode: a white scene with black outlines.
  static const BenaaChoicePalette highContrast = BenaaChoicePalette(
    skyTop: Color(0xFFFFFFFF),
    skyMiddle: Color(0xFFFFFFFF),
    skyLow: Color(0xFFFFFFFF),
    cloud: Color(0xFFFFFFFF),
    hillFar: Color(0xFFFFFFFF),
    hill: Color(0xFFFFFFFF),
    hillNear: Color(0xFFFFFFFF),
    leaf: Color(0xFFFFFFFF),
    leafDark: Color(0xFFFFFFFF),
    labelFill: Color(0xFFFFFFFF),
    labelText: Color(0xFF000000),
    labelShadow: Color(0x00000000),
    lastMark: Color(0xFF000000),
    lastMarkIcon: Color(0xFFFFFFFF),
    outline: Color(0xFF000000),
  );

  /// Palette of one [mode].
  static BenaaChoicePalette forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  /// Palette that matches the mode of [tokens].
  static BenaaChoicePalette of(BenaaTokens tokens) => forMode(tokens.mode);

  /// Sky of the card scene, top to bottom.
  final Color skyTop;
  final Color skyMiddle;
  final Color skyLow;

  /// The small cloud in the sky.
  final Color cloud;

  /// The hills, from the far one to the near one.
  final Color hillFar;
  final Color hill;
  final Color hillNear;

  /// Leaves in the bottom corner and the bush on the hill.
  final Color leaf;
  final Color leafDark;

  /// The white pill with the word «ولد» / «بنت».
  final Color labelFill;
  final Color labelText;
  final Color labelShadow;

  /// Ring and badge of the card chosen last time (D70).
  final Color lastMark;
  final Color lastMarkIcon;

  /// Outline of the scene shapes and the pill (high contrast); null = none.
  final Color? outline;
}
