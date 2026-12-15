import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import 'prompt_audio.dart';

/// Gives the shared play components their audio player and the child's
/// sound settings (BK-054). Put it above the play area, e.g. in the
/// activity chrome. Without a scope, components are silent.
class PlayScope extends InheritedWidget {
  /// Creates the scope.
  const PlayScope({
    super.key,
    required this.audio,
    this.sound = const PlaySoundSettings(),
    required super.child,
  });

  /// Audio player of the host.
  final PromptAudio audio;

  /// Global sound settings (NFR-A11Y-07).
  final PlaySoundSettings sound;

  /// Nearest scope, or null.
  static PlayScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayScope>();

  /// Audio player in scope ([SilentPromptAudio] without a scope).
  static PromptAudio audioOf(BuildContext context) =>
      maybeOf(context)?.audio ?? const SilentPromptAudio();

  /// Sound settings in scope (all on without a scope).
  static PlaySoundSettings soundOf(BuildContext context) =>
      maybeOf(context)?.sound ?? const PlaySoundSettings();

  @override
  bool updateShouldNotify(PlayScope oldWidget) =>
      audio != oldWidget.audio || sound != oldWidget.sound;
}

/// Motion rules for the play components (docs/10 section 8): the mode
/// tokens decide, and the OS reduced-motion setting always wins
/// (NFR-A11Y-06, -07).
abstract final class PlayMotion {
  /// Movement (scale, bounce) is allowed: not low-stimulation and not
  /// reduced motion.
  static bool movement(BuildContext context) =>
      BenaaTokens.of(context).idleAnimations &&
      !MediaQuery.disableAnimationsOf(context);

  /// Celebration effects (star pop) are allowed.
  static bool celebration(BuildContext context) =>
      BenaaTokens.of(context).celebrationEffects &&
      !MediaQuery.disableAnimationsOf(context);

  /// Duration of a state change (cross-fade in low stimulation, zero with
  /// reduced motion).
  static Duration change(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : BenaaTokens.of(context).durationMedium;

  /// True in low-stimulation mode (softer feedback sound, NFR-A11Y-06).
  static bool soft(BuildContext context) =>
      BenaaTokens.of(context).mode == BenaaThemeMode.lowStimulation ||
      !BenaaTokens.of(context).celebrationEffects;
}
