part of 'supabase_backend.dart';

// W07 results on Supabase (BK-072). Reads the BK-071 RPCs
// (child_skill_results, goal_criteria_status) and, under RLS for assigned
// specialists, skill_summaries, plan_versions, assignment_history,
// play_sessions, parent_reports, home_feedback and trial_facts. Nothing is written.
//
// [Unverified] Not run against a live project yet (no project until D7).
// The SQL is covered by backend/supabase/tests/sql/50, 51 and 70.

mixin _SupabaseResults on _SupabaseSpecialist {
  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  static DateTime _endOf(DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).add(const Duration(days: 1));

  Future<ChildResults> childResults(
    String childId, {
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  }) => _call(() async {
    final rows = _SupabaseSpecialist._list(
      await _db.rpc<dynamic>(
        'child_skill_results',
        params: {
          'p_child': childId,
          'p_from': _day(from),
          'p_to': _day(to),
          'p_context': context?.wire,
        },
      ),
    );
    final skills = [
      for (final r in rows)
        SkillResultRow(
          skillId: r['skill_id'] as String,
          role: SkillRole.fromWire(r['skill_role']),
          context: PlayContext.fromWire(r['context']),
          source: ResultSource.fromWire(r['source']),
          freePractice: r['is_free_practice'] as bool? ?? false,
          daysPractised: _int(r['days_practised']),
          trials: _int(r['trials']),
          correctIndependent: _int(r['correct_independent']),
          correctAssisted: _int(r['correct_assisted']),
          incorrect: _int(r['incorrect']),
          hints: _int(r['hints']),
          activitiesCompleted: _int(r['activities_completed']),
          activitiesStoppedEarly: _int(r['activities_stopped_early']),
        ),
    ];

    // Weekly trend from the daily summaries (primary, game, no free practice).
    var summaries = _db
        .from('skill_summaries')
        .select(
          'day, skill_id, context, trials, correct_independent, correct_assisted',
        )
        .eq('child_id', childId)
        .eq('skill_role', 'primary')
        .eq('source', 'game')
        .eq('is_free_practice', false)
        .gte('day', _day(from))
        .lte('day', _day(to));
    if (context != null) summaries = summaries.eq('context', context.wire);
    final acc = <String, List<int>>{};
    for (final s in _SupabaseSpecialist._list(await summaries)) {
      final week = weekStartOf(DateTime.parse(s['day'] as String));
      final key = '${week.toIso8601String()}|${s['skill_id']}|${s['context']}';
      final v = acc.putIfAbsent(key, () => [0, 0, 0]);
      v[0] += _int(s['trials']);
      v[1] += _int(s['correct_independent']);
      v[2] += _int(s['correct_assisted']);
    }
    final trend = [
      for (final e in acc.entries)
        TrendPoint(
          weekStart: DateTime.parse(e.key.split('|')[0]),
          skillId: e.key.split('|')[1],
          context: PlayContext.fromWire(e.key.split('|')[2]),
          trials: e.value[0],
          correctIndependent: e.value[1],
          correctAssisted: e.value[2],
        ),
    ]..sort((a, b) => a.weekStart.compareTo(b.weekStart));

    // Markers: plan versions and difficulty changes (FR-RA-07).
    final start = DateTime.utc(from.year, from.month, from.day);
    final end = _endOf(to);
    final versions = _SupabaseSpecialist._list(
      await _db
          .from('plan_versions')
          .select('version_no, created_at')
          .eq('child_id', childId)
          .gte('created_at', start.toIso8601String())
          .lt('created_at', end.toIso8601String()),
    );
    final history = _SupabaseSpecialist._list(
      await _db
          .from('assignment_history')
          .select('assignment_id, change, changed_at, before, after')
          .eq('child_id', childId)
          .gte('changed_at', start.toIso8601String())
          .lt('changed_at', end.toIso8601String()),
    );
    bool difficultyChanged(Map<String, dynamic> h) {
      final change = h['change'];
      if (change == 'difficulty_locked' || change == 'difficulty_unlocked') {
        return true;
      }
      if (change != 'edited') return false;
      final b = h['before'] as Map<String, dynamic>? ?? const {};
      final a = h['after'] as Map<String, dynamic>? ?? const {};
      return '${b['difficulty_mode']}${b['difficulty_bounds']}' !=
          '${a['difficulty_mode']}${a['difficulty_bounds']}';
    }

    final markers = [
      for (final v in versions)
        TimelineMarker(
          kind: MarkerKind.planVersion,
          at: _SupabaseSpecialist._at(v['created_at'])!,
          versionNo: _int(v['version_no']),
        ),
      for (final h in history)
        if (difficultyChanged(h))
          TimelineMarker(
            kind: MarkerKind.difficultyChange,
            at: _SupabaseSpecialist._at(h['changed_at'])!,
            activityId:
                (h['after'] as Map<String, dynamic>?)?['activity_id']
                    as String?,
          ),
    ]..sort((a, b) => a.at.compareTo(b.at));

    // Goals with criteria status and the assignments feeding them (FR-MON-03).
    final plan = await childPlan(childId);
    final status = {
      for (final g in _SupabaseSpecialist._list(
        await _db.rpc<dynamic>(
          'goal_criteria_status',
          params: {'p_child': childId, 'p_as_of': _day(to)},
        ),
      ))
        g['goal_id'] as String: g,
    };
    final assignments = plan?.assignments ?? const <PlanAssignment>[];
    final goals = [
      for (final g in plan?.goals ?? const <PlanGoal>[])
        if (g.status != GoalStatus.closed)
          GoalProgress(
            goal: g,
            criteriaSet: status[g.id]?['criteria_state'] == 'set',
            met: status[g.id]?['met'] as bool?,
            trials: (status[g.id]?['trials'] as num?)?.toInt(),
            independentPct: (status[g.id]?['independent_pct'] as num?)?.toInt(),
            assignments: [
              for (final a in assignments)
                if (a.goalId == g.id) a,
            ],
          ),
    ];

    // Home adherence per assignment and week (FR-MON-05).
    final home = [
      for (final a in assignments)
        if (a.status == AssignmentStatus.active &&
            a.place != AssignmentPlace.center)
          a,
    ];
    final adherence = <HomeAdherence>[];
    if (home.isNotEmpty) {
      final firstWeek = weekStartOf(from);
      final sessions = _SupabaseSpecialist._list(
        await _db
            .from('play_sessions')
            .select(
              'assignment_id, started_device_at, server_received_at, completed',
            )
            .eq('child_id', childId)
            .eq('context', 'home')
            .eq('is_free_practice', false)
            .gte('server_received_at', firstWeek.toIso8601String()),
      );
      final reports = _SupabaseSpecialist._list(
        await _db
            .from('parent_reports')
            .select('assignment_id, reported_for_date, outcome')
            .eq('child_id', childId)
            .eq('outcome', 'done')
            .gte('reported_for_date', _day(firstWeek))
            .lte('reported_for_date', _day(to)),
      );
      final feedback = _SupabaseSpecialist._list(
        await _db
            .from('home_feedback')
            .select('assignment_id, for_date, answers')
            .eq('child_id', childId)
            .gte('for_date', _day(from))
            .lte('for_date', _day(to))
            .order('for_date', ascending: false),
      );
      for (final a in home) {
        final weeks = <AdherenceWeek>[];
        for (
          var w = firstWeek;
          !w.isAfter(to);
          w = w.add(const Duration(days: 7))
        ) {
          final end = w.add(const Duration(days: 7));
          bool inWeek(DateTime? t) =>
              t != null && !t.isBefore(w) && t.isBefore(end);
          weeks.add(
            AdherenceWeek(
              weekStart: w,
              planned: a.frequencyPerWeek,
              doneGame: sessions
                  .where(
                    (s) =>
                        s['assignment_id'] == a.id &&
                        s['completed'] == true &&
                        inWeek(
                          _SupabaseSpecialist._at(
                            s['started_device_at'] ?? s['server_received_at'],
                          ),
                        ),
                  )
                  .length,
              doneParentReport: reports
                  .where(
                    (r) =>
                        r['assignment_id'] == a.id &&
                        inWeek(
                          DateTime.tryParse(
                            '${r['reported_for_date']}T00:00:00Z',
                          ),
                        ),
                  )
                  .length,
            ),
          );
        }
        adherence.add(
          HomeAdherence(
            assignment: a,
            weeks: weeks,
            feedback: [
              for (final f in feedback)
                if (f['assignment_id'] == a.id)
                  if (HomeFeedbackAnswer.parseAll(f['answers']) case final said
                      when said.isNotEmpty)
                    ParentFeedback(
                      day: DateTime.parse('${f['for_date']}'),
                      answers: said,
                    ),
            ],
          ),
        );
      }
    }

    return ChildResults(
      from: from,
      to: to,
      skills: skills,
      trend: trend,
      markers: markers,
      goals: goals,
      adherence: adherence,
    );
  });

  Future<List<ResultSession>> resultSessions(
    String childId, {
    required String skillId,
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  }) => _call(() async {
    var query = _db
        .from('trial_facts')
        .select(
          'session_id, outcome, independent, assisted, adult_assisted, hints_used, context, is_free_practice, device_time',
        )
        .eq('child_id', childId)
        .eq('primary_skill_id', skillId)
        .gte(
          'device_time',
          DateTime.utc(from.year, from.month, from.day).toIso8601String(),
        )
        .lt('device_time', _endOf(to).toIso8601String());
    if (context != null) query = query.eq('context', context.wire);
    final trials = _SupabaseSpecialist._list(await query);
    if (trials.isEmpty) return const <ResultSession>[];
    final bySession = <String, List<Map<String, dynamic>>>{};
    for (final t in trials) {
      (bySession[t['session_id'] as String] ??= []).add(t);
    }
    final sessions = {
      for (final s in _SupabaseSpecialist._list(
        await _db
            .from('play_sessions')
            .select(
              'id, activity_id, activity_version, context, is_free_practice, started_device_at, server_received_at, completed',
            )
            .inFilter('id', bySession.keys.toList()),
      ))
        s['id'] as String: s,
    };
    final lib = {for (final a in await _library(true)) a.key: a};
    bool independent(Map<String, dynamic> t) =>
        t['outcome'] == 'correct' &&
        (t['independent'] as bool? ??
            !((t['assisted'] as bool? ?? false) ||
                (t['adult_assisted'] as bool? ?? false) ||
                _int(t['hints_used']) > 0)) &&
        t['adult_assisted'] != true;
    final list = <ResultSession>[];
    for (final e in bySession.entries) {
      final s = sessions[e.key];
      final id = s?['activity_id'] as String? ?? '';
      final version = _int(s?['activity_version']);
      final ind = e.value.where(independent).length;
      final correct = e.value.where((t) => t['outcome'] == 'correct').length;
      list.add(
        ResultSession(
          id: e.key,
          activityId: id,
          activityVersion: version,
          title: lib['$id@$version']?.title ?? const BiText(),
          context: PlayContext.fromWire(e.value.first['context']),
          freePractice: e.value.first['is_free_practice'] as bool? ?? false,
          startedAt:
              _SupabaseSpecialist._at(
                s?['started_device_at'] ?? s?['server_received_at'],
              ) ??
              _SupabaseSpecialist._at(e.value.first['device_time'])!,
          completed: s?['completed'] as bool?,
          trials: e.value.length,
          correctIndependent: ind,
          correctAssisted: correct - ind,
          adultAssisted: e.value
              .where(
                (t) => t['outcome'] == 'correct' && t['adult_assisted'] == true,
              )
              .length,
        ),
      );
    }
    list.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list;
  });

  Future<List<TrialDetail>> sessionTrials(
    String childId,
    String sessionId,
  ) => _call(() async {
    final rows = _SupabaseSpecialist._list(
      await _db
          .from('trial_facts')
          .select(
            'outcome, attempts, hints_used, response_ms_first, response_ms_final, independent, assisted, adult_assisted, error_type, device_time',
          )
          .eq('child_id', childId)
          .eq('session_id', sessionId)
          .order('device_time'),
    );
    return [
      for (var i = 0; i < rows.length; i++)
        TrialDetail(
          index: i + 1,
          outcome: TrialOutcome.fromWire(rows[i]['outcome']),
          attempts: (rows[i]['attempts'] as num?)?.toInt(),
          hints: _int(rows[i]['hints_used']),
          responseMs:
              ((rows[i]['response_ms_final'] ?? rows[i]['response_ms_first'])
                      as num?)
                  ?.toInt(),
          independent:
              rows[i]['outcome'] == 'correct' &&
              rows[i]['adult_assisted'] != true &&
              (rows[i]['independent'] as bool? ??
                  !((rows[i]['assisted'] as bool? ?? false) ||
                      _int(rows[i]['hints_used']) > 0)),
          assisted:
              rows[i]['assisted'] == true || rows[i]['adult_assisted'] == true,
          adultAssisted: rows[i]['adult_assisted'] == true,
          errorType: rows[i]['error_type'] as String?,
        ),
    ];
  });
}
