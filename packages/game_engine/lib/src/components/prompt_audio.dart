import 'package:flutter/foundation.dart';

/// A feedback sound the host maps to an asset (BK-054).
///
/// There is no "wrong" or buzzer cue: a wrong answer gets the neutral
/// [tryAgain] cue (FR-CM-08, NFR-SAFE-02).
enum FeedbackCue {
  /// Short, warm reinforcement after a correct answer.
  positive,

  /// Neutral, soft "let's try again" sound; never a buzzer.
  tryAgain,
}

/// Plays prompt audio and feedback cues (docs/04 5.2 "Prompt player").
///
/// The engine package has no audio plugin: the app implements this
/// interface (e.g. with an audio package once it is allowed, see
/// `tool/checks/allowed_dependencies.txt`) and tests use
/// `FakePromptAudio` from `testing.dart`. Implementations must not throw
/// for a missing file; the child never sees an audio error (FR-CM-18).
abstract interface class PromptAudio {
  /// Plays the instruction or item sound at [assetPath] (content path from
  /// the activity, per locale), stopping any prompt that is still playing.
  Future<void> playPrompt(String assetPath, {required double volume});

  /// Plays a feedback [cue]. [soft] asks for the softer variant
  /// (low-stimulation mode, NFR-A11Y-06).
  Future<void> playCue(FeedbackCue cue, {required double volume, bool soft});

  /// Stops whatever is playing (pause, exit, next trial).
  Future<void> stop();
}

/// [PromptAudio] that plays nothing (previews, hosts without audio).
class SilentPromptAudio implements PromptAudio {
  /// Creates the silent player.
  const SilentPromptAudio();

  @override
  Future<void> playPrompt(String assetPath, {required double volume}) async {}

  @override
  Future<void> playCue(
    FeedbackCue cue, {
    required double volume,
    bool soft = false,
  }) async {}

  @override
  Future<void> stop() async {}
}

/// Global sound settings of the child profile (NFR-A11Y-07).
///
/// [Assumption – BK-054] Speech (instructions, item sounds) and effects
/// (feedback cues) are separate switches, so a child who is sensitive to
/// effect sounds still hears the instructions (NFR-A11Y-08).
@immutable
class PlaySoundSettings {
  /// Creates settings; everything on at full volume by default.
  const PlaySoundSettings({
    this.speech = true,
    this.effects = true,
    this.volume = 1,
  }) : assert(volume >= 0 && volume <= 1, 'volume must be 0-1');

  /// Instructions and item sounds play.
  final bool speech;

  /// Feedback cues play.
  final bool effects;

  /// Volume 0–1 for every sound.
  final double volume;

  /// All sound off.
  static const PlaySoundSettings muted = PlaySoundSettings(
    speech: false,
    effects: false,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaySoundSettings &&
      other.speech == speech &&
      other.effects == effects &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(speech, effects, volume);
}
