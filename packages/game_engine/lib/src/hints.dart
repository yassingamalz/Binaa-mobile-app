import 'package:flutter/foundation.dart';

/// What started a hint (docs/04 2.5 `hint_shown`).
enum HintTrigger {
  /// The child (or adult) tapped the hint button.
  button('button'),

  /// Shown automatically after a number of wrong attempts.
  autoAfterErrors('auto_after_errors'),

  /// Shown automatically after idle time (the host or engine measures it).
  autoAfterIdle('auto_after_idle');

  const HintTrigger(this.wire);

  /// Wire value in event payloads.
  final String wire;
}

/// Hint ladder levels of docs/04 2.7. Which levels an activity uses is set
/// by the specialist (NFR-CONT-06); none are built in.
abstract final class HintLevel {
  /// Replay the audio instruction or item sound.
  static const int replay = 1;

  /// Highlight the area or pulse the correct option gently.
  static const int focus = 2;

  /// Remove some distractors.
  static const int reduce = 3;

  /// Show the answer, then let the child do it.
  static const int model = 4;
}

/// Hint configuration of one activity (docs/04 2.2 `hints`).
@immutable
class HintConfig {
  /// Creates a configuration. Empty [levels] means hints are off.
  const HintConfig({this.levels = const [], this.autoAfterWrongAttempts});

  /// Ordered ladder, e.g. `[1, 2, 4]`; each value 1–4.
  final List<int> levels;

  /// Show the next hint automatically after this many wrong attempts in a
  /// trial; null: only on request.
  final int? autoAfterWrongAttempts;

  /// True if at least one level is configured.
  bool get enabled => levels.isNotEmpty;

  /// Throws [ArgumentError] for levels outside 1–4 or a non-positive
  /// automatic trigger.
  void validate() {
    for (final level in levels) {
      if (level < HintLevel.replay || level > HintLevel.model) {
        throw ArgumentError.value(level, 'levels', 'each level must be 1-4');
      }
    }
    final auto = autoAfterWrongAttempts;
    if (auto != null && auto < 1) {
      throw ArgumentError.value(auto, 'autoAfterWrongAttempts', '>= 1');
    }
  }
}

/// One step of the hint ladder.
@immutable
class HintStep {
  /// Creates a step.
  const HintStep({required this.level, required this.trigger});

  /// Ladder level (1–4).
  final int level;

  /// What started it.
  final HintTrigger trigger;

  @override
  bool operator ==(Object other) =>
      other is HintStep && other.level == level && other.trigger == trigger;

  @override
  int get hashCode => Object.hash(level, trigger);

  @override
  String toString() => 'HintStep($level, ${trigger.wire})';
}

/// Shared hint ladder of one trial (docs/04 2.7). Reset for every trial.
class HintLadder {
  /// Creates a ladder for [config].
  HintLadder(this.config) {
    config.validate();
  }

  /// Configuration.
  final HintConfig config;

  int _next = 0;

  /// Number of hints shown in this trial.
  int get used => _next;

  /// Highest level reached in this trial (0 if none).
  int get highestLevel => _next == 0 ? 0 : config.levels[_next - 1];

  /// True if another step is available.
  bool get hasNext => _next < config.levels.length;

  /// Returns the next step, or null when hints are off or used up.
  HintStep? next(HintTrigger trigger) {
    if (!hasNext) return null;
    return HintStep(level: config.levels[_next++], trigger: trigger);
  }

  /// True if an automatic hint is due after [wrongAttempts] wrong attempts.
  bool autoDueAfter(int wrongAttempts) {
    final n = config.autoAfterWrongAttempts;
    return n != null && wrongAttempts > 0 && wrongAttempts % n == 0 && hasNext;
  }

  /// Starts a new trial.
  void reset() => _next = 0;
}
