import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Background and accent colour of one skill world tile (world-tile
/// tokens, BK-034).
///
/// Each world has its own pastel ([background]) and a stronger [accent]
/// (arrow button, rays around the world icon). Low-stimulation mode uses
/// the desaturated pair ([calmBackground], [calmAccent]); high contrast
/// uses a white tile (see [adaptTo]).
@immutable
class BenaaWorldColor {
  const BenaaWorldColor({
    required this.background,
    required this.accent,
    Color? calmBackground,
    Color? calmAccent,
  }) : calmBackground = calmBackground ?? background,
       calmAccent = calmAccent ?? accent;

  /// Pastel tile background (standard mode). Ink text ≥ 7:1.
  final Color background;

  /// Stronger colour of the arrow button; white icons sit on it
  /// (at least 3:1, WCAG 1.4.11; at least 3:1 against [background]).
  final Color accent;

  /// Low-stimulation tile background: [background] with about half the
  /// saturation, mixed with the calm surface. Ink text ≥ 7:1.
  final Color calmBackground;

  /// Low-stimulation accent: white icons ≥ 4.5:1.
  final Color calmAccent;

  /// Colours of this world in the mode of [tokens].
  ///
  /// Standard: the pastels. Low stimulation: the desaturated pair.
  /// High contrast: white tile (the 2 dp black outline comes from the
  /// tile decoration) and the accent darkened by 40 % (white icons ≥ 7:1).
  BenaaWorldColor adaptTo(BenaaTokens tokens) => switch (tokens.mode) {
    BenaaThemeMode.standard => this,
    BenaaThemeMode.lowStimulation => BenaaWorldColor(
      background: calmBackground,
      accent: calmAccent,
    ),
    BenaaThemeMode.highContrast => BenaaWorldColor(
      background: tokens.surfaceCard,
      accent: Color.lerp(accent, const Color(0xFF000000), 0.4)!,
    ),
  };
}

/// World-tile tokens: one pastel per skill world (references BK-032_03 and
/// _05; BK-034).
///
/// [Suggestion – pending visual approval of BK-034] Nine distinct pastels
/// sampled from the references and evened out: pink, blue, yellow, mint,
/// peach, lilac, teal, sand, rose (in [all] order). Contrast (WCAG):
/// ink on background ≥ 10:1 in standard and low-stimulation mode, white
/// icons on accent ≥ 4.2:1 (standard) and ≥ 4.4:1 (low stimulation),
/// accent against background ≥ 3.3:1.
abstract final class BenaaWorldColors {
  /// Pink.
  static const BenaaWorldColor thinking = BenaaWorldColor(
    background: Color(0xFFFBD5EE),
    accent: Color(0xFFC93A8C),
    calmBackground: Color(0xFFF2E5ED),
    calmAccent: Color(0xFFA95A87),
  );

  /// Sky blue.
  static const BenaaWorldColor focus = BenaaWorldColor(
    background: Color(0xFFCDE5FD),
    accent: Color(0xFF2C6FCC),
    calmBackground: Color(0xFFE2E9F1),
    calmAccent: Color(0xFF5075A8),
  );

  /// Butter yellow.
  static const BenaaWorldColor shapesColours = BenaaWorldColor(
    background: Color(0xFFFEEDB8),
    accent: Color(0xFFA86B00),
    calmBackground: Color(0xFFEEE8D5),
    calmAccent: Color(0xFF826126),
  );

  /// Mint.
  static const BenaaWorldColor sounds = BenaaWorldColor(
    background: Color(0xFFC8F1E4),
    accent: Color(0xFF1A8A62),
    calmBackground: Color(0xFFDCEAE5),
    calmAccent: Color(0xFF33715B),
  );

  /// Peach.
  static const BenaaWorldColor speech = BenaaWorldColor(
    background: Color(0xFFFEDCCB),
    accent: Color(0xFFD0502F),
    calmBackground: Color(0xFFF2E6E0),
    calmAccent: Color(0xFFAC6553),
  );

  /// Lilac.
  static const BenaaWorldColor movement = BenaaWorldColor(
    background: Color(0xFFE9D5FB),
    accent: Color(0xFF7E46CC),
    calmBackground: Color(0xFFECE5F1),
    calmAccent: Color(0xFF8364AE),
  );

  /// Teal.
  static const BenaaWorldColor feelings = BenaaWorldColor(
    background: Color(0xFFBFEDEA),
    accent: Color(0xFF138A80),
    calmBackground: Color(0xFFD7E6E4),
    calmAccent: Color(0xFF2E6F6A),
  );

  /// Sand.
  static const BenaaWorldColor learning = BenaaWorldColor(
    background: Color(0xFFF6E6C6),
    accent: Color(0xFF9A6A1C),
    calmBackground: Color(0xFFEDE6DB),
    calmAccent: Color(0xFF7E6338),
  );

  /// Rose.
  static const BenaaWorldColor independence = BenaaWorldColor(
    background: Color(0xFFFCD0DC),
    accent: Color(0xFFCC3A62),
    calmBackground: Color(0xFFF2E2E6),
    calmAccent: Color(0xFFAB5B71),
  );

  /// The 9 worlds in reading order (start to end, top to bottom).
  static const List<BenaaWorldColor> all = [
    thinking,
    focus,
    shapesColours,
    sounds,
    speech,
    movement,
    feelings,
    learning,
    independence,
  ];
}
