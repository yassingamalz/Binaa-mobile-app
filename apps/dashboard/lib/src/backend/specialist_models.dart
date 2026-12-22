/// View models of the specialist work in the dashboard (BK-049, BK-062,
/// BK-068 – BK-070, BK-073, BK-074): plan and goals with versions (W04),
/// activity library (W05), assignments (W06), specialist home (W01),
/// clinical records of W03, releases to guardians and content review (W10).
///
/// They mirror the tables of `backend/supabase` (docs/11 §6.4 – §6.6) but
/// hold only what the screens show. Clinical values (criteria metrics,
/// levels, banned terms) are drafts until the clinical owner is named
/// **[Assumption – pending D6]**. Nothing here is a diagnosis (D19).
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// Text in both content languages (parent-facing texts, guidance, titles).
@immutable
class BiText {
  const BiText({this.ar = '', this.en = ''});

  final String ar;
  final String en;

  bool get isEmpty => ar.trim().isEmpty && en.trim().isEmpty;

  /// Text of [languageCode], falling back to the other language.
  String of(String languageCode) {
    final first = languageCode == 'en' ? en : ar;
    if (first.trim().isNotEmpty) return first;
    return languageCode == 'en' ? ar : en;
  }

  BiText trimmed() => BiText(ar: ar.trim(), en: en.trim());

  Map<String, String> toJson() => {
    if (ar.trim().isNotEmpty) 'ar': ar.trim(),
    if (en.trim().isNotEmpty) 'en': en.trim(),
  };

  static BiText fromJson(Object? json) {
    if (json is! Map) return const BiText();
    return BiText(
      ar: json['ar'] as String? ?? '',
      en: json['en'] as String? ?? '',
    );
  }
}

// --- W04 plan and goals (BK-068) --------------------------------------------

/// Which result measure a goal's criteria use. The list is a draft for the
/// clinical owner **[Assumption – pending D6]**; no measure is pre-selected
/// (FR-PL-03, NFR-CONT-06).
enum CriteriaMetric {
  independentAccuracy('independent_accuracy'),
  accuracyWithHints('accuracy_with_hints'),
  completedSessions('completed_sessions');

  const CriteriaMetric(this.wire);
  final String wire;

  static CriteriaMetric? fromWire(Object? value) {
    for (final m in values) {
      if (m.wire == value) return m;
    }
    return null;
  }
}

/// Mastery criteria of one goal, filled in by the specialist only
/// (FR-PL-03). Every field starts empty.
@immutable
class MasteryCriteria {
  const MasteryCriteria({
    required this.metric,
    required this.threshold,
    required this.sessions,
    required this.contexts,
  });

  final CriteriaMetric metric;

  /// Percent (accuracy metrics) or count (sessions metric).
  final int threshold;

  /// Number of consecutive sessions that must meet [threshold].
  final int sessions;

  /// Which contexts count (home, center); never empty.
  final Set<PlayContext> contexts;

  bool get isValid =>
      threshold > 0 &&
      (metric == CriteriaMetric.completedSessions || threshold <= 100) &&
      sessions > 0 &&
      sessions <= 50 &&
      contexts.isNotEmpty;

  Map<String, Object?> toJson() => {
    'metric': metric.wire,
    'threshold': threshold,
    'sessions': sessions,
    'contexts': [for (final c in contexts) c.wire],
  };

  static MasteryCriteria? fromJson(Object? json) {
    if (json is! Map) return null;
    final metric = CriteriaMetric.fromWire(json['metric']);
    if (metric == null) return null;
    return MasteryCriteria(
      metric: metric,
      threshold: (json['threshold'] as num?)?.toInt() ?? 0,
      sessions: (json['sessions'] as num?)?.toInt() ?? 0,
      contexts: {
        for (final c in (json['contexts'] as List?) ?? const [])
          if (c == 'home') PlayContext.home else PlayContext.centerSession,
      },
    );
  }
}

/// One goal of a plan (FR-PL-02, FR-PL-03, FR-PL-08).
@immutable
class PlanGoal {
  const PlanGoal({
    required this.id,
    required this.skillId,
    required this.status,
    this.targetLevel,
    this.clinicalText = '',
    this.parentText = const BiText(),
    this.criteria,
  });

  final String id;

  /// Skill ID of the taxonomy (docs/03), never deprecated.
  final String skillId;

  /// Target developmental level; free text until the levels are approved
  /// **[Assumption – pending D6]**.
  final String? targetLevel;
  final String clinicalText;

  /// Shown to guardians only after release (FR-PL-08, FR-PA-03).
  final BiText parentText;

  /// Null means "criteria not yet set" (NFR-CONT-06).
  final MasteryCriteria? criteria;
  final GoalStatus status;

  GoalCriteriaState get criteriaState =>
      criteria == null ? GoalCriteriaState.notSet : GoalCriteriaState.set;

  bool get readyForReview => status == GoalStatus.criteriaMetPendingReview;
}

/// A goal as edited in W04 before saving. [id] is null for a new goal.
@immutable
class GoalDraft {
  const GoalDraft({
    this.id,
    required this.skillId,
    this.targetLevel,
    this.clinicalText = '',
    this.parentText = const BiText(),
    this.criteria,
    this.criteriaNotSet = false,
    this.status = GoalStatus.active,
  });

  factory GoalDraft.of(PlanGoal goal) => GoalDraft(
    id: goal.id,
    skillId: goal.skillId,
    targetLevel: goal.targetLevel,
    clinicalText: goal.clinicalText,
    parentText: goal.parentText,
    criteria: goal.criteria,
    criteriaNotSet: goal.criteria == null,
    status: goal.status,
  );

  final String? id;
  final String skillId;
  final String? targetLevel;
  final String clinicalText;
  final BiText parentText;
  final MasteryCriteria? criteria;

  /// The specialist chose "criteria not yet set" on purpose (FR-PL-03).
  final bool criteriaNotSet;
  final GoalStatus status;

  /// A goal is saved only with valid criteria or "not yet set".
  bool get canSave =>
      skillId.isNotEmpty &&
      (criteriaNotSet ? criteria == null : (criteria?.isValid ?? false));

  GoalDraft copyWith({
    String? skillId,
    String? targetLevel,
    String? clinicalText,
    BiText? parentText,
    MasteryCriteria? criteria,
    bool clearCriteria = false,
    bool? criteriaNotSet,
    GoalStatus? status,
  }) => GoalDraft(
    id: id,
    skillId: skillId ?? this.skillId,
    targetLevel: targetLevel ?? this.targetLevel,
    clinicalText: clinicalText ?? this.clinicalText,
    parentText: parentText ?? this.parentText,
    criteria: clearCriteria ? null : criteria ?? this.criteria,
    criteriaNotSet: criteriaNotSet ?? this.criteriaNotSet,
    status: status ?? this.status,
  );
}

/// One saved version of a plan (FR-PL-04): author, date and reason.
@immutable
class PlanVersionInfo {
  const PlanVersionInfo({
    required this.versionNo,
    required this.authorName,
    required this.createdAt,
    required this.reason,
  });

  final int versionNo;
  final String authorName;
  final DateTime createdAt;
  final String reason;
}

/// Free practice per child (FR-AS-08, D27 option B): off by default.
@immutable
class FreePractice {
  const FreePractice({this.enabled = false, this.domains = const {}});

  final bool enabled;

  /// Domain codes of the worlds the child may explore (e.g. `VIS`).
  final Set<String> domains;
}

/// W04: the child's plan, its goals, assignments and versions.
@immutable
class ChildPlan {
  const ChildPlan({
    required this.planId,
    required this.childId,
    required this.status,
    required this.rowVersion,
    required this.versionNo,
    required this.goals,
    required this.assignments,
    required this.versions,
    this.reviewDate,
    this.freePractice = const FreePractice(),
  });

  final String planId;
  final String childId;
  final PlanStatus status;
  final DateTime? reviewDate;

  /// Optimistic lock (FR-PL-07): a save with an older value is refused.
  final int rowVersion;

  /// Current version number; 0 before the first save.
  final int versionNo;
  final List<PlanGoal> goals;
  final List<PlanAssignment> assignments;

  /// Newest first.
  final List<PlanVersionInfo> versions;
  final FreePractice freePractice;

  PlanGoal? goal(String id) => goals.where((g) => g.id == id).firstOrNull;
}

/// A read-only earlier version of the plan (FR-PL-04).
@immutable
class PlanVersionSnapshot {
  const PlanVersionSnapshot({
    required this.info,
    required this.status,
    required this.goals,
    required this.assignments,
    this.reviewDate,
  });

  final PlanVersionInfo info;
  final PlanStatus status;
  final DateTime? reviewDate;
  final List<PlanGoal> goals;
  final List<PlanAssignment> assignments;
}

// --- W05 library (BK-069) ---------------------------------------------------

/// One activity version of the library (FR-LIB-02 metadata shown in W05).
@immutable
class LibraryActivity {
  const LibraryActivity({
    required this.activityId,
    required this.version,
    required this.engineId,
    required this.domain,
    required this.primarySkill,
    required this.title,
    required this.locales,
    required this.reviewStatus,
    this.secondarySkills = const [],
    this.level,
    this.difficulty,
    this.suitableForHome = true,
    this.questionCount,
    this.distractorCount,
    this.hintLevels = const [],
    this.timeLimitSeconds,
    this.objective = const BiText(),
    this.aiGenerated = true,
    this.hasTts = false,
    this.assetNotesComplete = true,
  });

  final String activityId;
  final int version;
  final String engineId;
  final String domain;
  final String primarySkill;
  final List<String> secondarySkills;
  final String? level;
  final String? difficulty;
  final BiText title;
  final Set<ContentLocale> locales;
  final bool suitableForHome;
  final int? questionCount;
  final int? distractorCount;
  final List<int> hintLevels;
  final int? timeLimitSeconds;
  final BiText objective;
  final ReviewStatus reviewStatus;

  /// Marked AI-generated (B§10); needs the same approval.
  final bool aiGenerated;

  /// Audio flagged as TTS (D18): blocks approval and publishing.
  final bool hasTts;

  /// Every asset has origin and licence notes (FR-LIB-10).
  final bool assetNotesComplete;

  String get key => '$activityId@$version';

  /// Only published versions are assignable (D48).
  bool get assignable => reviewStatus == ReviewStatus.published;

  /// Primary or secondary skill (FR-LIB-04 filter).
  bool trainsSkill(String skillId) =>
      primarySkill == skillId || secondarySkills.contains(skillId);
}

/// Filters of W05 (FR-LIB-04). No age filter (B§3).
@immutable
class LibraryFilter {
  const LibraryFilter({
    this.text = '',
    this.domain,
    this.skillId,
    this.level,
    this.engineId,
    this.locale,
    this.homeOnly = false,
  });

  final String text;
  final String? domain;
  final String? skillId;
  final String? level;
  final String? engineId;
  final ContentLocale? locale;
  final bool homeOnly;

  bool matches(LibraryActivity a) {
    final q = text.trim().toLowerCase();
    return (q.isEmpty ||
            a.activityId.toLowerCase().contains(q) ||
            a.title.ar.contains(q) ||
            a.title.en.toLowerCase().contains(q)) &&
        (domain == null || a.domain == domain) &&
        (skillId == null || a.trainsSkill(skillId!)) &&
        (level == null || a.level == level || a.difficulty == level) &&
        (engineId == null || a.engineId == engineId) &&
        (locale == null || a.locales.contains(locale)) &&
        (!homeOnly || a.suitableForHome);
  }
}

// --- W06 assignments (BK-070) -----------------------------------------------

/// Per-child overrides within the activity's bounds (FR-AS-04).
@immutable
class AssignmentOverrides {
  const AssignmentOverrides({
    this.hintsOn = true,
    this.questionCount,
    this.timeLimitSeconds,
    this.tapToPlace,
    this.reinforcement,
  });

  final bool hintsOn;
  final int? questionCount;

  /// Off (null) by default (FR-AS-04).
  final int? timeLimitSeconds;
  final bool? tapToPlace;

  /// Values come from the clinical owner [Assumption – pending D6].
  final String? reinforcement;

  Map<String, Object?> toJson() => {
    'hintsOn': hintsOn,
    'questionCount': ?questionCount,
    'timeLimitSeconds': ?timeLimitSeconds,
    'tapToPlace': ?tapToPlace,
    'reinforcement': ?reinforcement,
  };

  static AssignmentOverrides fromJson(Object? json) {
    if (json is! Map) return const AssignmentOverrides();
    return AssignmentOverrides(
      hintsOn: json['hintsOn'] as bool? ?? true,
      questionCount: (json['questionCount'] as num?)?.toInt(),
      timeLimitSeconds: (json['timeLimitSeconds'] as num?)?.toInt(),
      tapToPlace: json['tapToPlace'] as bool?,
      reinforcement: json['reinforcement'] as String?,
    );
  }
}

/// Parent guidance of a home assignment (FR-AS-06, CUR§7).
@immutable
class ParentGuidance {
  const ParentGuidance({
    this.whatItTrains = const BiText(),
    this.howToHelp = const BiText(),
    this.howLong = const BiText(),
    this.ifFrustrated = const BiText(),
  });

  final BiText whatItTrains;
  final BiText howToHelp;
  final BiText howLong;
  final BiText ifFrustrated;

  bool get isEmpty =>
      whatItTrains.isEmpty &&
      howToHelp.isEmpty &&
      howLong.isEmpty &&
      ifFrustrated.isEmpty;

  Map<String, Object?> toJson() => {
    'whatItTrains': whatItTrains.toJson(),
    'howToHelp': howToHelp.toJson(),
    'howLong': howLong.toJson(),
    'ifFrustrated': ifFrustrated.toJson(),
  };

  static ParentGuidance fromJson(Object? json) {
    if (json is! Map) return const ParentGuidance();
    return ParentGuidance(
      whatItTrains: BiText.fromJson(json['whatItTrains']),
      howToHelp: BiText.fromJson(json['howToHelp']),
      howLong: BiText.fromJson(json['howLong']),
      ifFrustrated: BiText.fromJson(json['ifFrustrated']),
    );
  }
}

/// What W06 saves (FR-AS-01 – FR-AS-07).
@immutable
class AssignmentDraft {
  const AssignmentDraft({
    required this.activityId,
    required this.activityVersion,
    required this.place,
    required this.frequencyPerWeek,
    this.goalId,
    this.skillId,
    this.days = const [],
    this.difficultyMode = DifficultyMode.fixed,
    this.difficulty,
    this.difficultyLocked = false,
    this.overrides = const AssignmentOverrides(),
    this.guidance = const ParentGuidance(),
    this.kind = AssignmentKind.activity,
    this.taskText = const BiText(),
  });

  /// An off-screen task (FR-AS-09, BK-090): [taskText] says what to do;
  /// there is no activity ([activityId] empty, [activityVersion] 0).
  const AssignmentDraft.offscreenTask({
    required this.taskText,
    required this.frequencyPerWeek,
    this.goalId,
    this.skillId,
    this.days = const [],
    this.guidance = const ParentGuidance(),
  }) : kind = AssignmentKind.offscreenTask,
       activityId = '',
       activityVersion = 0,
       place = AssignmentPlace.home,
       difficultyMode = DifficultyMode.fixed,
       difficulty = null,
       difficultyLocked = false,
       overrides = const AssignmentOverrides();

  final AssignmentKind kind;

  /// What to do, for the guardian (kind off-screen task).
  final BiText taskText;

  final String activityId;
  final int activityVersion;

  /// Linked goal; for a child without goals the skill alone (D19).
  final String? goalId;
  final String? skillId;
  final AssignmentPlace place;
  final int frequencyPerWeek;

  /// ISO weekdays 1 (Monday) – 7; empty = any day.
  final List<int> days;

  /// `fixed` (MVP default) or `recommend`: W07 then shows difficulty
  /// suggestions the specialist may apply (FR-AS-05, FR-AI-01, BK-089).
  /// `auto_within_bounds` is not offered **[Assumption – pending D6]**.
  final DifficultyMode difficultyMode;

  /// Starting difficulty label (e.g. `D1`) (FR-AS-05).
  final String? difficulty;
  final bool difficultyLocked;
  final AssignmentOverrides overrides;
  final ParentGuidance guidance;

  bool get isTask => kind == AssignmentKind.offscreenTask;

  bool get isHome =>
      place == AssignmentPlace.home || place == AssignmentPlace.both;

  /// The same draft with another difficulty (a recommendation the
  /// specialist applies in W06).
  AssignmentDraft withDifficulty(String? value) => AssignmentDraft(
    activityId: activityId,
    activityVersion: activityVersion,
    place: place,
    frequencyPerWeek: frequencyPerWeek,
    goalId: goalId,
    skillId: skillId,
    days: days,
    difficultyMode: difficultyMode,
    difficulty: value,
    difficultyLocked: difficultyLocked,
    overrides: overrides,
    guidance: guidance,
    kind: kind,
    taskText: taskText,
  );
}

/// One assignment as W04 lists it (FR-AS-10).
@immutable
class PlanAssignment {
  const PlanAssignment({
    required this.id,
    required this.activityId,
    required this.activityVersion,
    required this.title,
    required this.engineId,
    required this.place,
    required this.frequencyPerWeek,
    required this.status,
    this.goalId,
    this.skillId,
    this.days = const [],
    this.difficultyMode = DifficultyMode.fixed,
    this.difficulty,
    this.difficultyLocked = false,
    this.overrides = const AssignmentOverrides(),
    this.guidance = const ParentGuidance(),
    this.newerVersion,
    this.homeDoneThisWeek = 0,
    this.kind = AssignmentKind.activity,
    this.taskText = const BiText(),
  });

  final AssignmentKind kind;

  /// What to do (kind off-screen task, FR-AS-09).
  final BiText taskText;

  final String id;
  final String activityId;
  final int activityVersion;
  final BiText title;
  final String engineId;
  final String? goalId;
  final String? skillId;
  final AssignmentPlace place;
  final int frequencyPerWeek;
  final List<int> days;
  final DifficultyMode difficultyMode;
  final String? difficulty;
  final bool difficultyLocked;
  final AssignmentOverrides overrides;
  final ParentGuidance guidance;
  final AssignmentStatus status;

  /// A newer published version exists (FR-LIB-11).
  final int? newerVersion;

  /// Home sessions done this week (FR-MON-05, "2 of 3").
  final int homeDoneThisWeek;

  bool get isHome =>
      place == AssignmentPlace.home || place == AssignmentPlace.both;

  bool get isOpen =>
      status == AssignmentStatus.active || status == AssignmentStatus.paused;

  bool get isTask => kind == AssignmentKind.offscreenTask;

  AssignmentDraft toDraft() => isTask
      ? AssignmentDraft.offscreenTask(
          taskText: taskText,
          frequencyPerWeek: frequencyPerWeek,
          goalId: goalId,
          skillId: skillId,
          days: days,
          guidance: guidance,
        )
      : AssignmentDraft(
          activityId: activityId,
          activityVersion: activityVersion,
          goalId: goalId,
          skillId: skillId,
          place: place,
          frequencyPerWeek: frequencyPerWeek,
          days: days,
          difficultyMode: difficultyMode,
          difficulty: difficulty,
          difficultyLocked: difficultyLocked,
          overrides: overrides,
          guidance: guidance,
        );
}

/// One row of an assignment's history (FR-AS-07: who and when).
@immutable
class AssignmentHistoryEntry {
  const AssignmentHistoryEntry({
    required this.change,
    required this.byName,
    required this.at,
  });

  /// `created`, `edited`, `paused`, `resumed`, `replaced`, `ended`,
  /// `difficulty_locked`, `difficulty_unlocked` (assignment_history).
  final String change;
  final String byName;
  final DateTime at;
}

/// What a child's device receives at its next sync (FR-SY-05): the open
/// assignments of the place it plays in, with their current settings.
@immutable
class DeviceAssignment {
  const DeviceAssignment({
    required this.assignmentId,
    required this.activityId,
    required this.activityVersion,
    required this.difficulty,
    required this.difficultyLocked,
    required this.frequencyPerWeek,
  });

  final String assignmentId;
  final String activityId;
  final int activityVersion;
  final String? difficulty;
  final bool difficultyLocked;
  final int frequencyPerWeek;
}

// --- W01 specialist home (BK-073) -------------------------------------------

/// Per-child figures of W01 and W02 (FR-MON-01).
@immutable
class ChildMonitor {
  const ChildMonitor({
    required this.childId,
    required this.childName,
    required this.homeDoneThisWeek,
    required this.homePlannedThisWeek,
    required this.readyItems,
    this.lastHomeActivityAt,
    this.lastSyncAt,
  });

  final String childId;
  final String childName;
  final DateTime? lastHomeActivityAt;
  final DateTime? lastSyncAt;
  final int homeDoneThisWeek;
  final int homePlannedThisWeek;

  /// Items of this child in the ready-for-review list.
  final int readyItems;
}

/// Kinds of the ready-for-review list (FR-MON-10).
enum ReviewItemKind { criteriaMet, newHomeResults, unsynced }

/// One item of W01's "ready for review" list.
@immutable
class ReviewItem {
  const ReviewItem({
    required this.kind,
    required this.childId,
    required this.childName,
    this.goalId,
    this.skillId,
    this.count = 0,
    this.since,
    this.lastSevenDays = false,
  });

  final ReviewItemKind kind;
  final String childId;
  final String childName;
  final String? goalId;
  final String? skillId;

  /// New home sessions since the last review.
  final int count;

  /// Last sync (unsynced) or first new result (new results).
  final DateTime? since;

  /// New results counted over the last 7 days instead of since the last
  /// review mark (center setting, D78).
  final bool lastSevenDays;

  String get key => '${kind.name}_${childId}_${goalId ?? ''}';
}

/// W01 content.
@immutable
class SpecialistHome {
  const SpecialistHome({required this.children, required this.items});

  final List<ChildMonitor> children;
  final List<ReviewItem> items;
}

/// A "mark reviewed" record (FR-MON-11).
@immutable
class ReviewMark {
  const ReviewMark({required this.reviewerName, required this.at, this.note});

  final String reviewerName;
  final DateTime at;
  final String? note;
}

// --- W03 clinical records (BK-049) ------------------------------------------

/// An assessment record: a specialist entry only; the app never runs an
/// assessment (FR-CP-05, D19).
@immutable
class AssessmentRecord {
  const AssessmentRecord({
    required this.id,
    required this.assessedOn,
    required this.type,
    required this.authorName,
    required this.createdAt,
    this.summary,
  });

  final String id;
  final DateTime assessedOn;

  /// Free text (e.g. the name of the tool the center used).
  final String type;
  final String? summary;
  final String authorName;
  final DateTime createdAt;
}

/// A clinical observation (`source = specialist_observation`).
@immutable
class ClinicalObservation {
  const ClinicalObservation({
    required this.id,
    required this.observedOn,
    required this.context,
    required this.visibility,
    required this.body,
    required this.authorName,
    this.skillId,
    this.released = false,
  });

  final String id;
  final DateTime observedOn;
  final ObservationContext context;
  final ObservationVisibility visibility;
  final String? skillId;
  final String body;
  final String authorName;

  /// Released to guardians and not revoked.
  final bool released;
}

/// Kinds of staff-only suggestions (FR-CP-07). Wording is non-diagnostic
/// and reviewed against the banned-terms list [Assumption – pending D6].
enum SuggestionKind {
  criteriaMet('criteria_met'),
  manyAssisted('many_assisted'),
  noHomeActivity('no_home_activity');

  const SuggestionKind(this.wire);
  final String wire;

  static SuggestionKind? fromWire(Object? v) {
    for (final k in values) {
      if (k.wire == v) return k;
    }
    return null;
  }
}

/// A staff-only hint derived from play (D19).
@immutable
class StaffSuggestion {
  const StaffSuggestion({
    required this.id,
    required this.kind,
    required this.computedAt,
    this.skillId,
    this.goalId,
    this.days,
  });

  final String id;
  final SuggestionKind kind;
  final String? skillId;
  final String? goalId;

  /// Days without home activity (noHomeActivity).
  final int? days;
  final DateTime computedAt;
}

// --- Releases to guardians (BK-074, D26) ------------------------------------

/// What can be released (releases.kind).
enum ReleaseKind {
  skillSummary('skill_summary'),
  observation('observation'),
  goalProgress('goal_progress'),
  recommendation('recommendation');

  const ReleaseKind(this.wire);
  final String wire;

  static ReleaseKind fromWire(Object? v) =>
      values.firstWhere((k) => k.wire == v, orElse: () => recommendation);
}

/// A frozen parent-facing snapshot (FR-PA-05).
@immutable
class ReleaseInfo {
  const ReleaseInfo({
    required this.id,
    required this.kind,
    required this.text,
    required this.releasedByName,
    required this.releasedAt,
    this.skillId,
    this.goalId,
    this.observationId,
    this.revokedAt,
  });

  final String id;
  final ReleaseKind kind;
  final BiText text;
  final String? skillId;
  final String? goalId;
  final String? observationId;
  final String releasedByName;
  final DateTime releasedAt;
  final DateTime? revokedAt;

  bool get active => revokedAt == null;
}

/// Input of "release to parents".
@immutable
class ReleaseDraft {
  const ReleaseDraft({
    required this.kind,
    required this.text,
    this.skillId,
    this.goalId,
    this.observationId,
  });

  final ReleaseKind kind;
  final BiText text;
  final String? skillId;
  final String? goalId;
  final String? observationId;
}

// --- W10 content review (BK-062) --------------------------------------------

/// Sections of the review checklist (docs/18 §4). H applies to
/// AI-generated content.
enum ChecklistSection { a, b, c, d, e, f, g, h }

/// Result of one checklist section.
enum ChecklistResult { pass, fail, notApplicable }

/// Why a version cannot be approved or published (FR-LIB-10).
enum PublishBlocker { tts, assetNotes }

/// One activity version in W10 with its review state.
@immutable
class ContentVersion {
  const ContentVersion({
    required this.activity,
    this.approvedByName,
    this.approvedAt,
    this.publishedAt,
    this.builderFiles,
    this.authorId,
  });

  final LibraryActivity activity;

  /// The user who built it with the activity builder (BK-092), when known.
  /// That user never approves it (docs/18 §2 "Author ≠ clinical approver").
  final String? authorId;

  /// A version made with the activity builder (BK-092): its content files
  /// (path relative to `content/` → JSON text), for the W10 preview.
  final Map<String, String>? builderFiles;
  final String? approvedByName;
  final DateTime? approvedAt;
  final DateTime? publishedAt;

  ReviewStatus get status => activity.reviewStatus;

  List<PublishBlocker> get blockers => [
    if (activity.hasTts) PublishBlocker.tts,
    if (!activity.assetNotesComplete) PublishBlocker.assetNotes,
  ];
}

/// One row of the review history (content_reviews).
@immutable
class ContentReviewEntry {
  const ContentReviewEntry({
    required this.from,
    required this.to,
    required this.actorName,
    required this.at,
    this.comment,
  });

  final ReviewStatus from;
  final ReviewStatus to;
  final String actorName;
  final DateTime at;
  final String? comment;
}
