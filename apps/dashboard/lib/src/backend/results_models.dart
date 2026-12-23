/// View models of W07 – progress and results (BK-072; FR-MON-02 – FR-MON-05,
/// FR-RA-03 – FR-RA-07, FR-RA-09, FR-RP-01, FR-RP-05).
///
/// They mirror `child_skill_results`, `skill_summaries`, `goal_criteria_status`,
/// `trial_facts` and `play_sessions` (BK-071). Independent and assisted are
/// always separate values (FR-RA-05); figures of different sources are never
/// summed (FR-RA-06); there is no total across skills (FR-RA-04). These are
/// practice results, never a diagnosis (D19, NFR-SAFE-05).
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:flutter/foundation.dart';

import 'specialist_models.dart';

/// Per-skill results over the chosen period (one row of
/// `child_skill_results`).
@immutable
class SkillResultRow {
  const SkillResultRow({
    required this.skillId,
    required this.role,
    required this.context,
    required this.source,
    this.freePractice = false,
    this.daysPractised = 0,
    this.trials = 0,
    this.correctIndependent = 0,
    this.correctAssisted = 0,
    this.incorrect = 0,
    this.hints = 0,
    this.activitiesCompleted = 0,
    this.activitiesStoppedEarly = 0,
  });

  final String skillId;
  final SkillRole role;
  final PlayContext context;
  final ResultSource source;
  final bool freePractice;
  final int daysPractised;
  final int trials;
  final int correctIndependent;
  final int correctAssisted;
  final int incorrect;
  final int hints;
  final int activitiesCompleted;
  final int activitiesStoppedEarly;

  /// Share of trials answered correctly without help; null without trials.
  int? get independentPct =>
      trials == 0 ? null : (100 * correctIndependent / trials).round();

  /// Share of trials answered correctly with help; null without trials.
  int? get assistedPct =>
      trials == 0 ? null : (100 * correctAssisted / trials).round();
}

/// One week of one skill (primary role, game source, no free practice).
@immutable
class TrendPoint {
  const TrendPoint({
    required this.weekStart,
    required this.skillId,
    required this.context,
    required this.trials,
    required this.correctIndependent,
    required this.correctAssisted,
  });

  /// Monday (UTC) of the week.
  final DateTime weekStart;
  final String skillId;
  final PlayContext context;
  final int trials;
  final int correctIndependent;
  final int correctAssisted;
}

enum MarkerKind { planVersion, difficultyChange }

/// A plan version or a difficulty change on the timeline (FR-RA-07).
@immutable
class TimelineMarker {
  const TimelineMarker({
    required this.kind,
    required this.at,
    this.versionNo,
    this.activityId,
  });

  final MarkerKind kind;
  final DateTime at;
  final int? versionNo;
  final String? activityId;
}

/// Criteria status of one open goal (`goal_criteria_status`, FR-MON-03).
@immutable
class GoalProgress {
  const GoalProgress({
    required this.goal,
    required this.criteriaSet,
    this.met,
    this.trials,
    this.independentPct,
    this.assignments = const [],
  });

  final PlanGoal goal;
  final bool criteriaSet;

  /// Null when the criteria are not set.
  final bool? met;
  final int? trials;
  final int? independentPct;

  /// Assignments that feed the goal.
  final List<PlanAssignment> assignments;
}

/// One week of a home assignment: planned vs done (FR-MON-05). Game
/// sessions and parent reports are counted apart (FR-RA-06).
@immutable
class AdherenceWeek {
  const AdherenceWeek({
    required this.weekStart,
    required this.planned,
    required this.doneGame,
    required this.doneParentReport,
  });

  final DateTime weekStart;
  final int planned;
  final int doneGame;
  final int doneParentReport;
}

@immutable
class HomeAdherence {
  const HomeAdherence({
    required this.assignment,
    required this.weeks,
    this.feedback = const [],
  });

  final PlanAssignment assignment;
  final List<AdherenceWeek> weeks;

  /// What the parent said after the activity (D82, BK-136), newest first.
  final List<ParentFeedback> feedback;
}

/// The ready answers of a parent about one home activity on one day (D82).
/// The family's words: not used in any figure, never a measurement.
@immutable
class ParentFeedback {
  const ParentFeedback({required this.day, required this.answers});

  final DateTime day;
  final Set<HomeFeedbackAnswer> answers;
}

/// Everything W07 shows for one child and period.
@immutable
class ChildResults {
  const ChildResults({
    required this.from,
    required this.to,
    required this.skills,
    required this.trend,
    required this.markers,
    required this.goals,
    required this.adherence,
  });

  final DateTime from;
  final DateTime to;
  final List<SkillResultRow> skills;
  final List<TrendPoint> trend;
  final List<TimelineMarker> markers;
  final List<GoalProgress> goals;
  final List<HomeAdherence> adherence;

  /// Skills with trend data, in a stable order.
  List<String> get trendSkills =>
      ({for (final p in trend) p.skillId}.toList()..sort());
}

/// A play session in the drill-down (FR-MON-04).
@immutable
class ResultSession {
  const ResultSession({
    required this.id,
    required this.activityId,
    required this.activityVersion,
    required this.title,
    required this.context,
    required this.startedAt,
    required this.trials,
    required this.correctIndependent,
    required this.correctAssisted,
    this.freePractice = false,
    this.completed,
    this.adultAssisted = 0,
  });

  final String id;
  final String activityId;
  final int activityVersion;
  final BiText title;
  final PlayContext context;
  final bool freePractice;
  final DateTime startedAt;
  final bool? completed;
  final int trials;
  final int correctIndependent;
  final int correctAssisted;

  /// Correct answers an adult helped with (S02 center sessions,
  /// `adultAssisted`, BK-078); counted in [correctAssisted].
  final int adultAssisted;

  bool get centerSession => context == PlayContext.centerSession;
}

/// One trial of a session (FR-MON-04): outcome, attempts, hints, response
/// time, assisted, error type.
@immutable
class TrialDetail {
  const TrialDetail({
    required this.index,
    required this.outcome,
    this.attempts,
    this.hints = 0,
    this.responseMs,
    this.independent = false,
    this.assisted = false,
    this.adultAssisted = false,
    this.errorType,
  });

  final int index;
  final TrialOutcome outcome;
  final int? attempts;
  final int hints;
  final int? responseMs;
  final bool independent;
  final bool assisted;

  /// An adult helped (S02 center session, BK-078); also [assisted].
  final bool adultAssisted;
  final String? errorType;
}

/// Monday (UTC) of the week of [day].
DateTime weekStartOf(DateTime day) {
  final d = DateTime.utc(day.year, day.month, day.day);
  return d.subtract(Duration(days: d.weekday - 1));
}
