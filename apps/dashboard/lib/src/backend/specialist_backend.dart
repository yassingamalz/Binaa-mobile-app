/// Specialist work of the dashboard (BK-049, BK-062, BK-068 – BK-070,
/// BK-073, BK-074), part of [DashboardBackend].
///
/// Every write is checked like the database does it (RLS of docs/11 §12,
/// triggers of `20261206090700_triggers.sql`, RPCs of
/// `20261219400001_specialist_work.sql`): only assigned specialists edit a
/// child; only published versions can be assigned (D48); approvals and
/// publishing follow docs/18 §2; every control action leaves an audit row
/// (FR-MON-12, NFR-SEC-09).
library;

import 'package:benaa_core_models/benaa_core_models.dart';

import 'results_models.dart';
import 'specialist_models.dart';

abstract interface class SpecialistBackend {
  // --- W01 (BK-073) -------------------------------------------------------

  /// Children of the signed-in specialist with their home figures
  /// (FR-MON-01) and the ready-for-review list (FR-MON-10).
  Future<SpecialistHome> specialistHome();

  /// Marks the new results of a child as reviewed, with an optional note
  /// (FR-MON-11). The child's "new home results" item leaves the list.
  Future<void> markReviewed(String childId, {String? note});

  /// Review marks of a child, newest first.
  Future<List<ReviewMark>> reviewMarks(String childId);

  // --- W07 (BK-072) -------------------------------------------------------

  /// Per-skill results, weekly trend with plan and difficulty markers, goal
  /// criteria status and home adherence of [childId] between [from] and
  /// [to] (dates, inclusive). [context] filters home or center
  /// (FR-MON-02). Assigned specialists only (FR-RA-11).
  Future<ChildResults> childResults(
    String childId, {
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  });

  /// Sessions with trials of [skillId] (as primary skill) in the period,
  /// newest first (FR-MON-04).
  Future<List<ResultSession>> resultSessions(
    String childId, {
    required String skillId,
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  });

  /// Trials of one session in order (FR-MON-04).
  Future<List<TrialDetail>> sessionTrials(String childId, String sessionId);

  // --- W04 (BK-068) -------------------------------------------------------

  /// The child's open plan (draft or active), or null when none exists
  /// (D19: a child may play without a plan).
  Future<ChildPlan?> childPlan(String childId);

  /// Creates a draft plan for a child without one (FR-PL-01).
  Future<ChildPlan> createPlan(String childId);

  /// Saves the plan as a new version with [reason] (FR-PL-04). Throws
  /// [BackendErrorKind.conflict] when [expectedRowVersion] is old
  /// (FR-PL-07): the other save is never overwritten.
  Future<ChildPlan> savePlan(
    String childId, {
    required int expectedRowVersion,
    required String reason,
    required List<GoalDraft> goals,
    PlanStatus? status,
    DateTime? reviewDate,
  });

  /// An earlier version, read-only (FR-PL-04).
  Future<PlanVersionSnapshot> planVersion(String childId, int versionNo);

  /// Skill IDs a goal or filter may use (not deprecated, docs/03).
  Future<List<String>> goalSkillIds();

  // --- W05 (BK-069) -------------------------------------------------------

  /// Library of the center: specialists see published versions; reviewers
  /// and admins see every version with [includeUnpublished] (W10).
  Future<List<LibraryActivity>> library({bool includeUnpublished = false});

  // --- W06 (BK-070) -------------------------------------------------------

  /// Assigns a published version to a child (FR-AS-01). Creates a draft
  /// plan when the child has none.
  Future<PlanAssignment> assignActivity(String childId, AssignmentDraft draft);

  /// Edits place, frequency, difficulty, overrides or guidance (FR-AS-07).
  Future<PlanAssignment> updateAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  );

  /// Pause, resume ([AssignmentStatus.active]) or end (FR-AS-07).
  Future<void> setAssignmentStatus(
    String childId,
    String assignmentId,
    AssignmentStatus status,
  );

  /// Ends [assignmentId] as `replaced` and assigns [draft] instead.
  Future<PlanAssignment> replaceAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  );

  /// Who changed an assignment and when (FR-AS-07).
  Future<List<AssignmentHistoryEntry>> assignmentHistory(
    String childId,
    String assignmentId,
  );

  /// Free practice switch per child, off by default (FR-AS-08, D27).
  Future<void> setFreePractice(String childId, FreePractice value);

  // --- W03 clinical tabs (BK-049) -----------------------------------------

  Future<List<AssessmentRecord>> assessments(String childId);

  Future<AssessmentRecord> addAssessment(
    String childId, {
    required DateTime assessedOn,
    required String type,
    String? summary,
  });

  Future<List<ClinicalObservation>> observations(String childId);

  Future<ClinicalObservation> addObservation(
    String childId, {
    required DateTime observedOn,
    required ObservationContext context,
    required ObservationVisibility visibility,
    required String body,
    String? skillId,
  });

  Future<void> setObservationVisibility(
    String childId,
    String observationId,
    ObservationVisibility visibility,
  );

  /// Staff-only suggestions (FR-CP-07): assigned specialists, and admins
  /// after an audited clinical read (D32). Never guardians.
  Future<List<StaffSuggestion>> suggestions(String childId);

  Future<void> dismissSuggestion(String childId, String suggestionId);

  // --- Releases (BK-074) --------------------------------------------------

  Future<List<ReleaseInfo>> releases(String childId);

  /// Releases a per-skill summary, goal progress, recommendation or a
  /// releasable observation to the child's guardians (FR-PA-05, D26).
  Future<ReleaseInfo> release(String childId, ReleaseDraft draft);

  Future<void> revokeRelease(String childId, String releaseId);

  // --- W10 (BK-062) -------------------------------------------------------

  /// Every activity version with its review state (FR-AD-04).
  Future<List<ContentVersion>> contentVersions();

  /// Review history of one version, oldest first.
  Future<List<ContentReviewEntry>> contentHistory(
    String activityId,
    int version,
  );

  /// Moves a version (docs/18 §2.1): a specialist reviewer approves or
  /// requests changes (with the checklist); an admin publishes or retires.
  /// Throws [BackendErrorKind.publishBlocked] for TTS audio or missing
  /// asset notes (FR-LIB-10).
  Future<void> reviewContent(
    String activityId,
    int version,
    ReviewStatus to, {
    String? comment,
    Map<ChecklistSection, ChecklistResult> checklist = const {},
  });
}
