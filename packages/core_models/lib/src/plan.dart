import 'enums.dart';
import 'ids.dart';
import 'internal/json.dart';
import 'localized_text.dart';

/// A child's plan: table `plans` (docs/11 9.1, 11.5). At most one `active`
/// plan per child (enforced by the database).
final class Plan {
  /// Creates a validated plan.
  Plan({
    required String id,
    required String centerId,
    required String childId,
    this.status = PlanStatus.draft,
    DateTime? reviewDate,
    this.currentVersionNo = 0,
    this.rowVersion = 1,
    required String createdBy,
    required DateTime createdAt,
    String? updatedBy,
    required DateTime updatedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       childId = requireUuid(childId, _m, 'child_id'),
       reviewDate = optionalDateOnly(reviewDate),
       createdBy = requireUuid(createdBy, _m, 'created_by'),
       createdAt = utc(createdAt),
       updatedBy = optionalUuid(updatedBy, _m, 'updated_by'),
       updatedAt = utc(updatedAt) {
    check(currentVersionNo >= 0, _m, 'current_version_no', 'must be >= 0');
    check(rowVersion >= 1, _m, 'row_version', 'must be at least 1');
  }

  /// Parses a `plans` row.
  factory Plan.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Plan(
      id: r.string('id'),
      centerId: r.string('center_id'),
      childId: r.string('child_id'),
      status: r.field(
        'status',
        (v) => v == null ? PlanStatus.draft : PlanStatus.fromWire(v),
      ),
      reviewDate: r.optDate('review_date'),
      currentVersionNo: r.optInt('current_version_no', defaultValue: 0)!,
      rowVersion: r.optInt('row_version', defaultValue: 1)!,
      createdBy: r.string('created_by'),
      createdAt: r.dateTime('created_at'),
      updatedBy: r.optString('updated_by'),
      updatedAt: r.dateTime('updated_at'),
    );
  }

  static const _m = 'Plan';

  /// Plan ID.
  final String id;

  /// Tenant.
  final String centerId;

  /// The child.
  final String childId;

  /// Draft, active or closed.
  final PlanStatus status;

  /// Next review date (calendar date, UTC midnight).
  final DateTime? reviewDate;

  /// Number of the latest `plan_versions` snapshot.
  final int currentVersionNo;

  /// Optimistic-lock version (FR-PL-07).
  final int rowVersion;

  /// Specialist who created the plan.
  final String createdBy;

  /// Creation time (UTC).
  final DateTime createdAt;

  /// Last editor.
  final String? updatedBy;

  /// Last change (UTC).
  final DateTime updatedAt;

  /// Copy with changed non-nullable fields.
  Plan copyWith({
    PlanStatus? status,
    int? currentVersionNo,
    int? rowVersion,
    DateTime? updatedAt,
  }) => Plan(
    id: id,
    centerId: centerId,
    childId: childId,
    status: status ?? this.status,
    reviewDate: reviewDate,
    currentVersionNo: currentVersionNo ?? this.currentVersionNo,
    rowVersion: rowVersion ?? this.rowVersion,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedBy: updatedBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'child_id': childId,
    'status': status.wire,
    'review_date': reviewDate == null ? null : formatDate(reviewDate!),
    'current_version_no': currentVersionNo,
    'row_version': rowVersion,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    'updated_by': updatedBy,
    'updated_at': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Plan &&
      other.id == id &&
      other.centerId == centerId &&
      other.childId == childId &&
      other.status == status &&
      other.reviewDate == reviewDate &&
      other.currentVersionNo == currentVersionNo &&
      other.rowVersion == rowVersion &&
      other.createdBy == createdBy &&
      other.createdAt == createdAt &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    childId,
    status,
    reviewDate,
    currentVersionNo,
    rowVersion,
    createdBy,
    createdAt,
    updatedBy,
    updatedAt,
  );

  @override
  String toString() => 'Plan(id: $id, ${status.wire})';
}

/// A goal in a plan, for one skill: table `goals` (docs/11 9.2, 11.5).
///
/// [masteryCriteria] has no default and is set by the specialist (FR-PL-03,
/// [Assumption – pending D6]). [toString] never prints [clinicalText].
final class Goal {
  /// Creates a validated goal.
  Goal({
    required String id,
    required String centerId,
    required String planId,
    required String childId,
    required this.skillId,
    this.targetLevelId,
    this.clinicalText,
    this.parentText,
    Map<String, Object?>? masteryCriteria,
    this.criteriaState = GoalCriteriaState.notSet,
    this.status = GoalStatus.active,
    required String createdBy,
    required DateTime createdAt,
    String? updatedBy,
    required DateTime updatedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       planId = requireUuid(planId, _m, 'plan_id'),
       childId = requireUuid(childId, _m, 'child_id'),
       masteryCriteria = masteryCriteria == null
           ? null
           : freezeObject(masteryCriteria, _m, 'mastery_criteria'),
       createdBy = requireUuid(createdBy, _m, 'created_by'),
       createdAt = utc(createdAt),
       updatedBy = optionalUuid(updatedBy, _m, 'updated_by'),
       updatedAt = utc(updatedAt);

  /// Parses a `goals` row.
  factory Goal.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Goal(
      id: r.string('id'),
      centerId: r.string('center_id'),
      planId: r.string('plan_id'),
      childId: r.string('child_id'),
      skillId: r.field('skill_id', (v) => SkillId(asText(v))),
      targetLevelId: r.optString('target_level_id'),
      clinicalText: r.optString('clinical_text'),
      parentText: r.field(
        'parent_text',
        (v) => v == null ? null : LocalizedText.fromJson(v),
      ),
      masteryCriteria: r.optObject('mastery_criteria'),
      criteriaState: r.field(
        'criteria_state',
        (v) => v == null
            ? GoalCriteriaState.notSet
            : GoalCriteriaState.fromWire(v),
      ),
      status: r.field(
        'status',
        (v) => v == null ? GoalStatus.active : GoalStatus.fromWire(v),
      ),
      createdBy: r.string('created_by'),
      createdAt: r.dateTime('created_at'),
      updatedBy: r.optString('updated_by'),
      updatedAt: r.dateTime('updated_at'),
    );
  }

  static const _m = 'Goal';

  /// Goal ID.
  final String id;

  /// Tenant.
  final String centerId;

  /// Plan.
  final String planId;

  /// The child.
  final String childId;

  /// The one skill of this goal (FR-PL-02).
  final SkillId skillId;

  /// Target developmental level, e.g. `COG.MEM:L2`.
  final String? targetLevelId;

  /// Staff-only clinical text. Never log it.
  final String? clinicalText;

  /// Parent-facing text per locale (FR-PL-08).
  final LocalizedText? parentText;

  /// Mastery criteria set by the specialist (JSON, unmodifiable).
  final Map<String, Object?>? masteryCriteria;

  /// Whether criteria are set.
  final GoalCriteriaState criteriaState;

  /// Goal status.
  final GoalStatus status;

  /// Specialist who created the goal.
  final String createdBy;

  /// Creation time (UTC).
  final DateTime createdAt;

  /// Last editor.
  final String? updatedBy;

  /// Last change (UTC).
  final DateTime updatedAt;

  /// Copy with changed non-nullable fields.
  Goal copyWith({
    GoalCriteriaState? criteriaState,
    GoalStatus? status,
    DateTime? updatedAt,
  }) => Goal(
    id: id,
    centerId: centerId,
    planId: planId,
    childId: childId,
    skillId: skillId,
    targetLevelId: targetLevelId,
    clinicalText: clinicalText,
    parentText: parentText,
    masteryCriteria: masteryCriteria,
    criteriaState: criteriaState ?? this.criteriaState,
    status: status ?? this.status,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedBy: updatedBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'plan_id': planId,
    'child_id': childId,
    'skill_id': skillId.value,
    'target_level_id': targetLevelId,
    'clinical_text': clinicalText,
    'parent_text': parentText?.toJson(),
    'mastery_criteria': masteryCriteria,
    'criteria_state': criteriaState.wire,
    'status': status.wire,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    'updated_by': updatedBy,
    'updated_at': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Goal &&
      other.id == id &&
      other.centerId == centerId &&
      other.planId == planId &&
      other.childId == childId &&
      other.skillId == skillId &&
      other.targetLevelId == targetLevelId &&
      other.clinicalText == clinicalText &&
      other.parentText == parentText &&
      jsonEquals(other.masteryCriteria, masteryCriteria) &&
      other.criteriaState == criteriaState &&
      other.status == status &&
      other.createdBy == createdBy &&
      other.createdAt == createdAt &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    planId,
    childId,
    skillId,
    targetLevelId,
    clinicalText,
    parentText,
    jsonHash(masteryCriteria),
    criteriaState,
    status,
    createdBy,
    createdAt,
    updatedBy,
    updatedAt,
  );

  @override
  String toString() => 'Goal(id: $id, $skillId, ${status.wire})';
}

/// An activity or off-screen task given to a child: table `assignments`
/// (docs/11 9.3, 11.5).
///
/// Invariants from the DDL: a goal or a skill is set (D19, child without
/// goals); `activity` needs [activityId] and [activityVersion];
/// `offscreen_task` needs [taskText].
final class Assignment {
  /// Creates a validated assignment.
  Assignment({
    required String id,
    required String centerId,
    required String childId,
    required String planId,
    String? goalId,
    this.skillId,
    this.kind = AssignmentKind.activity,
    this.activityId,
    this.activityVersion,
    this.taskText,
    required this.place,
    this.frequencyPerWeek,
    List<int>? days,
    this.orderIndex = 0,
    Map<String, Object?> overrides = const {},
    this.difficultyMode = DifficultyMode.fixed,
    Map<String, Object?>? difficultyBounds,
    this.difficultyLocked = false,
    String? lockedBy,
    this.parentGuidance,
    this.status = AssignmentStatus.active,
    String? replacedBy,
    this.rowVersion = 1,
    required String createdBy,
    required DateTime createdAt,
    String? updatedBy,
    required DateTime updatedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       childId = requireUuid(childId, _m, 'child_id'),
       planId = requireUuid(planId, _m, 'plan_id'),
       goalId = optionalUuid(goalId, _m, 'goal_id'),
       days = days == null ? null : List<int>.unmodifiable(days),
       overrides = freezeObject(overrides, _m, 'overrides'),
       difficultyBounds = difficultyBounds == null
           ? null
           : freezeObject(difficultyBounds, _m, 'difficulty_bounds'),
       lockedBy = optionalUuid(lockedBy, _m, 'locked_by'),
       replacedBy = optionalUuid(replacedBy, _m, 'replaced_by'),
       createdBy = requireUuid(createdBy, _m, 'created_by'),
       createdAt = utc(createdAt),
       updatedBy = optionalUuid(updatedBy, _m, 'updated_by'),
       updatedAt = utc(updatedAt) {
    check(
      this.goalId != null || skillId != null,
      _m,
      'skill_id',
      'goal_id or skill_id is required',
    );
    switch (kind) {
      case AssignmentKind.activity:
        check(
          activityId != null && activityVersion != null,
          _m,
          'activity_id',
          'an activity assignment needs activity_id and activity_version',
        );
      case AssignmentKind.offscreenTask:
        check(
          taskText != null,
          _m,
          'task_text',
          'an off-screen task needs task_text',
        );
    }
    final v = activityVersion;
    if (v != null) check(v > 0, _m, 'activity_version', 'must be positive');
    final f = frequencyPerWeek;
    if (f != null) {
      check(f >= 1 && f <= 14, _m, 'frequency_per_week', 'must be 1–14');
    }
    for (final d in this.days ?? const <int>[]) {
      check(d >= 1 && d <= 7, _m, 'days', 'ISO weekday must be 1–7');
    }
    check(rowVersion >= 1, _m, 'row_version', 'must be at least 1');
  }

  /// Parses an `assignments` row.
  factory Assignment.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Assignment(
      id: r.string('id'),
      centerId: r.string('center_id'),
      childId: r.string('child_id'),
      planId: r.string('plan_id'),
      goalId: r.optString('goal_id'),
      skillId: r.field(
        'skill_id',
        (v) => v == null ? null : SkillId(asText(v)),
      ),
      kind: r.field(
        'kind',
        (v) => v == null ? AssignmentKind.activity : AssignmentKind.fromWire(v),
      ),
      activityId: r.field(
        'activity_id',
        (v) => v == null ? null : ActivityId(asText(v)),
      ),
      activityVersion: r.optInt('activity_version'),
      taskText: r.field(
        'task_text',
        (v) => v == null ? null : LocalizedText.fromJson(v),
      ),
      place: r.field('place', AssignmentPlace.fromWire),
      frequencyPerWeek: r.optInt('frequency_per_week'),
      days: r.optIntList('days'),
      orderIndex: r.optInt('order_index', defaultValue: 0)!,
      overrides: r.optObject('overrides') ?? const {},
      difficultyMode: r.field(
        'difficulty_mode',
        (v) => v == null ? DifficultyMode.fixed : DifficultyMode.fromWire(v),
      ),
      difficultyBounds: r.optObject('difficulty_bounds'),
      difficultyLocked: r.boolean('difficulty_locked', defaultValue: false),
      lockedBy: r.optString('locked_by'),
      parentGuidance: r.field(
        'parent_guidance',
        (v) => v == null ? null : LocalizedText.fromJson(v),
      ),
      status: r.field(
        'status',
        (v) =>
            v == null ? AssignmentStatus.active : AssignmentStatus.fromWire(v),
      ),
      replacedBy: r.optString('replaced_by'),
      rowVersion: r.optInt('row_version', defaultValue: 1)!,
      createdBy: r.string('created_by'),
      createdAt: r.dateTime('created_at'),
      updatedBy: r.optString('updated_by'),
      updatedAt: r.dateTime('updated_at'),
    );
  }

  static const _m = 'Assignment';

  /// Assignment ID.
  final String id;

  /// Tenant.
  final String centerId;

  /// The child.
  final String childId;

  /// Plan.
  final String planId;

  /// Goal, if any.
  final String? goalId;

  /// Skill, required when there is no goal (D19).
  final SkillId? skillId;

  /// Activity or off-screen task.
  final AssignmentKind kind;

  /// Activity, for `activity` assignments.
  final ActivityId? activityId;

  /// Activity version, for `activity` assignments.
  final int? activityVersion;

  /// Task text per locale, for `offscreen_task` assignments.
  final LocalizedText? taskText;

  /// Center, home or both.
  final AssignmentPlace place;

  /// Times per week (1–14).
  final int? frequencyPerWeek;

  /// ISO weekdays 1–7.
  final List<int>? days;

  /// Order in the child's list.
  final int orderIndex;

  /// Per-child overrides within the activity's bounds (JSON, unmodifiable).
  final Map<String, Object?> overrides;

  /// Difficulty adaptation mode.
  final DifficultyMode difficultyMode;

  /// Difficulty bounds (JSON, unmodifiable).
  final Map<String, Object?>? difficultyBounds;

  /// Whether the specialist locked the difficulty.
  final bool difficultyLocked;

  /// Specialist who locked the difficulty.
  final String? lockedBy;

  /// Guidance for the parent per locale (FR-AS-06). [Assumption] plain text
  /// per locale.
  final LocalizedText? parentGuidance;

  /// Assignment status.
  final AssignmentStatus status;

  /// Replacement assignment.
  final String? replacedBy;

  /// Optimistic-lock version.
  final int rowVersion;

  /// Who assigned.
  final String createdBy;

  /// When assigned (UTC).
  final DateTime createdAt;

  /// Who changed it last.
  final String? updatedBy;

  /// When changed last (UTC).
  final DateTime updatedAt;

  /// Copy with changed non-nullable fields.
  Assignment copyWith({
    AssignmentPlace? place,
    int? orderIndex,
    Map<String, Object?>? overrides,
    DifficultyMode? difficultyMode,
    bool? difficultyLocked,
    AssignmentStatus? status,
    int? rowVersion,
    DateTime? updatedAt,
  }) => Assignment(
    id: id,
    centerId: centerId,
    childId: childId,
    planId: planId,
    goalId: goalId,
    skillId: skillId,
    kind: kind,
    activityId: activityId,
    activityVersion: activityVersion,
    taskText: taskText,
    place: place ?? this.place,
    frequencyPerWeek: frequencyPerWeek,
    days: days,
    orderIndex: orderIndex ?? this.orderIndex,
    overrides: overrides ?? this.overrides,
    difficultyMode: difficultyMode ?? this.difficultyMode,
    difficultyBounds: difficultyBounds,
    difficultyLocked: difficultyLocked ?? this.difficultyLocked,
    lockedBy: lockedBy,
    parentGuidance: parentGuidance,
    status: status ?? this.status,
    replacedBy: replacedBy,
    rowVersion: rowVersion ?? this.rowVersion,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedBy: updatedBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'child_id': childId,
    'plan_id': planId,
    'goal_id': goalId,
    'skill_id': skillId?.value,
    'kind': kind.wire,
    'activity_id': activityId?.value,
    'activity_version': activityVersion,
    'task_text': taskText?.toJson(),
    'place': place.wire,
    'frequency_per_week': frequencyPerWeek,
    'days': days,
    'order_index': orderIndex,
    'overrides': overrides,
    'difficulty_mode': difficultyMode.wire,
    'difficulty_bounds': difficultyBounds,
    'difficulty_locked': difficultyLocked,
    'locked_by': lockedBy,
    'parent_guidance': parentGuidance?.toJson(),
    'status': status.wire,
    'replaced_by': replacedBy,
    'row_version': rowVersion,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    'updated_by': updatedBy,
    'updated_at': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Assignment &&
      other.id == id &&
      other.centerId == centerId &&
      other.childId == childId &&
      other.planId == planId &&
      other.goalId == goalId &&
      other.skillId == skillId &&
      other.kind == kind &&
      other.activityId == activityId &&
      other.activityVersion == activityVersion &&
      other.taskText == taskText &&
      other.place == place &&
      other.frequencyPerWeek == frequencyPerWeek &&
      listEquals(other.days, days) &&
      other.orderIndex == orderIndex &&
      jsonEquals(other.overrides, overrides) &&
      other.difficultyMode == difficultyMode &&
      jsonEquals(other.difficultyBounds, difficultyBounds) &&
      other.difficultyLocked == difficultyLocked &&
      other.lockedBy == lockedBy &&
      other.parentGuidance == parentGuidance &&
      other.status == status &&
      other.replacedBy == replacedBy &&
      other.rowVersion == rowVersion &&
      other.createdBy == createdBy &&
      other.createdAt == createdAt &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    centerId,
    childId,
    planId,
    goalId,
    skillId,
    kind,
    activityId,
    activityVersion,
    taskText,
    place,
    frequencyPerWeek,
    days == null ? null : Object.hashAll(days!),
    orderIndex,
    jsonHash(overrides),
    difficultyMode,
    jsonHash(difficultyBounds),
    difficultyLocked,
    lockedBy,
    parentGuidance,
    status,
    replacedBy,
    rowVersion,
    createdBy,
    createdAt,
    updatedBy,
    updatedAt,
  ]);

  @override
  String toString() =>
      'Assignment(id: $id, ${kind.wire}, ${status.wire}'
      '${activityId == null ? '' : ', $activityId v$activityVersion'})';
}
