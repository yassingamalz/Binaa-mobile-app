/// Localized labels of the specialist work (BK-049, BK-062, BK-068 –
/// BK-070, BK-073, BK-074). Every wording is non-diagnostic (D19) and is
/// checked against [bannedTerms] by test/bk049_clinical_test.dart.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/specialist_models.dart';
import 'common.dart';

/// Words the staff-only suggestions and parent-facing texts never use
/// (docs/18 §4 F, FR Q9). Draft list until the clinical owner confirms it
/// **[Assumption – pending D6]**.
const List<String> bannedTerms = [
  'diagnos',
  'disorder',
  'abnormal',
  'delay',
  'failed',
  'score',
  ' iq',
  'تشخيص',
  'اضطراب',
  'غير طبيعي',
  'تأخر',
  'فشل',
  'رسب',
  'درجة الذكاء',
];

/// Language code of the interface (`ar` or `en`).
String uiLanguage(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

String placeLabel(AppLocalizations l, AssignmentPlace place) => switch (place) {
  AssignmentPlace.center => l.dashPlaceCenter,
  AssignmentPlace.home => l.dashPlaceHome,
  AssignmentPlace.both => l.dashPlaceBoth,
};

String assignmentStatusLabel(AppLocalizations l, AssignmentStatus s) =>
    switch (s) {
      AssignmentStatus.active => l.dashAssignmentActive,
      AssignmentStatus.paused => l.dashAssignmentPaused,
      AssignmentStatus.ended => l.dashAssignmentEnded,
      AssignmentStatus.replaced => l.dashAssignmentReplaced,
    };

ChipTone assignmentStatusTone(AssignmentStatus s) => switch (s) {
  AssignmentStatus.active => ChipTone.positive,
  AssignmentStatus.paused => ChipTone.attention,
  _ => ChipTone.neutral,
};

String planStatusLabel(AppLocalizations l, PlanStatus? s) => switch (s) {
  null => l.dashPlanNone,
  PlanStatus.draft => l.dashPlanDraft,
  PlanStatus.active => l.dashPlanActive,
  PlanStatus.closed => l.dashPlanClosed,
};

String goalStatusLabel(AppLocalizations l, GoalStatus s) => switch (s) {
  GoalStatus.active => l.dashGoalActive,
  GoalStatus.criteriaMetPendingReview => l.dashGoalReadyForReview,
  GoalStatus.closed => l.dashGoalClosed,
};

String metricLabel(AppLocalizations l, CriteriaMetric m) => switch (m) {
  CriteriaMetric.independentAccuracy => l.dashMetricIndependent,
  CriteriaMetric.accuracyWithHints => l.dashMetricWithHints,
  CriteriaMetric.completedSessions => l.dashMetricSessions,
};

String contextLabel(AppLocalizations l, PlayContext c) => switch (c) {
  PlayContext.home => l.dashPlaceHome,
  PlayContext.centerSession => l.dashPlaceCenter,
};

String observationContextLabel(AppLocalizations l, ObservationContext c) =>
    switch (c) {
      ObservationContext.centerSession => l.dashPlaceCenter,
      ObservationContext.home => l.dashPlaceHome,
      ObservationContext.other => l.dashContextOther,
    };

String reviewStatusLabel(AppLocalizations l, ReviewStatus s) => switch (s) {
  ReviewStatus.draft => l.dashReviewDraft,
  ReviewStatus.inReview => l.dashReviewInReview,
  ReviewStatus.changesRequested => l.dashReviewChangesRequested,
  ReviewStatus.approved => l.dashReviewApproved,
  ReviewStatus.published => l.dashReviewPublished,
  ReviewStatus.retired => l.dashReviewRetired,
};

ChipTone reviewStatusTone(ReviewStatus s) => switch (s) {
  ReviewStatus.published => ChipTone.positive,
  ReviewStatus.approved => ChipTone.brand,
  ReviewStatus.inReview => ChipTone.attention,
  ReviewStatus.changesRequested => ChipTone.negative,
  _ => ChipTone.neutral,
};

String releaseKindLabel(AppLocalizations l, ReleaseKind k) => switch (k) {
  ReleaseKind.skillSummary => l.dashReleaseSkillSummary,
  ReleaseKind.observation => l.dashReleaseObservation,
  ReleaseKind.goalProgress => l.dashReleaseGoalProgress,
  ReleaseKind.recommendation => l.dashReleaseRecommendation,
};

/// Non-diagnostic text of a staff-only suggestion (FR-CP-07).
String suggestionText(
  AppLocalizations l,
  StaffSuggestion s,
) => switch (s.kind) {
  SuggestionKind.criteriaMet => l.dashSuggestionCriteriaMet(s.skillId ?? ''),
  SuggestionKind.manyAssisted => l.dashSuggestionManyAssisted(s.skillId ?? ''),
  SuggestionKind.noHomeActivity => l.dashSuggestionNoHomeActivity(
    '${s.days ?? 0}',
  ),
};

String weekdayLabel(AppLocalizations l, int day) => switch (day) {
  1 => l.dashDayMon,
  2 => l.dashDayTue,
  3 => l.dashDayWed,
  4 => l.dashDayThu,
  5 => l.dashDayFri,
  6 => l.dashDaySat,
  _ => l.dashDaySun,
};

String checklistLabel(AppLocalizations l, ChecklistSection s) => switch (s) {
  ChecklistSection.a => l.dashChecklistA,
  ChecklistSection.b => l.dashChecklistB,
  ChecklistSection.c => l.dashChecklistC,
  ChecklistSection.d => l.dashChecklistD,
  ChecklistSection.e => l.dashChecklistE,
  ChecklistSection.f => l.dashChecklistF,
  ChecklistSection.g => l.dashChecklistG,
  ChecklistSection.h => l.dashChecklistH,
};

String blockerLabel(AppLocalizations l, PublishBlocker b) => switch (b) {
  PublishBlocker.tts => l.dashBlockerTts,
  PublishBlocker.assetNotes => l.dashBlockerAssetNotes,
};

/// Change names of assignment_history.
String historyChangeLabel(AppLocalizations l, String change) =>
    switch (change) {
      'created' => l.dashHistoryCreated,
      'paused' => l.dashHistoryPaused,
      'resumed' => l.dashHistoryResumed,
      'replaced' => l.dashHistoryReplaced,
      'ended' => l.dashHistoryEnded,
      'difficulty_locked' => l.dashHistoryLocked,
      'difficulty_unlocked' => l.dashHistoryUnlocked,
      _ => l.dashHistoryEdited,
    };

/// "2 of 3" this week (FR-MON-05), without judgement wording.
String weekProgress(AppLocalizations l, int done, int planned) =>
    l.dashWeekProgress('$done', '$planned');

/// Title of an activity in the interface language.
String activityTitle(BuildContext context, BiText title, String fallback) {
  final t = title.of(uiLanguage(context));
  return t.isEmpty ? fallback : t;
}

/// A small left-to-right code chip (skill IDs, activity IDs).
class CodeChip extends StatelessWidget {
  const CodeChip(this.code, {super.key, this.tone = ChipTone.brand});

  final String code;
  final ChipTone tone;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: StatusChip(code, tone: tone),
  );
}
