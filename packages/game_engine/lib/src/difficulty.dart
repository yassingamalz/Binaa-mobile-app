import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// Difficulty of one assignment (FR-AS-05; docs/04 2.6).
///
/// MVP: mode `fixed` with an optional lock. `recommend` and
/// `auto_within_bounds` are Later; the hook below already logs
/// recommendations so the event stream does not change when they arrive.
@immutable
class DifficultySettings {
  /// Creates settings; default: `fixed`, unlocked, no values.
  const DifficultySettings({
    this.mode = DifficultyMode.fixed,
    this.label,
    this.values = const {},
    this.bounds = const {},
    this.locked = false,
  });

  /// `fixed` (MVP default), `recommend` or `auto_within_bounds`.
  final DifficultyMode mode;

  /// Ordinal label, e.g. `D2`.
  final String? label;

  /// Concrete engine values per dimension key, e.g. `{pairs: 4}`.
  final Map<String, num> values;

  /// Specialist bounds per dimension key.
  final Map<String, DifficultyBounds> bounds;

  /// True when the specialist locked the value: no recommendation changes
  /// it (FR-AS-05).
  final bool locked;

  /// Whether [recommendation] may be applied (between activities, never
  /// during one). A specialist lock always wins; `fixed` and `recommend`
  /// never apply; `auto_within_bounds` applies only inside the bounds.
  bool canApply(DifficultyRecommendation recommendation) {
    if (locked || mode != DifficultyMode.autoWithinBounds) return false;
    for (final entry in recommendation.recommended.entries) {
      final b = bounds[entry.key];
      if (b == null || !b.contains(entry.value)) return false;
    }
    return true;
  }

  /// Payload form for `activity_started`.
  Map<String, Object?> toJson() => {
    'mode': mode.wire,
    'label': label,
    'values': values,
    'locked': locked,
  };
}

/// Min/max of one difficulty dimension, set by the specialist.
@immutable
class DifficultyBounds {
  /// Creates bounds.
  const DifficultyBounds({required this.min, required this.max});

  /// Lowest allowed value.
  final num min;

  /// Highest allowed value.
  final num max;

  /// True if [value] is inside the bounds.
  bool contains(num value) => value >= min && value <= max;
}

/// A recommendation from a [DifficultyPolicy].
@immutable
class DifficultyRecommendation {
  /// Creates a recommendation.
  const DifficultyRecommendation({
    required this.recommended,
    required this.reasonCode,
  });

  /// Recommended values per dimension key.
  final Map<String, num> recommended;

  /// Reason code (rules come from the specialist, none built in).
  final String reasonCode;
}

/// Difficulty policy hook (docs/04 2.6). Lives outside the engines; reads
/// the trial results of an activity and may return a recommendation.
abstract interface class DifficultyPolicy {
  /// Returns a recommendation, or null for no change.
  DifficultyRecommendation? recommend(
    DifficultySettings current,
    List<TrialResultPayload> trials,
  );
}

/// MVP policy: never recommends anything.
class FixedDifficultyPolicy implements DifficultyPolicy {
  /// Creates the policy.
  const FixedDifficultyPolicy();

  @override
  DifficultyRecommendation? recommend(
    DifficultySettings current,
    List<TrialResultPayload> trials,
  ) => null;
}
