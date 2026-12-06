import 'package:material_ui/material_ui.dart';

/// Motion tokens. [Suggestion – pending BK-019 approval]
///
/// Animations are short, calm and optional (brief section 12). Every
/// animation also honours `MediaQuery.disableAnimationsOf(context)` (the OS
/// reduced-motion setting, NFR-A11Y-07) and the mode flags in
/// `BenaaTokens` (low-stimulation mode turns off idle animations and
/// celebration effects, NFR-A11Y-06).
abstract final class BenaaMotion {
  /// Small state changes: pressed, selected, toggles.
  static const Duration short = Duration(milliseconds: 150);

  /// Element enter / exit, page transitions, feedback.
  static const Duration medium = Duration(milliseconds: 300);

  /// Reward / celebration sequences (standard mode only).
  static const Duration long = Duration(milliseconds: 500);

  /// Cross-fades in low-stimulation mode (no movement, no scaling).
  static const Duration fade = Duration(milliseconds: 200);

  /// Default easing for enter and state changes.
  static const Curve standard = Curves.easeOutCubic;

  /// Easing for elements leaving the screen.
  static const Curve exit = Curves.easeInCubic;

  /// Upper bound of any repeated (idle) animation loop per second.
  /// Far below the 3 flashes per second of WCAG 2.3.1.
  static const double maxLoopsPerSecond = 0.5;
}
