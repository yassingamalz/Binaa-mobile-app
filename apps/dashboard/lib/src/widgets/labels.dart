/// Localized labels of the specialist work (BK-049, BK-062, BK-068 –
/// BK-070, BK-073, BK-074). Every wording is non-diagnostic (D19) and is
/// checked against [bannedTerms] by test/bk049_clinical_test.dart.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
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
String suggestionText(AppLocalizations l, StaffSuggestion s) =>
    switch (s.kind) {
      SuggestionKind.criteriaMet => l.dashSuggestionCriteriaMet(
        skillName(l, s.skillId ?? ''),
      ),
      SuggestionKind.manyAssisted => l.dashSuggestionManyAssisted(
        skillName(l, s.skillId ?? ''),
      ),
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

/// Title of an activity in the interface language. Without a title the name
/// of its game, or a calm general name: never the activity ID.
String activityTitle(BuildContext context, BiText title, {String? engineId}) {
  final t = title.of(uiLanguage(context)).trim();
  if (t.isNotEmpty) return t;
  final l = AppLocalizations.of(context);
  return engineId == null ? l.dashActivityUnnamed : gameTypeName(l, engineId);
}

/// "Level 2" for the stored codes `D2` / `L2`; other text (written by a
/// specialist) stays as it is.
String levelName(AppLocalizations l, String level) {
  final m = RegExp(r'^[DL](\d+)$').firstMatch(level.trim());
  return m == null ? level : l.dashLevelValue(m.group(1)!);
}

/// Goal in a list: its skill and, when written, the goal text.
String goalLabel(AppLocalizations l, String skillId, String clinicalText) =>
    clinicalText.isEmpty
    ? skillName(l, skillId)
    : '${skillName(l, skillId)} – $clinicalText';

/// Skill IDs sorted by their name in the interface language.
List<String> skillsByName(AppLocalizations l, Iterable<String> skills) =>
    skills.toSet().toList()
      ..sort((a, b) => skillName(l, a).compareTo(skillName(l, b)));

/// What happened in a trial, in plain words. The games write about forty
/// codes (`errorType`, docs/04 §4); one label covers those that mean the
/// same to a specialist, and an unknown code is "another answer".
String errorTypeLabel(AppLocalizations l, String code) => switch (code) {
  'mismatch' || 'repeat_mismatch' => l.dashErrTypePairMismatch,
  'semantic_lure' ||
  'acoustic_lure' ||
  'related_lure' ||
  'visual_lure' ||
  'content_lure' ||
  'near_identical' => l.dashErrTypeSimilar,
  'chose_member' => l.dashErrTypeInGroup,
  'chose_present_item' => l.dashErrTypeStillThere,
  'colour_confusion' => l.dashErrTypeColour,
  'shape_confusion' => l.dashErrTypeShape,
  'confused_with' => l.dashErrTypeFeeling,
  'off_by_one' => l.dashErrTypeOffByOne,
  'numeral_confusion' => l.dashErrTypeNumber,
  'reversed' => l.dashErrTypeReversed,
  'order_swap' ||
  'order_wrong' ||
  'wrong_order' ||
  'wrong_position' ||
  'wrong_item_at' => l.dashErrTypeOrder,
  'omission' => l.dashErrTypeLeftOut,
  'wrong_bin' ||
  'wrong_slot' ||
  'wrong_place' ||
  'dropped_outside' => l.dashErrTypePlace,
  'perseveration' => l.dashErrTypeOldRule,
  'miss_tap' => l.dashErrTypeEmptyPlace,
  'skipped_go' => l.dashErrTypeNoTouch,
  'tapped_no_go' => l.dashErrTypeExtraTouch,
  _ => l.dashErrTypeOther,
};

/// Name of an audit log action (`auditActions`, docs/11 §18).
String auditActionLabel(AppLocalizations l, String action) => switch (action) {
  'auth.staff_signed_in' => l.dashAuditActionSignedIn,
  'clinical.read' => l.dashAuditActionClinicalRead,
  'profile.opened' => l.dashAuditActionProfileOpened,
  'account.deactivated' => l.dashAuditActionAccountDeactivated,
  'account.roles_changed' ||
  'membership.changed' => l.dashAuditActionRolesChanged,
  'membership.granted' => l.dashAuditActionRoleGranted,
  'membership.revoked' => l.dashAuditActionRoleRevoked,
  'invitation.created' => l.dashAuditActionInvitationCreated,
  'invitation.resent' => l.dashAuditActionInvitationResent,
  'invitation.cancelled' => l.dashAuditActionInvitationCancelled,
  'invitation.used' => l.dashAuditActionInvitationUsed,
  'invitation.changed' => l.dashAuditActionInvitationChanged,
  'child.created' => l.dashAuditActionChildCreated,
  'child.updated' => l.dashAuditActionChildUpdated,
  'child.deactivated' => l.dashAuditActionChildDeactivated,
  'child.reactivated' => l.dashAuditActionChildReactivated,
  'child.admin_note_changed' => l.dashAuditActionChildNote,
  'guardian.linked' ||
  'guardian.link_changed' => l.dashAuditActionGuardianLinked,
  'guardian.unlinked' => l.dashAuditActionGuardianUnlinked,
  'case.assigned' || 'case.changed' => l.dashAuditActionCaseAssigned,
  'case.ended' => l.dashAuditActionCaseEnded,
  'consent.given' => l.dashAuditActionConsentGiven,
  'consent.withdrawn' => l.dashAuditActionConsentWithdrawn,
  'plan.created' => l.dashAuditActionPlanCreated,
  'plan.version_created' || 'plan.changed' => l.dashAuditActionPlanSaved,
  'goal.created' => l.dashAuditActionGoalCreated,
  'goal.changed' || 'goal.level_changed' => l.dashAuditActionGoalChanged,
  'goal.closed' => l.dashAuditActionGoalClosed,
  'assignment.created' => l.dashAuditActionAssignmentCreated,
  'assignment.paused' => l.dashAuditActionAssignmentPaused,
  'assignment.resumed' => l.dashAuditActionAssignmentResumed,
  'assignment.replaced' => l.dashAuditActionAssignmentReplaced,
  'assignment.ended' => l.dashAuditActionAssignmentEnded,
  'assignment.difficulty_locked' => l.dashAuditActionDifficultyLocked,
  'assignment.difficulty_unlocked' => l.dashAuditActionDifficultyUnlocked,
  'free_practice.changed' => l.dashAuditActionFreePractice,
  'observation.removed' => l.dashAuditActionObservationRemoved,
  'observation.visibility_changed' => l.dashAuditActionObservationVisibility,
  'review.marked' => l.dashAuditActionReviewMarked,
  'release.created' => l.dashAuditActionReleaseCreated,
  'release.revoked' => l.dashAuditActionReleaseRevoked,
  'release.changed' => l.dashAuditActionReleaseChanged,
  'content.builder_draft_saved' => l.dashAuditActionContentDraft,
  'content.status_changed' => l.dashAuditActionContentStatus,
  'content.published' => l.dashAuditActionContentPublished,
  'content.imported' => l.dashAuditActionContentImported,
  'settings.comfort_changed' => l.dashAuditActionComfortSettings,
  'settings.accommodation_changed' => l.dashAuditActionAccommodations,
  'center.changed' ||
  'center.settings_changed' => l.dashAuditActionCenterSettings,
  'data.exported' ||
  'data.export_requested' ||
  'data.export_status_changed' => l.dashAuditActionDataExported,
  'deletion.requested' => l.dashAuditActionDeletionRequested,
  'retention.dry_run' => l.dashAuditActionRetentionCounted,
  'retention.executed' => l.dashAuditActionRetentionDeleted,
  'ingest.rejected' => l.dashAuditActionUploadRefused,
  _ when action.startsWith('assignment.') => l.dashAuditActionAssignmentEdited,
  _ when action.startsWith('assessment.') => l.dashAuditActionAssessment,
  _ when action.startsWith('observation.') => l.dashAuditActionObservation,
  _ when action.startsWith('suggestion.') => l.dashAuditActionSuggestion,
  _ when action.startsWith('deletion.') => l.dashAuditActionDeletionChanged,
  'comm.announcement_saved' => l.commAuditAnnouncementSaved,
  'comm.announcement_published' => l.commAuditAnnouncementPublished,
  'comm.announcement_withdrawn' => l.commAuditAnnouncementWithdrawn,
  'comm.message_sent' => l.commAuditMessageSent,
  'comm.appointment_proposed' => l.commAuditAppointmentProposed,
  'comm.appointment_confirmed' => l.commAuditAppointmentConfirmed,
  'comm.appointment_change_requested' => l.commAuditAppointmentChange,
  'comm.appointment_cancelled' => l.commAuditAppointmentCancelled,
  'comm.document_shared' => l.commAuditDocumentShared,
  'comm.document_withdrawn' => l.commAuditDocumentWithdrawn,
  'comm.form_saved' => l.commAuditFormSaved,
  'comm.form_published' => l.commAuditFormPublished,
  'comm.form_withdrawn' => l.commAuditFormWithdrawn,
  'comm.form_answered' => l.commAuditFormAnswered,
  _ when action.startsWith('pin.') => l.dashAuditActionPin,
  _ => l.dashAuditActionOther,
};

/// A small chip with the name of a skill.
class SkillChip extends StatelessWidget {
  const SkillChip(this.skillId, {super.key, this.tone = ChipTone.brand});

  final String skillId;
  final ChipTone tone;

  @override
  Widget build(BuildContext context) =>
      StatusChip(skillName(AppLocalizations.of(context), skillId), tone: tone);
}
