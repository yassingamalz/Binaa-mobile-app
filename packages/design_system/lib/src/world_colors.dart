import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Background and accent colour of one skill world tile.
@immutable
class BenaaWorldColor {
  const BenaaWorldColor({required this.background, required this.accent});

  /// Pastel tile background.
  final Color background;

  /// Stronger colour of the arrow button; white icons sit on it
  /// (at least 3:1, WCAG 1.4.11).
  final Color accent;

  /// Colours of this world in the mode of [tokens].
  ///
  /// Standard and low-stimulation keep the pastels (already calm).
  /// High contrast: white tile (the 2 dp black outline comes from the
  /// tile decoration) and the accent darkened by 40 % (white icons ≥ 7:1).
  BenaaWorldColor adaptTo(BenaaTokens tokens) {
    if (tokens.mode != BenaaThemeMode.highContrast) return this;
    return BenaaWorldColor(
      background: tokens.surfaceCard,
      accent: Color.lerp(accent, const Color(0xFF000000), 0.4)!,
    );
  }
}

/// Pastel colours of the 9 skill worlds (references BK-032_03 and _05).
///
/// [Suggestion – pending BK-019 approval] Picked from the references; the
/// soft complementary pastels follow `design/asset-style.md` (mint, sky
/// blue, butter yellow, lilac). BK-019: the accents of shapes & colours and
/// learning were darkened so white arrow icons reach 3:1.
abstract final class BenaaWorldColors {
  static const BenaaWorldColor thinking = BenaaWorldColor(
    background: Color(0xFFFBE3F1),
    accent: Color(0xFFD94C98),
  );
  static const BenaaWorldColor focus = BenaaWorldColor(
    background: Color(0xFFDDF4EA),
    accent: Color(0xFF1E9A63),
  );
  static const BenaaWorldColor shapesColours = BenaaWorldColor(
    background: Color(0xFFFFF2CC),
    accent: Color(0xFFB87700),
  );
  static const BenaaWorldColor sounds = BenaaWorldColor(
    background: Color(0xFFDDEBFB),
    accent: Color(0xFF2C72D2),
  );
  static const BenaaWorldColor speech = BenaaWorldColor(
    background: Color(0xFFFDE4DC),
    accent: Color(0xFFE0583A),
  );
  static const BenaaWorldColor movement = BenaaWorldColor(
    background: Color(0xFFECE2FA),
    accent: Color(0xFF8048CF),
  );
  static const BenaaWorldColor feelings = BenaaWorldColor(
    background: Color(0xFFD9F3EE),
    accent: Color(0xFF16998B),
  );
  static const BenaaWorldColor learning = BenaaWorldColor(
    background: Color(0xFFFFF0CF),
    accent: Color(0xFFB07400),
  );
  static const BenaaWorldColor independence = BenaaWorldColor(
    background: Color(0xFFFCE1E7),
    accent: Color(0xFFDB4468),
  );

  /// The 9 worlds in the order of the references.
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
