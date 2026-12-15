import '../components/prompt_audio.dart';

/// One call recorded by [FakePromptAudio].
sealed class AudioCall {
  const AudioCall();
}

/// `playPrompt` call.
final class PromptCall extends AudioCall {
  /// Creates the record.
  const PromptCall(this.assetPath, this.volume);

  /// Asset played.
  final String assetPath;

  /// Volume used.
  final double volume;

  @override
  bool operator ==(Object other) =>
      other is PromptCall &&
      other.assetPath == assetPath &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(assetPath, volume);

  @override
  String toString() => 'PromptCall($assetPath, $volume)';
}

/// `playCue` call.
final class CueCall extends AudioCall {
  /// Creates the record.
  const CueCall(this.cue, this.volume, {required this.soft});

  /// Cue played.
  final FeedbackCue cue;

  /// Volume used.
  final double volume;

  /// Softer variant asked for.
  final bool soft;

  @override
  bool operator ==(Object other) =>
      other is CueCall &&
      other.cue == cue &&
      other.volume == volume &&
      other.soft == soft;

  @override
  int get hashCode => Object.hash(cue, volume, soft);

  @override
  String toString() => 'CueCall(${cue.name}, $volume, soft: $soft)';
}

/// `stop` call.
final class StopCall extends AudioCall {
  /// Creates the record.
  const StopCall();

  @override
  bool operator ==(Object other) => other is StopCall;

  @override
  int get hashCode => 0;
}

/// [PromptAudio] that records every call instead of playing (tests).
class FakePromptAudio implements PromptAudio {
  /// Every call, in order.
  final List<AudioCall> calls = [];

  /// Prompt assets played, in order.
  List<String> get prompts => [
    for (final c in calls)
      if (c is PromptCall) c.assetPath,
  ];

  /// Cues played, in order.
  List<CueCall> get cues => [
    for (final c in calls)
      if (c is CueCall) c,
  ];

  @override
  Future<void> playPrompt(String assetPath, {required double volume}) async =>
      calls.add(PromptCall(assetPath, volume));

  @override
  Future<void> playCue(
    FeedbackCue cue, {
    required double volume,
    bool soft = false,
  }) async => calls.add(CueCall(cue, volume, soft: soft));

  @override
  Future<void> stop() async => calls.add(const StopCall());
}
