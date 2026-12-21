part of 'supabase_backend.dart';

// Specialist work on Supabase (BK-049, BK-062, BK-068 – BK-070, BK-073,
// BK-074). Writes go to tables protected by RLS or to the RPCs of
// 20261219400001_specialist_work.sql and 20261206090800_rpc.sql; audit
// rows come from the database triggers (NFR-SEC-09).
//
// [Unverified] Not run against a live project yet (no project until D7).
// The SQL behind it is covered by backend/supabase/tests/sql/40.

mixin _SupabaseSpecialist {
  SupabaseClient get _db;
  String get _uid;
  StaffUser? get _staffUser;
  Future<T> _call<T>(Future<T> Function() body);
  Future<Map<String, String>> _names(Iterable<String> ids);

  /// Data of the last audited admin read per child (D32, D41).
  final Map<String, Map<String, dynamic>> _adminClinical = {};

  static List<Map<String, dynamic>> _list(Object? data) =>
      (data as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

  static DateTime? _at(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;

  Future<bool> _assigned(String childId) async {
    final rows = _list(
      await _db
          .from('case_assignments')
          .select('id')
          .eq('child_id', childId)
          .eq('specialist_user_id', _uid)
          .isFilter('ended_at', null),
    );
    return rows.isNotEmpty;
  }

  /// Rows of [table] for [childId]: direct read for an assigned specialist,
  /// else the data of the audited admin read ([key] of its result).
  Future<List<Map<String, dynamic>>> _clinical(
    String childId,
    String table,
    String key,
    String order,
  ) async {
    if (await _assigned(childId)) {
      return _list(
        await _db.from(table).select().eq('child_id', childId).order(order),
      );
    }
    final data = _adminClinical[childId];
    if (data == null) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    return _list(data[key]);
  }

  // --- W01 -----------------------------------------------------------------

  Future<SpecialistHome> specialistHome() => _call(() async {
    final data =
        await _db.rpc<dynamic>('specialist_home') as Map<String, dynamic>;
    ReviewItemKind kind(Object? v) => switch (v) {
      'criteria_met' => ReviewItemKind.criteriaMet,
      'new_home_results' => ReviewItemKind.newHomeResults,
      _ => ReviewItemKind.unsynced,
    };
    return SpecialistHome(
      children: [
        for (final c in _list(data['children']))
          ChildMonitor(
            childId: c['childId'] as String,
            childName: c['displayName'] as String? ?? '',
            lastHomeActivityAt: _at(c['lastHomeActivityAt']),
            lastSyncAt: _at(c['lastSyncAt']),
            homeDoneThisWeek: (c['homeDoneThisWeek'] as num).toInt(),
            homePlannedThisWeek: (c['homePlannedThisWeek'] as num).toInt(),
            readyItems: (c['readyItems'] as num).toInt(),
          ),
      ],
      items: [
        for (final i in _list(data['items']))
          ReviewItem(
            kind: kind(i['kind']),
            childId: i['childId'] as String,
            childName: i['displayName'] as String? ?? '',
            goalId: i['goalId'] as String?,
            skillId: i['skillId'] as String?,
            count: (i['count'] as num?)?.toInt() ?? 0,
            since: _at(i['since']),
            lastSevenDays: i['window'] == 'last_7_days',
          ),
      ],
    );
  });

  Future<void> markReviewed(String childId, {String? note}) => _call(
    () => _db.rpc<dynamic>(
      'mark_child_reviewed',
      params: {'p_child': childId, 'p_note': note},
    ),
  );

  Future<List<ReviewMark>> reviewMarks(String childId) => _call(() async {
    final rows = await _clinical(
      childId,
      'review_marks',
      'reviewMarks',
      'created_at',
    );
    final names = await _names({
      for (final r in rows) r['reviewer_id'] as String,
    });
    return [
      for (final r in rows.reversed)
        ReviewMark(
          reviewerName: names[r['reviewer_id']] ?? '',
          at: _at(r['created_at'])!,
          note: r['note'] as String?,
        ),
    ];
  });

  // --- W04 -----------------------------------------------------------------

  PlanGoal _goal(Map<String, dynamic> g) => PlanGoal(
    id: g['id'] as String,
    skillId: g['skill_id'] as String,
    targetLevel: g['target_level_label'] as String?,
    clinicalText: g['clinical_text'] as String? ?? '',
    parentText: BiText.fromJson(g['parent_text']),
    criteria: MasteryCriteria.fromJson(g['mastery_criteria']),
    status: GoalStatus.fromWire(g['status']),
  );

  PlanAssignment _assignment(
    Map<String, dynamic> a,
    Map<String, LibraryActivity> lib,
    Map<String, int> latest,
    Map<String, int> doneThisWeek,
  ) {
    final id = a['activity_id'] as String? ?? '';
    final version = (a['activity_version'] as num?)?.toInt() ?? 0;
    final l = lib['$id@$version'];
    final newest = latest[id];
    final overrides = a['overrides'] as Map<String, dynamic>? ?? const {};
    if (a['kind'] == AssignmentKind.offscreenTask.wire) {
      final task = BiText.fromJson(a['task_text']);
      return PlanAssignment(
        id: a['id'] as String,
        kind: AssignmentKind.offscreenTask,
        taskText: task,
        activityId: '',
        activityVersion: 0,
        title: task,
        engineId: '',
        goalId: a['goal_id'] as String?,
        skillId: a['skill_id'] as String?,
        place: AssignmentPlace.fromWire(a['place']),
        frequencyPerWeek: (a['frequency_per_week'] as num?)?.toInt() ?? 1,
        days: [
          for (final d in (a['days'] as List?) ?? const []) (d as num).toInt(),
        ],
        guidance: ParentGuidance.fromJson(a['parent_guidance']),
        status: AssignmentStatus.fromWire(a['status']),
        homeDoneThisWeek: doneThisWeek[a['id']] ?? 0,
      );
    }
    return PlanAssignment(
      id: a['id'] as String,
      activityId: id,
      activityVersion: version,
      title: l?.title ?? BiText(ar: id, en: id),
      engineId: l?.engineId ?? '',
      goalId: a['goal_id'] as String?,
      skillId: a['skill_id'] as String? ?? l?.primarySkill,
      place: AssignmentPlace.fromWire(a['place']),
      frequencyPerWeek: (a['frequency_per_week'] as num?)?.toInt() ?? 1,
      days: [
        for (final d in (a['days'] as List?) ?? const []) (d as num).toInt(),
      ],
      difficultyMode: DifficultyMode.fromWire(a['difficulty_mode']),
      difficulty: (a['difficulty_bounds'] as Map?)?['start'] as String?,
      difficultyLocked: a['difficulty_locked'] as bool? ?? false,
      overrides: AssignmentOverrides.fromJson(overrides),
      guidance: ParentGuidance.fromJson(a['parent_guidance']),
      status: AssignmentStatus.fromWire(a['status']),
      newerVersion: newest != null && newest > version ? newest : null,
      homeDoneThisWeek: doneThisWeek[a['id']] ?? 0,
    );
  }

  Future<List<PlanAssignment>> _assignmentsOf(
    String childId,
    List<Map<String, dynamic>> rows,
  ) async {
    final lib = {for (final a in await _library(true)) a.key: a};
    final latest = <String, int>{};
    for (final a in lib.values) {
      if (a.reviewStatus == ReviewStatus.published &&
          a.version > (latest[a.activityId] ?? 0)) {
        latest[a.activityId] = a.version;
      }
    }
    final now = DateTime.now().toUtc();
    final weekStart = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final sessions = _list(
      await _db
          .from('play_sessions')
          .select('assignment_id, started_device_at, server_received_at')
          .eq('child_id', childId)
          .eq('context', 'home')
          .gte('server_received_at', weekStart.toIso8601String()),
    );
    final done = <String, int>{};
    for (final s in sessions) {
      final id = s['assignment_id'] as String?;
      if (id != null) done[id] = (done[id] ?? 0) + 1;
    }
    return [for (final a in rows) _assignment(a, lib, latest, done)];
  }

  Future<ChildPlan?> childPlan(String childId) => _call(() async {
    List<Map<String, dynamic>> plans;
    List<Map<String, dynamic>> goals;
    List<Map<String, dynamic>> assignments;
    List<Map<String, dynamic>> versions;
    if (await _assigned(childId)) {
      plans = _list(
        await _db
            .from('plans')
            .select()
            .eq('child_id', childId)
            .neq('status', 'closed')
            .order('created_at', ascending: false)
            .limit(1),
      );
      if (plans.isEmpty) return null;
      final planId = plans.first['id'] as String;
      goals = _list(
        await _db
            .from('goals')
            .select()
            .eq('plan_id', planId)
            .order('created_at'),
      );
      assignments = _list(
        await _db
            .from('assignments')
            .select()
            .eq('child_id', childId)
            .order('order_index')
            .order('created_at'),
      );
      versions = _list(
        await _db
            .from('plan_versions')
            .select('version_no, reason, author_id, created_at')
            .eq('plan_id', planId)
            .order('version_no', ascending: false),
      );
    } else {
      final data = _adminClinical[childId];
      if (data == null) {
        throw const BackendException(BackendErrorKind.notAllowed);
      }
      plans = _list(data['plans'])
          .where((p) => p['status'] != 'closed')
          .toList();
      if (plans.isEmpty) return null;
      final planId = plans.last['id'];
      goals = _list(data['goals'])
          .where((g) => g['plan_id'] == planId)
          .toList();
      assignments = _list(data['assignments']);
      versions = _list(data['planVersions'])
          .where((v) => v['plan_id'] == planId)
          .toList()
          .reversed
          .toList();
    }
    final plan = plans.first;
    final names = await _names({
      for (final v in versions) v['author_id'] as String,
    });
    final fp = await _db
        .from('free_practice_settings')
        .select('enabled, allowed_domains')
        .eq('child_id', childId)
        .maybeSingle();
    return ChildPlan(
      planId: plan['id'] as String,
      childId: childId,
      status: PlanStatus.fromWire(plan['status']),
      reviewDate: _at(plan['review_date']),
      rowVersion: (plan['row_version'] as num).toInt(),
      versionNo: (plan['current_version_no'] as num).toInt(),
      goals: [for (final g in goals) _goal(g)],
      assignments: await _assignmentsOf(childId, assignments),
      versions: [
        for (final v in versions)
          PlanVersionInfo(
            versionNo: (v['version_no'] as num).toInt(),
            authorName: names[v['author_id']] ?? '',
            createdAt: _at(v['created_at'])!,
            reason: v['reason'] as String? ?? '',
          ),
      ],
      freePractice: fp == null
          ? const FreePractice()
          : FreePractice(
              enabled: fp['enabled'] as bool? ?? false,
              domains: {
                for (final d in (fp['allowed_domains'] as List?) ?? const [])
                  d as String,
              },
            ),
    );
  });

  Future<ChildPlan> createPlan(String childId) => _call(() async {
    final child = await _db
        .from('children')
        .select('center_id')
        .eq('id', childId)
        .single();
    await _db.from('plans').insert({
      'center_id': child['center_id'],
      'child_id': childId,
      'status': 'draft',
      'created_by': _uid,
    });
    return (await childPlan(childId))!;
  });

  Future<ChildPlan> savePlan(
    String childId, {
    required int expectedRowVersion,
    required String reason,
    required List<GoalDraft> goals,
    PlanStatus? status,
    DateTime? reviewDate,
  }) => _call(() async {
    final plan = await childPlan(childId);
    if (plan == null) throw const BackendException(BackendErrorKind.notFound);
    try {
      await _db.rpc<dynamic>(
        'save_plan_with_goals',
        params: {
          'p_plan': plan.planId,
          'p_expected_row_version': expectedRowVersion,
          'p_reason': reason,
          'p_status': status?.wire,
          'p_review_date': reviewDate?.toIso8601String().substring(0, 10),
          'p_goals': [
            for (final g in goals)
              {
                'id': ?g.id,
                'skillId': g.skillId,
                'targetLevel': g.targetLevel,
                'clinicalText': g.clinicalText,
                'parentText': g.parentText.toJson(),
                'criteria': g.criteriaNotSet ? null : g.criteria?.toJson(),
                'status': g.status.wire,
              },
          ],
        },
      );
    } on PostgrestException catch (e) {
      if (e.code == '40001') {
        throw const BackendException(BackendErrorKind.conflict);
      }
      rethrow;
    }
    return (await childPlan(childId))!;
  });

  Future<PlanVersionSnapshot> planVersion(String childId, int versionNo) =>
      _call(() async {
        final plan = await childPlan(childId);
        if (plan == null) {
          throw const BackendException(BackendErrorKind.notFound);
        }
        final row = await _db
            .from('plan_versions')
            .select()
            .eq('plan_id', plan.planId)
            .eq('version_no', versionNo)
            .single();
        final snap = row['snapshot'] as Map<String, dynamic>;
        final p = snap['plan'] as Map<String, dynamic>;
        final names = await _names({row['author_id'] as String});
        return PlanVersionSnapshot(
          info: PlanVersionInfo(
            versionNo: versionNo,
            authorName: names[row['author_id']] ?? '',
            createdAt: _at(row['created_at'])!,
            reason: row['reason'] as String? ?? '',
          ),
          status: PlanStatus.fromWire(p['status']),
          reviewDate: _at(p['review_date']),
          goals: [for (final g in _list(snap['goals'])) _goal(g)],
          assignments: await _assignmentsOf(
            childId,
            _list(snap['assignments']),
          ),
        );
      });

  Future<List<String>> goalSkillIds() => _call(() async {
    final rows = _list(
      await _db.from('skills').select('id').eq('status', 'active').order('id'),
    );
    return [for (final r in rows) r['id'] as String];
  });

  // --- W05 -----------------------------------------------------------------

  Future<List<LibraryActivity>> _library(bool all) async {
    var query = _db
        .from('activity_versions')
        .select(
          'activity_id, version, engine_id, domain_code, developmental_level_id, '
          'difficulty_label, locales, suitable_for_home, config, review_status, '
          'ai_generated, activity_version_skills(skill_id, role), '
          'activity_version_locales(locale, texts, has_tts, instruction_audio_id)',
        );
    if (!all) query = query.eq('review_status', 'published');
    final rows = _list(await query.order('activity_id').order('version'));
    return [
      for (final r in rows)
        () {
          final skills = _list(r['activity_version_skills']);
          final locales = _list(r['activity_version_locales']);
          final config = r['config'] as Map<String, dynamic>? ?? const {};
          String title(String l) {
            final t = locales
                .where((x) => x['locale'] == l)
                .map((x) => (x['texts'] as Map?)?['title'])
                .firstOrNull;
            return t is String ? t : '';
          }

          return LibraryActivity(
            activityId: r['activity_id'] as String,
            version: (r['version'] as num).toInt(),
            engineId: r['engine_id'] as String,
            domain: r['domain_code'] as String,
            primarySkill:
                skills
                        .where((s) => s['role'] == 'primary')
                        .map((s) => s['skill_id'])
                        .firstOrNull
                    as String? ??
                '',
            secondarySkills: [
              for (final s in skills)
                if (s['role'] == 'secondary') s['skill_id'] as String,
            ],
            level: r['developmental_level_id'] as String?,
            difficulty: r['difficulty_label'] as String?,
            title: BiText(ar: title('ar'), en: title('en')),
            locales: {
              for (final l in (r['locales'] as List?) ?? const [])
                ContentLocale.fromWire(l),
            },
            reviewStatus: ReviewStatus.fromWire(r['review_status']),
            suitableForHome: r['suitable_for_home'] as bool? ?? true,
            questionCount: (config['questionCount'] as num?)?.toInt(),
            distractorCount: (config['distractorCount'] as num?)?.toInt(),
            hintLevels: [
              for (final h
                  in ((config['hints'] as Map?)?['levels'] as List?) ??
                      const [])
                (h as num).toInt(),
            ],
            timeLimitSeconds: (config['timeLimit'] as num?)?.toInt(),
            aiGenerated: r['ai_generated'] as bool? ?? false,
            hasTts: locales.any((l) => l['has_tts'] == true),
          );
        }(),
    ];
  }

  Future<List<LibraryActivity>> library({bool includeUnpublished = false}) =>
      _call(() async {
        final all = await _library(includeUnpublished);
        if (includeUnpublished) return all;
        final latest = <String, LibraryActivity>{};
        for (final a in all) {
          final b = latest[a.activityId];
          if (b == null || a.version > b.version) latest[a.activityId] = a;
        }
        return latest.values.toList();
      });

  // --- W06 -----------------------------------------------------------------

  Map<String, Object?> _assignmentRow(AssignmentDraft d) => d.isTask
      ? {
          // Off-screen task (FR-AS-09): no activity, the text for the
          // guardian in task_text (docs/11 §9).
          'goal_id': d.goalId,
          'skill_id': d.skillId,
          'activity_id': null,
          'activity_version': null,
          'task_text': d.taskText.toJson(),
          'place': AssignmentPlace.home.wire,
          'frequency_per_week': d.frequencyPerWeek,
          'days': d.days.isEmpty ? null : d.days,
          'parent_guidance': d.guidance.isEmpty ? null : d.guidance.toJson(),
        }
      : {
          'goal_id': d.goalId,
          'skill_id': d.skillId,
          'activity_id': d.activityId,
          'activity_version': d.activityVersion,
          'place': d.place.wire,
          'frequency_per_week': d.frequencyPerWeek,
          'days': d.days.isEmpty ? null : d.days,
          'difficulty_mode': d.difficultyMode.wire,
          'difficulty_bounds': d.difficulty == null
              ? null
              : {'start': d.difficulty},
          'difficulty_locked': d.difficultyLocked,
          'overrides': d.overrides.toJson(),
          'parent_guidance': d.guidance.isEmpty ? null : d.guidance.toJson(),
        };

  Future<PlanAssignment> _assignmentById(String childId, String id) async {
    final row = await _db.from('assignments').select().eq('id', id).single();
    return (await _assignmentsOf(childId, [row])).single;
  }

  Future<PlanAssignment> assignActivity(
    String childId,
    AssignmentDraft draft,
  ) => _call(() async {
    final plan = await childPlan(childId) ?? await createPlan(childId);
    final child = await _db
        .from('children')
        .select('center_id')
        .eq('id', childId)
        .single();
    final row = await _db
        .from('assignments')
        .insert({
          ..._assignmentRow(draft),
          'center_id': child['center_id'],
          'child_id': childId,
          'plan_id': plan.planId,
          'kind': draft.kind.wire,
          'created_by': _uid,
        })
        .select('id')
        .single();
    return _assignmentById(childId, row['id'] as String);
  });

  Future<PlanAssignment> updateAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  ) => _call(() async {
    await _db
        .from('assignments')
        .update(_assignmentRow(draft))
        .eq('id', assignmentId)
        .eq('child_id', childId);
    return _assignmentById(childId, assignmentId);
  });

  Future<void> setAssignmentStatus(
    String childId,
    String assignmentId,
    AssignmentStatus status,
  ) => _call(() async {
    await _db
        .from('assignments')
        .update({'status': status.wire})
        .eq('id', assignmentId)
        .eq('child_id', childId);
  });

  Future<PlanAssignment> replaceAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  ) => _call(() async {
    final next = await assignActivity(childId, draft);
    await _db
        .from('assignments')
        .update({'status': 'replaced', 'replaced_by': next.id})
        .eq('id', assignmentId)
        .eq('child_id', childId);
    return next;
  });

  Future<List<AssignmentHistoryEntry>> assignmentHistory(
    String childId,
    String assignmentId,
  ) => _call(() async {
    final rows = _list(
      await _db
          .from('assignment_history')
          .select('change, changed_by, changed_at')
          .eq('assignment_id', assignmentId)
          .order('changed_at'),
    );
    final names = await _names({
      for (final r in rows)
        if (r['changed_by'] != null) r['changed_by'] as String,
    });
    return [
      for (final r in rows)
        AssignmentHistoryEntry(
          change: r['change'] as String,
          byName: names[r['changed_by']] ?? '',
          at: _at(r['changed_at'])!,
        ),
    ];
  });

  Future<void> setFreePractice(String childId, FreePractice value) => _call(
    () => _db
        .from('free_practice_settings')
        .update({
          'enabled': value.enabled,
          'allowed_domains': value.domains.toList(),
        })
        .eq('child_id', childId),
  );

  // --- W03 clinical tabs ---------------------------------------------------

  Future<String> _centerOf(String childId) async =>
      (await _db
              .from('children')
              .select('center_id')
              .eq('id', childId)
              .single())['center_id']
          as String;

  Future<List<AssessmentRecord>> assessments(String childId) => _call(() async {
    final rows = await _clinical(
      childId,
      'assessment_records',
      'assessments',
      'assessed_on',
    );
    final names = await _names({
      for (final r in rows) r['author_id'] as String,
    });
    return [
      for (final r in rows)
        AssessmentRecord(
          id: r['id'] as String,
          assessedOn: _at(r['assessed_on'])!,
          type: r['assessment_type'] as String,
          summary: r['summary'] as String?,
          authorName: names[r['author_id']] ?? '',
          createdAt: _at(r['created_at'])!,
        ),
    ];
  });

  Future<AssessmentRecord> addAssessment(
    String childId, {
    required DateTime assessedOn,
    required String type,
    String? summary,
  }) => _call(() async {
    final row = await _db
        .from('assessment_records')
        .insert({
          'center_id': await _centerOf(childId),
          'child_id': childId,
          'assessed_on': assessedOn.toIso8601String().substring(0, 10),
          'assessment_type': type.trim(),
          'summary': summary?.trim(),
          'author_id': _uid,
        })
        .select()
        .single();
    return AssessmentRecord(
      id: row['id'] as String,
      assessedOn: _at(row['assessed_on'])!,
      type: row['assessment_type'] as String,
      summary: row['summary'] as String?,
      authorName: _staffUser?.displayName ?? '',
      createdAt: _at(row['created_at'])!,
    );
  });

  ClinicalObservation _observation(
    Map<String, dynamic> r,
    Map<String, String> names,
    Set<String> released,
  ) => ClinicalObservation(
    id: r['id'] as String,
    observedOn: _at(r['observed_on'])!,
    context: ObservationContext.fromWire(r['context']),
    visibility: r['visibility'] == 'releasable'
        ? ObservationVisibility.releasable
        : ObservationVisibility.private,
    skillId: r['skill_id'] as String?,
    body: r['body'] as String,
    authorName: names[r['author_id']] ?? '',
    released: released.contains(r['id']),
  );

  Future<List<ClinicalObservation>> observations(String childId) =>
      _call(() async {
        final rows = (await _clinical(
          childId,
          'observations',
          'observations',
          'observed_on',
        )).where((r) => r['removed_at'] == null).toList();
        final names = await _names({
          for (final r in rows) r['author_id'] as String,
        });
        final released = {
          for (final r in await releases(childId))
            if (r.active && r.observationId != null) r.observationId!,
        };
        return [for (final r in rows) _observation(r, names, released)];
      });

  Future<ClinicalObservation> addObservation(
    String childId, {
    required DateTime observedOn,
    required ObservationContext context,
    required ObservationVisibility visibility,
    required String body,
    String? skillId,
  }) => _call(() async {
    final row = await _db
        .from('observations')
        .insert({
          'center_id': await _centerOf(childId),
          'child_id': childId,
          'skill_id': skillId,
          'context': context.wire,
          'visibility': visibility.wire,
          'observed_on': observedOn.toIso8601String().substring(0, 10),
          'body': body.trim(),
          'author_id': _uid,
        })
        .select()
        .single();
    return _observation(row, {_uid: _staffUser?.displayName ?? ''}, const {});
  });

  Future<void> setObservationVisibility(
    String childId,
    String observationId,
    ObservationVisibility visibility,
  ) => _call(
    () => _db
        .from('observations')
        .update({'visibility': visibility.wire})
        .eq('id', observationId)
        .eq('child_id', childId),
  );

  Future<List<StaffSuggestion>> suggestions(String childId) => _call(() async {
    final rows = await _clinical(
      childId,
      'staff_suggestions',
      'staffSuggestions',
      'computed_at',
    );
    return [
      for (final r in rows)
        if (r['dismissed_at'] == null &&
            SuggestionKind.fromWire(r['kind']) != null)
          StaffSuggestion(
            id: r['id'] as String,
            kind: SuggestionKind.fromWire(r['kind'])!,
            skillId: r['skill_id'] as String?,
            goalId: r['goal_id'] as String?,
            computedAt: _at(r['computed_at'])!,
          ),
    ];
  });

  Future<void> dismissSuggestion(String childId, String suggestionId) => _call(
    () => _db
        .from('staff_suggestions')
        .update({
          'dismissed_at': DateTime.now().toUtc().toIso8601String(),
          'dismissed_by': _uid,
        })
        .eq('id', suggestionId)
        .eq('child_id', childId),
  );

  // --- releases ------------------------------------------------------------

  Future<List<ReleaseInfo>> releases(String childId) => _call(() async {
    final rows = await _clinical(
      childId,
      'releases',
      'releases',
      'released_at',
    );
    final names = await _names({
      for (final r in rows) r['released_by'] as String,
    });
    return [
      for (final r in rows.reversed)
        ReleaseInfo(
          id: r['id'] as String,
          kind: ReleaseKind.fromWire(r['kind']),
          text: BiText.fromJson(r['content']),
          skillId: r['skill_id'] as String?,
          goalId: r['goal_id'] as String?,
          observationId: r['observation_id'] as String?,
          releasedByName: names[r['released_by']] ?? '',
          releasedAt: _at(r['released_at'])!,
          revokedAt: _at(r['revoked_at']),
        ),
    ];
  });

  Future<ReleaseInfo> release(String childId, ReleaseDraft draft) =>
      _call(() async {
        var text = draft.text;
        if (draft.kind == ReleaseKind.observation && text.isEmpty) {
          final o = await _db
              .from('observations')
              .select('body')
              .eq('id', draft.observationId!)
              .single();
          text = BiText(ar: o['body'] as String, en: o['body'] as String);
        }
        final row = await _db
            .from('releases')
            .insert({
              'center_id': await _centerOf(childId),
              'child_id': childId,
              'kind': draft.kind.wire,
              'skill_id': draft.skillId,
              'goal_id': draft.goalId,
              'observation_id': draft.observationId,
              'content': text.toJson(),
              'released_by': _uid,
            })
            .select()
            .single();
        return ReleaseInfo(
          id: row['id'] as String,
          kind: draft.kind,
          text: text,
          skillId: draft.skillId,
          goalId: draft.goalId,
          observationId: draft.observationId,
          releasedByName: _staffUser?.displayName ?? '',
          releasedAt: _at(row['released_at'])!,
        );
      });

  Future<void> revokeRelease(String childId, String releaseId) => _call(
    () => _db
        .from('releases')
        .update({'revoked_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', releaseId)
        .eq('child_id', childId),
  );

  // --- W10 -----------------------------------------------------------------

  Future<List<ContentVersion>> contentVersions() => _call(() async {
    final lib = await _library(true);
    final rows = _list(
      await _db
          .from('activity_versions')
          .select(
            'activity_id, version, approved_by, approved_at, published_at, '
            'authored_by_ref, config, activity_version_locales(locale, texts)',
          ),
    );
    final names = await _names({
      for (final r in rows)
        if (r['approved_by'] != null) r['approved_by'] as String,
    });
    final meta = {
      for (final r in rows) '${r['activity_id']}@${r['version']}': r,
    };
    const json = JsonEncoder.withIndent('  ');
    // Builder versions (BK-092) carry their files for the W10 preview.
    Map<String, String>? files(Map<String, dynamic>? r) {
      if (r == null ||
          !('${r['authored_by_ref'] ?? ''}').startsWith('builder:')) {
        return null;
      }
      final id = r['activity_id'] as String;
      return {
        'shared/activities/$id.json': json.convert(r['config']),
        for (final l in _list(r['activity_version_locales']))
          '${l['locale']}/activities/$id.json': json.convert(l['texts']),
      };
    }

    return [
      for (final a in lib)
        ContentVersion(
          activity: a,
          approvedByName: names[meta[a.key]?['approved_by']],
          approvedAt: _at(meta[a.key]?['approved_at']),
          publishedAt: _at(meta[a.key]?['published_at']),
          builderFiles: files(meta[a.key]),
          authorId: switch ('${meta[a.key]?['authored_by_ref'] ?? ''}') {
            final ref when ref.startsWith('builder:') => ref.substring(8),
            _ => null,
          },
        ),
    ];
  });

  Future<List<ContentReviewEntry>> contentHistory(
    String activityId,
    int version,
  ) => _call(() async {
    final rows = _list(
      await _db
          .from('content_reviews')
          .select('from_status, to_status, actor_id, comment, created_at')
          .eq('activity_id', activityId)
          .eq('version', version)
          .order('created_at'),
    );
    final names = await _names({
      for (final r in rows)
        if (r['actor_id'] != null) r['actor_id'] as String,
    });
    return [
      for (final r in rows)
        ContentReviewEntry(
          from: ReviewStatus.fromWire(r['from_status']),
          to: ReviewStatus.fromWire(r['to_status']),
          actorName: names[r['actor_id']] ?? '',
          at: _at(r['created_at'])!,
          comment: r['comment'] as String?,
        ),
    ];
  });

  Future<void> reviewContent(
    String activityId,
    int version,
    ReviewStatus to, {
    String? comment,
    Map<ChecklistSection, ChecklistResult> checklist = const {},
  }) => _call(() async {
    if (to == ReviewStatus.approved || to == ReviewStatus.published) {
      final current = (await _library(true))
          .where((a) => a.activityId == activityId && a.version == version)
          .firstOrNull;
      if (current != null && (current.hasTts || !current.assetNotesComplete)) {
        throw const BackendException(BackendErrorKind.publishBlocked);
      }
    }
    await _db.rpc<dynamic>(
      'review_activity',
      params: {
        'p_activity': activityId,
        'p_version': version,
        'p_to': to.wire,
        'p_comment': comment,
        'p_checklist': {
          for (final e in checklist.entries)
            e.key.name.toUpperCase(): e.value.name,
        },
      },
    );
  });
}
