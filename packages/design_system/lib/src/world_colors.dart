import 'package:material_ui/material_ui.dart';

/// Background and accent colour of one skill world tile.
@immutable
class BenaaWorldColor {
  const BenaaWorldColor({required this.background, required this.accent});

  /// Pastel tile background.
  final Color background;

  /// Stronger colour of the arrow button; white icons sit on it.
  final Color accent;
}

/// Pastel colours of the 9 skill worlds (references BK-032_03 and _05).
///
/// [Suggestion – pending BK-019] Picked from the references; the soft
/// complementary pastels follow `design/asset-style.md` (mint, sky blue,
/// butter yellow, lilac).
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
    accent: Color(0xFFD9900B),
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
    accent: Color(0xFFCF8A0E),
  );
  static const BenaaWorldColor independence = BenaaWorldColor(
    background: Color(0xFFFCE1E7),
    accent: Color(0xFFDB4468),
  );
}
