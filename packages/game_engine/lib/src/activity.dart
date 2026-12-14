import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

import 'difficulty.dart';
import 'hints.dart';

/// Accessibility flags in use for one activity (docs/04 2.9).
@immutable
class AccessibilitySettings {
  /// Creates the flags; all off by default.
  const AccessibilitySettings({
    this.lowStimulation = false,
    this.highContrast = false,
    this.tapToPlace = false,
  });

  /// Low-stimulation mode (NFR-A11Y-06): no idle animations, softer
  /// feedback. Item count is not changed (that is difficulty).
  final bool lowStimulation;

  /// High-contrast mode (NFR-A11Y-05).
  final bool highContrast;

  /// Tap item, then tap target, instead of dragging (NFR-A11Y-09).
  final bool tapToPlace;

  /// Copy with some flags changed.
  AccessibilitySettings copyWith({
    bool? lowStimulation,
    bool? highContrast,
    bool? tapToPlace,
  }) => AccessibilitySettings(
    lowStimulation: lowStimulation ?? this.lowStimulation,
    highContrast: highContrast ?? this.highContrast,
    tapToPlace: tapToPlace ?? this.tapToPlace,
  );

  /// Payload form for `activity_started`.
  Map<String, Object?> toJson() => {
    'lowStimulation': lowStimulation,
    'highContrast': highContrast,
    'tapToPlace': tapToPlace,
  };

  @override
  bool operator ==(Object other) =>
      other is AccessibilitySettings &&
      other.lowStimulation == lowStimulation &&
      other.highContrast == highContrast &&
      other.tapToPlace == tapToPlace;

  @override
  int get hashCode => Object.hash(lowStimulation, highContrast, tapToPlace);
}

/// An activity after merging preset defaults ← activity config ←
/// assignment overrides ← child accessibility settings, validated again
/// after the merge (docs/12-architecture.md 8.1).
///
/// The loader that builds it (JSON parsing, schema validation, merge) is a
/// separate component; this class is what the runner and engines read.
@immutable
class ResolvedActivity {
  /// Creates a resolved activity. Throws [ArgumentError] for values the
  /// runner cannot play.
  ResolvedActivity({
    required this.activityId,
    required this.activityVersion,
    required this.schemaVersion,
    required this.engineId,
    required this.skills,
    required this.questionCount,
    this.developmentalLevel,
    this.difficulty = const DifficultySettings(),
    this.hints = const HintConfig(),
    this.accessibility = const AccessibilitySettings(),
    this.maxAttemptsBeforeModel,
    this.timeLimit,
    Map<String, Object?> engineParams = const {},
  }) : engineParams = Map<String, Object?>.unmodifiable(engineParams) {
    if (activityVersion < 1) {
      throw ArgumentError.value(activityVersion, 'activityVersion', '>= 1');
    }
    if (schemaVersion < 1) {
      throw ArgumentError.value(schemaVersion, 'schemaVersion', '>= 1');
    }
    if (questionCount < 1) {
      throw ArgumentError.value(questionCount, 'questionCount', '>= 1');
    }
    final maxAttempts = maxAttemptsBeforeModel;
    if (maxAttempts != null && maxAttempts < 1) {
      throw ArgumentError.value(maxAttempts, 'maxAttemptsBeforeModel', '>= 1');
    }
  }

  /// Stable activity ID.
  final ActivityId activityId;

  /// Activity version (carried by every result event).
  final int activityVersion;

  /// Version of the activity JSON schema.
  final int schemaVersion;

  /// Engine that plays the activity.
  final EngineId engineId;

  /// Primary and secondary skills.
  final TargetSkills skills;

  /// Trials per activity.
  final int questionCount;

  /// Placeholder developmental level label (`L1`…), set by the clinical
  /// owner.
  final String? developmentalLevel;

  /// Difficulty values, mode and lock (FR-AS-05).
  final DifficultySettings difficulty;

  /// Hint ladder configuration (docs/04 2.7).
  final HintConfig hints;

  /// Accessibility flags in use.
  final AccessibilitySettings accessibility;

  /// Wrong attempts after which the engine models the answer; null: never
  /// (values come from the specialist).
  final int? maxAttemptsBeforeModel;

  /// Time limit; null (default) means off (docs/04 2.2).
  final Duration? timeLimit;

  /// Engine-specific parameters (validated against the preset's
  /// `paramsSchema` by the loader).
  final Map<String, Object?> engineParams;

  /// Copy with some fields changed (used by previews and tests).
  ResolvedActivity copyWith({
    int? questionCount,
    DifficultySettings? difficulty,
    HintConfig? hints,
    AccessibilitySettings? accessibility,
    Map<String, Object?>? engineParams,
  }) => ResolvedActivity(
    activityId: activityId,
    activityVersion: activityVersion,
    schemaVersion: schemaVersion,
    engineId: engineId,
    skills: skills,
    questionCount: questionCount ?? this.questionCount,
    developmentalLevel: developmentalLevel,
    difficulty: difficulty ?? this.difficulty,
    hints: hints ?? this.hints,
    accessibility: accessibility ?? this.accessibility,
    maxAttemptsBeforeModel: maxAttemptsBeforeModel,
    timeLimit: timeLimit,
    engineParams: engineParams ?? this.engineParams,
  );
}

/// Who plays, where, and for which assignment. Pseudonymous only: no name
/// or other child personal data (CLAUDE.md section 10).
@immutable
class PlaySession {
  /// Creates the session info. [assignmentId] is required unless
  /// [isFreePractice] (FR-AS-08); the event model enforces this.
  const PlaySession({
    required this.childRef,
    required this.sessionId,
    required this.context,
    required this.appVersion,
    this.assignmentId,
    this.planVersionId,
    this.isFreePractice = false,
  });

  /// Pseudonymous child UUID.
  final String childRef;

  /// UUID of this play session.
  final String sessionId;

  /// Assignment UUID.
  final String? assignmentId;

  /// Plan version UUID.
  final String? planVersionId;

  /// `home` or `center_session`.
  final PlayContext context;

  /// Free practice (FR-AS-08).
  final bool isFreePractice;

  /// App version, semantic (`0.1.0`).
  final String appVersion;
}
