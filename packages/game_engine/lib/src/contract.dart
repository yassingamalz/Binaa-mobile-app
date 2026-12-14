import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'activity.dart';
import 'clock.dart';
import 'direction.dart';
import 'hints.dart';
import 'lifecycle.dart';
import 'metrics.dart';

/// One code unit that implements a mechanic (F1–F7) and registers one or
/// more presets (D15; docs/12-architecture.md 8.2).
abstract interface class EngineFamily {
  /// Family code, e.g. `F1_CHOICE`.
  String get familyId;

  /// Presets of this family, one per engine ID.
  List<EnginePreset> get presets;
}

/// One engine as the catalog, content and dashboard see it: a family plus
/// default params, a layout and an engine-specific params schema
/// (docs/04-game-engine-catalog.md 5.1).
abstract interface class EnginePreset {
  /// Engine ID, e.g. `ENG.MEMORY_CARDS`.
  EngineId get engineId;

  /// Highest activity `schemaVersion` this preset can play.
  int get maxSchemaVersion;

  /// JSON Schema (as a decoded JSON object) for the activity's
  /// `engineParams` (docs/12-architecture.md 8.4).
  Map<String, Object?> get paramsSchema;

  /// Skill IDs this engine may train; the activity's primary skill must be
  /// one of them (docs/04 section 4).
  Set<SkillId> get eligibleSkills;

  /// Difficulty dimensions the specialist can set (docs/04 2.6).
  List<DifficultyDimension> get dimensions;

  /// True only for F5 Path presets (D3 option C).
  bool get usesFlame;

  /// True if the play area uses drag gestures; such presets must offer the
  /// `tapToPlace` alternative (NFR-A11Y-09).
  bool get usesDrag;

  /// Builds the play area. The engine reads [activity] and talks to the
  /// runner only through [context]: it cannot reach the network, storage or
  /// the router (docs/12-architecture.md 5.2).
  Widget build(EngineContext context, ResolvedActivity activity);
}

/// A difficulty dimension of an engine (docs/04 2.6), e.g. number of pairs.
@immutable
class DifficultyDimension {
  /// Creates a dimension. [key] is the `engineParams` key it controls.
  const DifficultyDimension(this.key, {this.min, this.max});

  /// `engineParams` key, e.g. `pairs`.
  final String key;

  /// Lowest value the engine supports (null: no engine limit).
  final num? min;

  /// Highest value the engine supports (null: no engine limit).
  final num? max;

  @override
  bool operator ==(Object other) =>
      other is DifficultyDimension &&
      other.key == key &&
      other.min == min &&
      other.max == max;

  @override
  int get hashCode => Object.hash(key, min, max);
}

/// One attempt reported by an engine in the current trial.
///
/// Engines report outcomes, never raw input (docs/11 section 15).
@immutable
class TrialAttempt {
  /// Creates an attempt report.
  const TrialAttempt({
    required this.itemId,
    required this.correct,
    this.chosenOptionId,
    this.errorType,
  });

  /// Content item of the trial.
  final String itemId;

  /// Whether the attempt was right.
  final bool correct;

  /// Option the child chose, if the engine has options.
  final String? chosenOptionId;

  /// Engine-specific error code (docs/04 section 4); only for wrong
  /// attempts.
  final String? errorType;
}

/// Given to the engine by the runner (docs/12-architecture.md 8.2).
///
/// Everything an engine may do goes through this object; the runner turns
/// reports into lifecycle transitions and result events.
abstract interface class EngineContext {
  /// Current lifecycle phase (listen to rebuild on changes).
  ValueListenable<ActivityPhase> get phase;

  /// Zero-based index of the current trial.
  int get trialIndex;

  /// Number of trials of the activity (`questionCount`).
  int get trialCount;

  /// True after an incorrect attempt when the configured number of
  /// attempts is used up: the engine shows the answer and then calls
  /// [reportModelled] (docs/04 2.4).
  bool get modelPending;

  /// The hint step shown now (phase [ActivityPhase.hint]), else null.
  HintStep? get currentHint;

  /// Accessibility flags in use (low stimulation, high contrast,
  /// tap-to-place). Engines must honour them (NFR-A11Y-05/06/09).
  AccessibilitySettings get accessibility;

  /// Reading direction rules (docs/04 2.8).
  DirectionHelper get direction;

  /// Play-area fitting with minimum target sizes (NFR-A11Y-01).
  PlayAreaMetrics get metrics;

  /// Time source (fake in tests).
  EngineClock get clock;

  /// Reports one attempt of the current trial. A correct attempt closes
  /// the trial; a wrong one leads to the neutral "try again" phase.
  Future<void> reportAttempt(TrialAttempt attempt);

  /// Closes the current trial as `modelled` after the engine showed the
  /// answer.
  Future<void> reportModelled(String itemId);

  /// Closes the current trial as `timed_out` (only if a time limit is set;
  /// no failure screen follows).
  Future<void> reportTimeout(String itemId);

  /// Asks the shared hint ladder for the next step (hint button). Returns
  /// null if hints are off or the ladder is used up.
  Future<HintStep?> requestHint();

  /// Leaves the current transient phase (hint, feedback, timeout) once the
  /// engine has shown it.
  Future<void> proceed();
}
