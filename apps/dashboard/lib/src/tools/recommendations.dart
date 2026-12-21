/// Rule-based difficulty and activity suggestions for the specialist
/// (BK-089; FR-AS-05 `recommend`, FR-AI-01, FR-AI-02).
///
/// The rules read the practice results of W07 (BK-071 / BK-072) and only
/// ever produce **suggestions**: nothing changes until the specialist opens
/// W06 and saves (FR-AS-05: a specialist override always wins). They never
/// describe the child, never compare with other children and never say
/// what a child "has" (D19, NFR-SAFE-05, NFR-SAFE-06). Suggestions are
/// staff-only (FR-AI-03) and are computed in the dashboard from figures it
/// already shows; no child data leaves it (NFR-PRIV-12).
///
/// Every threshold is a placeholder until the clinical owner sets it
/// **[Assumption – pending D6]**. Only assignments in mode `recommend`
/// without a lock get difficulty suggestions (FR-AI-01: "no recommendation
/// applies to a locked assignment").
library;

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter/foundation.dart';

import '../backend/backend.dart';

/// Thresholds of the rules **[Assumption – pending D6]**: placeholders,
/// not clinical values.
@immutable
class RecommendationRules {
  const RecommendationRules({
    this.minTrials = 20,
    this.raiseAtIndependentPct = 80,
    this.lowerBelowIndependentPct = 40,
    this.levels = const ['D1', 'D2', 'D3'],
  });

  /// Fewer trials in the period: no suggestion (too little practice).
  final int minTrials;

  /// Correct without help at or above this share: suggest the next level.
  final int raiseAtIndependentPct;

  /// Correct without help below this share: suggest more support.
  final int lowerBelowIndependentPct;

  /// Difficulty labels in order (the same as W06 until D6).
  final List<String> levels;

  /// The values used until the clinical owner decides (D6).
  static const RecommendationRules placeholder = RecommendationRules();
}

enum RecommendationKind {
  /// Practice goes well without help: the next difficulty level.
  raiseDifficulty,

  /// Most answers need help: the previous difficulty level.
  lowerDifficulty,

  /// Most answers need help and hints are off: hints back on.
  hintsBackOn,

  /// The highest level goes well: another published activity for the same
  /// skill (FR-AI-02).
  tryRelatedActivity,

  /// An open goal has no open assignment: a published activity that trains
  /// its skill (FR-AI-02).
  activityForGoal,
}

/// The figures a suggestion is based on, shown next to it so the
/// specialist can judge it.
@immutable
class RecommendationEvidence {
  const RecommendationEvidence({
    required this.trials,
    required this.correctIndependent,
    required this.correctAssisted,
  });

  final int trials;
  final int correctIndependent;
  final int correctAssisted;

  int get independentPct =>
      trials == 0 ? 0 : (100 * correctIndependent / trials).round();

  int get assistedPct =>
      trials == 0 ? 0 : (100 * correctAssisted / trials).round();
}

/// One suggestion. The specialist applies it in W06 or dismisses it.
@immutable
class Recommendation {
  const Recommendation({
    required this.kind,
    required this.skillId,
    this.assignment,
    this.goal,
    this.suggestedDifficulty,
    this.activity,
    this.evidence,
  });

  final RecommendationKind kind;
  final String skillId;

  /// The assignment it is about (all kinds but [activityForGoal]).
  final PlanAssignment? assignment;

  /// The goal without an assignment ([activityForGoal]).
  final PlanGoal? goal;

  /// The level W06 opens with (raise / lower).
  final String? suggestedDifficulty;

  /// The published activity to look at (related activity, goal).
  final LibraryActivity? activity;
  final RecommendationEvidence? evidence;

  /// Stable key, for "dismiss" and tests.
  String get key =>
      '${kind.name}_${assignment?.id ?? goal?.id ?? ''}_'
      '${activity?.activityId ?? suggestedDifficulty ?? ''}';
}

/// Game results of [skillId] as primary skill in the period: free practice
/// and other sources left out (FR-RA-06). Home and center are counted
/// together for the rule **[Assumption – pending D6]**; independent and
/// assisted stay apart (FR-RA-05).
RecommendationEvidence evidenceFor(ChildResults results, String skillId) {
  var trials = 0;
  var independent = 0;
  var assisted = 0;
  for (final r in results.skills) {
    if (r.skillId != skillId ||
        r.role != SkillRole.primary ||
        r.source != ResultSource.game ||
        r.freePractice) {
      continue;
    }
    trials += r.trials;
    independent += r.correctIndependent;
    assisted += r.correctAssisted;
  }
  return RecommendationEvidence(
    trials: trials,
    correctIndependent: independent,
    correctAssisted: assisted,
  );
}

/// The suggestions for one child and period.
List<Recommendation> recommend({
  required ChildResults results,
  required ChildPlan? plan,
  required List<LibraryActivity> library,
  RecommendationRules rules = RecommendationRules.placeholder,
}) {
  final out = <Recommendation>[];
  final assignments = plan?.assignments ?? const <PlanAssignment>[];
  final open = [
    for (final a in assignments)
      if (a.isOpen) a,
  ];
  final published = [
    for (final a in library)
      if (a.assignable) a,
  ]..sort((a, b) => a.activityId.compareTo(b.activityId));
  bool assigned(String activityId) =>
      open.any((a) => !a.isTask && a.activityId == activityId);
  LibraryActivity? relatedFor(String skillId, {String? except}) => published
      .where(
        (x) =>
            x.primarySkill == skillId &&
            x.activityId != except &&
            !assigned(x.activityId),
      )
      .firstOrNull;

  for (final a in open) {
    if (a.isTask ||
        a.status != AssignmentStatus.active ||
        a.difficultyLocked ||
        a.difficultyMode != DifficultyMode.recommend) {
      continue;
    }
    final skill = a.skillId;
    if (skill == null) continue;
    final e = evidenceFor(results, skill);
    if (e.trials < rules.minTrials) continue;
    final level = rules.levels.indexOf(a.difficulty ?? '');
    if (e.independentPct >= rules.raiseAtIndependentPct) {
      if (level >= 0 && level < rules.levels.length - 1) {
        out.add(
          Recommendation(
            kind: RecommendationKind.raiseDifficulty,
            skillId: skill,
            assignment: a,
            suggestedDifficulty: rules.levels[level + 1],
            evidence: e,
          ),
        );
      } else if (relatedFor(skill, except: a.activityId) case final next?) {
        out.add(
          Recommendation(
            kind: RecommendationKind.tryRelatedActivity,
            skillId: skill,
            assignment: a,
            activity: next,
            evidence: e,
          ),
        );
      }
    } else if (e.independentPct < rules.lowerBelowIndependentPct) {
      if (!a.overrides.hintsOn) {
        out.add(
          Recommendation(
            kind: RecommendationKind.hintsBackOn,
            skillId: skill,
            assignment: a,
            evidence: e,
          ),
        );
      } else if (level > 0) {
        out.add(
          Recommendation(
            kind: RecommendationKind.lowerDifficulty,
            skillId: skill,
            assignment: a,
            suggestedDifficulty: rules.levels[level - 1],
            evidence: e,
          ),
        );
      }
    }
  }

  for (final g in plan?.goals ?? const <PlanGoal>[]) {
    if (g.status == GoalStatus.closed) continue;
    final fed = open.any((a) => a.goalId == g.id);
    if (fed) continue;
    if (relatedFor(g.skillId) case final activity?) {
      out.add(
        Recommendation(
          kind: RecommendationKind.activityForGoal,
          skillId: g.skillId,
          goal: g,
          activity: activity,
        ),
      );
    }
  }
  return out;
}
