part of 'demo_backend.dart';

// W07 results of the demo backend (BK-072). Fictional, deterministic play
// data for Nour over the last eight weeks, built from the demo assignments
// the first time results are read. Same rules as the SQL of BK-071:
// assigned specialists only, independent and assisted apart, sources and
// contexts apart, no total across skills.

class _DemoSession {
  _DemoSession({
    required this.id,
    required this.childId,
    required this.assignmentId,
    required this.activityId,
    required this.activityVersion,
    required this.primarySkill,
    required this.secondarySkills,
    required this.context,
    required this.startedAt,
    required this.trials,
  });

  final String id;
  final String childId;
  final String? assignmentId;
  final String activityId;
  final int activityVersion;
  final String primarySkill;
  final List<String> secondarySkills;
  final PlayContext context;
  final DateTime startedAt;
  final List<TrialDetail> trials;

  /// Demo sessions are all completed.
  bool get completed => true;

  int get independent => trials
      .where((t) => t.outcome == TrialOutcome.correct && t.independent)
      .length;
  int get assisted => trials
      .where((t) => t.outcome == TrialOutcome.correct && !t.independent)
      .length;
}

class _DemoParentReport {
  _DemoParentReport(this.childId, this.assignmentId, this.day, this.done);

  final String childId;
  final String assignmentId;
  final DateTime day;
  final bool done;
}

mixin _DemoResults on _DemoSpecialist {
  final List<_DemoSession> _sessions = [];
  final List<_DemoParentReport> _parentReports = [];

  /// Ready answers of the parent (D82): child, assignment, day, answers.
  final List<(String, String, DateTime, Set<HomeFeedbackAnswer>)>
  _homeFeedback = [];
  final List<TimelineMarker> _difficultyMarkers = [];
  bool _resultsSeeded = false;

  void _seedResults() {
    if (_resultsSeeded) return;
    _resultsSeeded = true;
    const nour = DemoDashboardBackend.childNour;
    final now = _clock().toUtc();
    final thisWeek = weekStartOf(now);
    final random = Random(7);
    var n = 0;

    List<TrialDetail> trialsFor(
      int independent,
      int assisted,
      int total, {
      bool center = false,
    }) {
      final list = <TrialDetail>[];
      for (var i = 0; i < total; i++) {
        final kind = i < independent
            ? 0
            : i < independent + assisted
            ? 1
            : 2;
        list.add(
          TrialDetail(
            index: i + 1,
            outcome: kind == 2 ? TrialOutcome.incorrect : TrialOutcome.correct,
            attempts: kind == 0 ? 1 : 2,
            hints: kind == 1 ? 1 + random.nextInt(2) : 0,
            responseMs: 1400 + random.nextInt(2200) + (kind == 0 ? 0 : 900),
            independent: kind == 0,
            assisted: kind == 1,
            // In a center session the specialist helps with every other
            // assisted answer (S02, BK-078).
            adultAssisted: center && kind == 1 && i.isEven,
            errorType: kind == 2 ? 'wrong_choice' : null,
          ),
        );
      }
      // Mixed order, as in a real activity.
      list.shuffle(random);
      return [
        for (var i = 0; i < list.length; i++)
          TrialDetail(
            index: i + 1,
            outcome: list[i].outcome,
            attempts: list[i].attempts,
            hints: list[i].hints,
            responseMs: list[i].responseMs,
            independent: list[i].independent,
            assisted: list[i].assisted,
            adultAssisted: list[i].adultAssisted,
            errorType: list[i].errorType,
          ),
      ];
    }

    void add(
      _PlanAssignment a,
      DateTime at,
      PlayContext context,
      int independent,
      int assisted,
    ) {
      final lib = _version(a.draft.activityId, a.draft.activityVersion);
      _sessions.add(
        _DemoSession(
          id: 'ses-${++n}',
          childId: a.childId,
          assignmentId: a.id,
          activityId: a.draft.activityId,
          activityVersion: a.draft.activityVersion,
          primarySkill: lib?.primarySkill ?? a.draft.skillId ?? '',
          secondarySkills: lib?.secondarySkills ?? const [],
          context: context,
          startedAt: at,
          trials: trialsFor(
            independent,
            assisted,
            6,
            center: context == PlayContext.centerSession,
          ),
        ),
      );
    }

    final home = _planAssignments.where((a) => a.id == 'asg-nour-1');
    final center = _planAssignments.where((a) => a.id == 'asg-nour-2');
    // Weeks 8 … 1 before this one: home sessions per week and independent
    // answers rising slowly; center sessions twice a week.
    const homePerWeek = [2, 3, 1, 3, 2, 3, 3, 2];
    for (var w = 8; w >= 1; w--) {
      final monday = thisWeek.subtract(Duration(days: 7 * w));
      final step = 8 - w;
      for (final a in home) {
        for (var s = 0; s < homePerWeek[step]; s++) {
          add(
            a,
            monday.add(Duration(days: 2 * s, hours: 17)),
            PlayContext.home,
            (1 + step * 0.5).round().clamp(0, 6),
            2,
          );
        }
      }
      for (final a in center) {
        for (var s = 0; s < (w == 5 ? 1 : 2); s++) {
          add(
            a,
            monday.add(Duration(days: 1 + 2 * s, hours: 10)),
            PlayContext.centerSession,
            (step * 0.4).round().clamp(0, 6),
            3,
          );
        }
      }
    }
    // This week: the two home sessions W01 shows.
    for (final s in _homeSessions.where((s) => s.childId == nour)) {
      for (final a in home) {
        add(a, s.at, PlayContext.home, 5, 1);
      }
    }
    for (final w in [2, 3]) {
      _parentReports.add(
        _DemoParentReport(
          nour,
          'asg-nour-1',
          thisWeek.subtract(Duration(days: 7 * w - 4)),
          true,
        ),
      );
    }
    for (final (days, answers) in const [
      (24, {HomeFeedbackAnswer.tooDifficult, HomeFeedbackAnswer.neededHelp}),
      (17, {HomeFeedbackAnswer.tired}),
      (10, {HomeFeedbackAnswer.liked, HomeFeedbackAnswer.neededHelp}),
      (3, {HomeFeedbackAnswer.liked}),
    ]) {
      _homeFeedback.add((
        nour,
        'asg-nour-1',
        thisWeek.subtract(Duration(days: days)),
        answers,
      ));
    }
    _difficultyMarkers.add(
      TimelineMarker(
        kind: MarkerKind.difficultyChange,
        at: thisWeek.subtract(const Duration(days: 7 * 3 - 2)),
        activityId: 'ACT-ODD_SHAPE-0001',
      ),
    );
  }

  bool _inPeriod(DateTime at, DateTime from, DateTime to) {
    final day = DateTime.utc(at.year, at.month, at.day);
    return !day.isBefore(DateTime.utc(from.year, from.month, from.day)) &&
        !day.isAfter(DateTime.utc(to.year, to.month, to.day));
  }

  void _checkPeriod(DateTime from, DateTime to) {
    if (to.isBefore(from) || to.difference(from).inDays > 366) {
      throw const BackendException(BackendErrorKind.invalidInput, 'period');
    }
  }

  Future<ChildResults> childResults(
    String childId, {
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  }) async {
    await _delay();
    _assignedChild(childId);
    _checkPeriod(from, to);
    _seedResults();
    final sessions = [
      for (final s in _sessions)
        if (s.childId == childId &&
            _inPeriod(s.startedAt, from, to) &&
            (context == null || s.context == context))
          s,
    ];

    // Per skill (primary and every secondary apart), context and source.
    final rows = <String, _RowAcc>{};
    for (final s in sessions) {
      final skills = [
        (s.primarySkill, SkillRole.primary),
        for (final x in s.secondarySkills)
          if (x != s.primarySkill) (x, SkillRole.secondary),
      ];
      for (final (skill, role) in skills) {
        final acc = rows.putIfAbsent(
          '$skill|${role.name}|${s.context.name}|game',
          () => _RowAcc(skill, role, s.context, ResultSource.game),
        );
        acc.days.add(
          DateTime.utc(s.startedAt.year, s.startedAt.month, s.startedAt.day),
        );
        acc.trials += s.trials.length;
        acc.independent += s.independent;
        acc.assisted += s.assisted;
        acc.incorrect += s.trials
            .where((t) => t.outcome == TrialOutcome.incorrect)
            .length;
        acc.hints += s.trials.fold<int>(0, (sum, t) => sum + t.hints);
        if (s.completed) acc.completed++;
      }
    }
    if (context != PlayContext.centerSession) {
      for (final r in _parentReports) {
        if (r.childId != childId || !r.done || !_inPeriod(r.day, from, to)) {
          continue;
        }
        final a = _planAssignments.where((a) => a.id == r.assignmentId);
        if (a.isEmpty) continue;
        final skill =
            _version(
              a.first.draft.activityId,
              a.first.draft.activityVersion,
            )?.primarySkill ??
            '';
        final acc = rows.putIfAbsent(
          '$skill|primary|home|parent',
          () => _RowAcc(
            skill,
            SkillRole.primary,
            PlayContext.home,
            ResultSource.parentReport,
          ),
        );
        acc.days.add(r.day);
        acc.completed++;
      }
    }
    final skills = [for (final a in rows.values) a.row]
      ..sort((a, b) {
        final c = a.skillId.compareTo(b.skillId);
        if (c != 0) return c;
        final r = a.role.index.compareTo(b.role.index);
        if (r != 0) return r;
        final x = a.context.index.compareTo(b.context.index);
        return x != 0 ? x : a.source.index.compareTo(b.source.index);
      });

    // Weekly trend: primary skill, game, no free practice.
    final trendAcc = <String, List<int>>{};
    for (final s in sessions) {
      if (s.freePracticeFlag) continue;
      final key =
          '${weekStartOf(s.startedAt).toIso8601String()}|${s.primarySkill}|${s.context.name}';
      final v = trendAcc.putIfAbsent(key, () => [0, 0, 0]);
      v[0] += s.trials.length;
      v[1] += s.independent;
      v[2] += s.assisted;
    }
    final trend = [
      for (final e in trendAcc.entries)
        TrendPoint(
          weekStart: DateTime.parse(e.key.split('|')[0]),
          skillId: e.key.split('|')[1],
          context: PlayContext.values.byName(e.key.split('|')[2]),
          trials: e.value[0],
          correctIndependent: e.value[1],
          correctAssisted: e.value[2],
        ),
    ]..sort((a, b) => a.weekStart.compareTo(b.weekStart));

    final plan = _openPlan(childId);
    final markers = [
      for (final v in plan?.versions ?? const <_Version>[])
        if (_inPeriod(v.info.createdAt, from, to))
          TimelineMarker(
            kind: MarkerKind.planVersion,
            at: v.info.createdAt,
            versionNo: v.info.versionNo,
          ),
      for (final m in _difficultyMarkers)
        if (_inPeriod(m.at, from, to)) m,
    ]..sort((a, b) => a.at.compareTo(b.at));

    final assignments = _assignmentsOf(childId);
    final goals = [
      for (final g in plan?.goals ?? const <_Goal>[])
        if (g.status != GoalStatus.closed) _goalProgress(g, assignments),
    ];

    final adherence = <HomeAdherence>[];
    for (final a in assignments) {
      if (a.status != AssignmentStatus.active ||
          a.place == AssignmentPlace.center) {
        continue;
      }
      final weeks = <AdherenceWeek>[];
      for (
        var w = weekStartOf(from);
        !w.isAfter(to);
        w = w.add(const Duration(days: 7))
      ) {
        final end = w.add(const Duration(days: 7));
        bool inWeek(DateTime t) => !t.isBefore(w) && t.isBefore(end);
        weeks.add(
          AdherenceWeek(
            weekStart: w,
            planned: a.frequencyPerWeek,
            doneGame: _sessions
                .where(
                  (s) =>
                      s.assignmentId == a.id &&
                      s.context == PlayContext.home &&
                      s.completed &&
                      inWeek(s.startedAt),
                )
                .length,
            doneParentReport: _parentReports
                .where((r) => r.assignmentId == a.id && r.done && inWeek(r.day))
                .length,
          ),
        );
      }
      adherence.add(
        HomeAdherence(
          assignment: a,
          weeks: weeks,
          feedback: [
            for (final (child, assignment, day, answers)
                in _homeFeedback.reversed)
              if (child == childId &&
                  assignment == a.id &&
                  _inPeriod(day, from, to))
                ParentFeedback(day: day, answers: answers),
          ],
        ),
      );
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
  }

  /// Criteria of the W04 shape over the last sessions of the goal's skill
  /// (same rule as private.goal_criteria_eval) [Assumption – pending D6].
  GoalProgress _goalProgress(_Goal g, List<PlanAssignment> assignments) {
    final feeding = [
      for (final a in assignments)
        if (a.goalId == g.id) a,
    ];
    final c = g.criteria;
    if (c == null) {
      return GoalProgress(
        goal: g.view,
        criteriaSet: false,
        assignments: feeding,
      );
    }
    final recent = [
      for (final s in _sessions)
        if (s.primarySkill == g.skillId && c.contexts.contains(s.context)) s,
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final last = recent.take(c.sessions).toList();
    final trials = last.fold<int>(0, (sum, s) => sum + s.trials.length);
    final independent = last.fold<int>(0, (sum, s) => sum + s.independent);
    final bool met;
    switch (c.metric) {
      case CriteriaMetric.independentAccuracy:
        met =
            last.length == c.sessions &&
            last.every(
              (s) => 100 * s.independent >= c.threshold * s.trials.length,
            );
      case CriteriaMetric.accuracyWithHints:
        met =
            last.length == c.sessions &&
            last.every(
              (s) =>
                  100 * (s.independent + s.assisted) >=
                  c.threshold * s.trials.length,
            );
      case CriteriaMetric.completedSessions:
        met = last.where((s) => s.completed).length >= c.threshold;
    }
    return GoalProgress(
      goal: g.view,
      criteriaSet: true,
      met: met,
      trials: trials,
      independentPct: trials == 0 ? null : (100 * independent / trials).round(),
      assignments: feeding,
    );
  }

  Future<List<ResultSession>> resultSessions(
    String childId, {
    required String skillId,
    required DateTime from,
    required DateTime to,
    PlayContext? context,
  }) async {
    await _delay();
    _assignedChild(childId);
    _checkPeriod(from, to);
    _seedResults();
    final list = [
      for (final s in _sessions)
        if (s.childId == childId &&
            s.primarySkill == skillId &&
            _inPeriod(s.startedAt, from, to) &&
            (context == null || s.context == context))
          ResultSession(
            id: s.id,
            activityId: s.activityId,
            activityVersion: s.activityVersion,
            title:
                _version(s.activityId, s.activityVersion)?.title ??
                const BiText(),
            context: s.context,
            startedAt: s.startedAt,
            completed: s.completed,
            trials: s.trials.length,
            correctIndependent: s.independent,
            correctAssisted: s.assisted,
            adultAssisted: s.trials.where((t) => t.adultAssisted).length,
          ),
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list;
  }

  Future<List<TrialDetail>> sessionTrials(
    String childId,
    String sessionId,
  ) async {
    await _delay();
    _assignedChild(childId);
    _seedResults();
    final s = _sessions
        .where((s) => s.id == sessionId && s.childId == childId)
        .firstOrNull;
    if (s == null) throw const BackendException(BackendErrorKind.notFound);
    return List.unmodifiable(s.trials);
  }
}

extension on _DemoSession {
  bool get freePracticeFlag => assignmentId == null;
}

class _RowAcc {
  _RowAcc(this.skill, this.role, this.context, this.source);

  final String skill;
  final SkillRole role;
  final PlayContext context;
  final ResultSource source;
  final Set<DateTime> days = {};
  int trials = 0;
  int independent = 0;
  int assisted = 0;
  int incorrect = 0;
  int hints = 0;
  int completed = 0;

  SkillResultRow get row => SkillResultRow(
    skillId: skill,
    role: role,
    context: context,
    source: source,
    daysPractised: days.length,
    trials: trials,
    correctIndependent: independent,
    correctAssisted: assisted,
    incorrect: incorrect,
    hints: hints,
    activitiesCompleted: completed,
  );
}
