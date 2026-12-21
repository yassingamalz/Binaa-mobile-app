part of 'demo_backend.dart';

// Specialist work of the demo backend (BK-049, BK-062, BK-068 – BK-070,
// BK-073, BK-074). Fictional seed only (NFR-PRIV-11). The rules follow the
// database: RLS (assigned specialists only), D48 (published only),
// docs/18 §2 (review lifecycle), audit rows for every control action.

class _Plan {
  _Plan(this.id, this.childId, this.status);

  final String id;
  final String childId;
  PlanStatus status;
  DateTime? reviewDate;
  int rowVersion = 1;
  int versionNo = 0;
  final List<_Goal> goals = [];
  final List<_Version> versions = [];
}

class _Goal {
  _Goal(this.id, this.skillId);

  final String id;
  String skillId;
  String? targetLevel;
  String clinicalText = '';
  BiText parentText = const BiText();
  MasteryCriteria? criteria;
  GoalStatus status = GoalStatus.active;

  PlanGoal get view => PlanGoal(
    id: id,
    skillId: skillId,
    targetLevel: targetLevel,
    clinicalText: clinicalText,
    parentText: parentText,
    criteria: criteria,
    status: status,
  );
}

class _Version {
  _Version(this.info, this.snapshot);

  final PlanVersionInfo info;
  final PlanVersionSnapshot snapshot;
}

class _PlanAssignment {
  _PlanAssignment(this.id, this.childId, this.planId, this.draft);

  final String id;
  final String childId;
  final String planId;
  AssignmentDraft draft;
  AssignmentStatus status = AssignmentStatus.active;
  final List<AssignmentHistoryEntry> history = [];
}

class _HomeSession {
  _HomeSession(this.childId, this.assignmentId, this.at);

  final String childId;
  final String assignmentId;
  final DateTime at;
}

class _Observation {
  _Observation(this.id, this.childId, this.value);

  final String id;
  final String childId;
  ClinicalObservation value;
}

class _Suggestion {
  _Suggestion(this.childId, this.value);

  final String childId;
  final StaffSuggestion value;
  bool dismissed = false;
}

class _Release {
  _Release(this.childId, this.value);

  final String childId;
  ReleaseInfo value;
}

class _ContentState {
  _ContentState(this.activity);

  LibraryActivity activity;
  String? approvedBy;
  DateTime? approvedAt;
  DateTime? publishedAt;
  final List<ContentReviewEntry> history = [];

  /// Activity builder versions (BK-092): author and content files.
  String? authorId;
  DateTime? createdAt;
  Map<String, String>? builderFiles;
}

/// Demo activities: the real drafts of `content/` (titles from the
/// content texts). Their review states here are fictional so the flow can
/// be shown; in the repository they stay `draft` [Assumption – pending D6].
LibraryActivity _demoActivity(
  String id,
  String engine,
  String domain,
  String primary,
  List<String> secondary,
  String ar,
  String en, {
  int version = 1,
  int questions = 6,
  int distractors = 3,
  ReviewStatus status = ReviewStatus.published,
  bool hasTts = false,
  bool notes = true,
  bool home = true,
}) => LibraryActivity(
  activityId: id,
  version: version,
  engineId: engine,
  domain: domain,
  primarySkill: primary,
  secondarySkills: secondary,
  difficulty: 'D1',
  title: BiText(ar: ar, en: en),
  locales: const {ContentLocale.ar, ContentLocale.en},
  reviewStatus: status,
  questionCount: questions,
  distractorCount: distractors,
  hintLevels: const [1, 2, 3, 4],
  hasTts: hasTts,
  assetNotesComplete: notes,
  suitableForHome: home,
);

mixin _DemoSpecialist {
  // Provided by DemoDashboardBackend.
  DateTime _clock();
  Future<void> _delay();
  String _newId(String prefix);
  _User _me();
  Set<AppRole> _rolesOf(String userId);
  bool _isAssigned(String childId, String userId);
  _Child _child(String id);
  _Child _assignedChild(String childId);
  Map<String, _User> get _userMap;
  Map<String, _Child> get _childMap;
  int get _unsyncedThreshold;
  NewResultsWindow get _newResultsWindow;
  void _log(String action, {String? target, String? child});

  final Map<String, _Plan> _plans = {};
  final List<_PlanAssignment> _planAssignments = [];
  final Map<String, FreePractice> _freePractice = {};
  final List<_HomeSession> _homeSessions = [];
  final Map<String, List<ReviewMark>> _reviewMarks = {};
  final Map<String, List<AssessmentRecord>> _assessments = {};
  final List<_Observation> _observations = [];
  final List<_Suggestion> _suggestions = [];
  final List<_Release> _releases = [];
  final Map<String, _ContentState> _content = {};

  /// Children an admin opened with a purpose in this session (D32, D41).
  final Set<String> _clinicalReads = {};

  static const List<String> _goalSkills = [
    'ATT.SEL',
    'ATT.VIS',
    'COG.CLS',
    'COG.MEM',
    'LNG.VOC',
    'SOC.EMR',
    'VIS.DSC',
    'VIS.MAS',
    'VIS.MEM',
  ];

  void _seedSpecialist(DateTime start) {
    final now = _clock();
    for (final a in [
      _demoActivity(
        'ACT-ODD_SHAPE-0001',
        'ENG.ODD_ONE_OUT',
        'VIS',
        'VIS.DSC',
        ['COG.CLS', 'ATT.SEL'],
        'الشكل المختلف',
        'The different shape',
      ),
      _demoActivity(
        'ACT-ODD_SHAPE-0001',
        'ENG.ODD_ONE_OUT',
        'VIS',
        'VIS.DSC',
        ['COG.CLS', 'ATT.SEL'],
        'الشكل المختلف',
        'The different shape',
        version: 2,
      ),
      _demoActivity(
        'ACT-ODD_COLOR-0001',
        'ENG.ODD_ONE_OUT',
        'VIS',
        'VIS.DSC',
        ['COG.CLS', 'ATT.SEL'],
        'اللون المختلف',
        'The different colour',
      ),
      _demoActivity(
        'ACT-MATCH_SHAPE-0001',
        'ENG.MATCH_IDENTICAL',
        'VIS',
        'VIS.MAS',
        ['VIS.DSC', 'ATT.SEL'],
        'الشكل المطابق',
        'The same shape',
      ),
      _demoActivity(
        'ACT-MATCH_SHAPE-0001',
        'ENG.MATCH_IDENTICAL',
        'VIS',
        'VIS.MAS',
        ['VIS.DSC', 'ATT.SEL'],
        'الشكل المطابق',
        'The same shape',
        version: 2,
        status: ReviewStatus.inReview,
      ),
      _demoActivity(
        'ACT-SORT_COLOR-0001',
        'ENG.CATEGORY_SORT',
        'COG',
        'COG.CLS',
        ['VIS.MAS'],
        'صنّف الألوان',
        'Sort the colours',
        distractors: 1,
      ),
      _demoActivity(
        'ACT-SORT_COLOR-0001',
        'ENG.CATEGORY_SORT',
        'COG',
        'COG.CLS',
        ['VIS.MAS'],
        'صنّف الألوان',
        'Sort the colours',
        version: 2,
        distractors: 1,
        status: ReviewStatus.approved,
      ),
      _demoActivity(
        'ACT-MEMORY_ANIMAL-0001',
        'ENG.MEMORY_CARDS',
        'COG',
        'COG.MEM',
        ['VIS.MEM', 'ATT.VIS'],
        'لعبة الذاكرة – الحيوانات',
        'Memory game – animals',
        questions: 4,
        distractors: 0,
        home: false,
      ),
      _demoActivity(
        'ACT-MEMORY_SHAPE-0001',
        'ENG.MEMORY_CARDS',
        'COG',
        'COG.MEM',
        ['VIS.MEM', 'ATT.VIS'],
        'لعبة الذاكرة – الأشكال',
        'Memory game – shapes',
        questions: 4,
        distractors: 0,
        status: ReviewStatus.draft,
      ),
      _demoActivity(
        'ACT-EMOTION_FACE-0001',
        'ENG.EMOTION_FACES',
        'SOC',
        'SOC.EMR',
        ['LNG.VOC'],
        'المشاعر',
        'Feelings',
        distractors: 2,
        status: ReviewStatus.inReview,
        hasTts: true,
      ),
    ]) {
      final state = _ContentState(a);
      if (a.reviewStatus == ReviewStatus.approved ||
          a.reviewStatus == ReviewStatus.published) {
        state
          ..approvedBy = DemoDashboardBackend.leadId
          ..approvedAt = start.add(const Duration(days: 10));
      }
      if (a.reviewStatus == ReviewStatus.published) {
        state.publishedAt = start.add(Duration(days: 11 + a.version * 20));
      }
      _content[a.key] = state;
    }

    // Nour: active plan, version 2, one goal ready for review.
    const nour = DemoDashboardBackend.childNour;
    final plan = _Plan('plan-nour', nour, PlanStatus.active)
      ..reviewDate = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 30))
      ..rowVersion = 3;
    final g1 = _Goal('goal-nour-1', 'VIS.DSC')
      ..targetLevel = 'D2'
      ..clinicalText = 'يميّز الشكل المختلف بين أربعة أشكال دون مساعدة.'
      ..parentText = const BiText(
        ar: 'نتدرّب على ملاحظة الشكل المختلف.',
        en: 'We practise spotting the different shape.',
      )
      ..criteria = const MasteryCriteria(
        metric: CriteriaMetric.independentAccuracy,
        threshold: 80,
        sessions: 3,
        contexts: {PlayContext.home, PlayContext.centerSession},
      )
      ..status = GoalStatus.criteriaMetPendingReview;
    final g2 = _Goal('goal-nour-2', 'COG.MEM')
      ..clinicalText = 'يتذكر مكان صورتين متطابقتين.';
    plan.goals.addAll([g1, g2]);
    _plans[nour] = plan;

    void assign(
      String id,
      String activity,
      String goal,
      AssignmentPlace place,
      int freq, {
      List<int> days = const [],
      AssignmentStatus status = AssignmentStatus.active,
      ParentGuidance guidance = const ParentGuidance(),
      DifficultyMode mode = DifficultyMode.fixed,
      String difficulty = 'D1',
    }) {
      final a =
          _PlanAssignment(
              id,
              nour,
              plan.id,
              AssignmentDraft(
                activityId: activity,
                activityVersion: 1,
                goalId: goal,
                place: place,
                frequencyPerWeek: freq,
                days: days,
                difficultyMode: mode,
                difficulty: difficulty,
                guidance: guidance,
              ),
            )
            ..status = status
            ..history.add(
              AssignmentHistoryEntry(
                change: 'created',
                byName: 'ليلى سامي',
                at: start.add(const Duration(days: 20)),
              ),
            );
      _planAssignments.add(a);
    }

    assign(
      'asg-nour-1',
      'ACT-ODD_SHAPE-0001',
      g1.id,
      AssignmentPlace.home,
      3,
      days: const [1, 3, 5],
      guidance: const ParentGuidance(
        whatItTrains: BiText(
          ar: 'ملاحظة الفرق بين الأشكال.',
          en: 'Noticing differences between shapes.',
        ),
        howToHelp: BiText(
          ar: 'اجلس بجانب طفلك وشجّعه بهدوء.',
          en: 'Sit next to your child and encourage calmly.',
        ),
        howLong: BiText(ar: 'خمس دقائق تقريباً.', en: 'About five minutes.'),
        ifFrustrated: BiText(
          ar: 'توقفا قليلاً ثم حاولا لاحقاً.',
          en: 'Take a short break and try later.',
        ),
      ),
    );
    assign(
      'asg-nour-2',
      'ACT-MEMORY_ANIMAL-0001',
      g2.id,
      AssignmentPlace.center,
      2,
      // Open to suggestions in W07 (BK-089): COG.MEM goes less well, so
      // the placeholder rules suggest D1.
      mode: DifficultyMode.recommend,
      difficulty: 'D2',
    );
    assign(
      'asg-nour-3',
      'ACT-SORT_COLOR-0001',
      g2.id,
      AssignmentPlace.home,
      2,
      status: AssignmentStatus.paused,
    );
    _addPlanVersion(
      plan,
      authorName: 'ليلى سامي',
      at: start.add(const Duration(days: 20)),
      reason: 'الخطة الأولى بعد التقييم في المركز.',
    );
    _addPlanVersion(
      plan,
      authorName: 'ليلى سامي',
      at: start.add(const Duration(days: 50)),
      reason: 'إضافة هدف للذاكرة.',
    );

    // Salma: a draft plan without goals yet.
    _plans[DemoDashboardBackend.childSalma] = _Plan(
      'plan-salma',
      DemoDashboardBackend.childSalma,
      PlanStatus.draft,
    );

    // Home sessions of Nour this week (FR-MON-01, FR-MON-05).
    _homeSessions
      ..add(
        _HomeSession(
          nour,
          'asg-nour-1',
          now.subtract(const Duration(hours: 20)),
        ),
      )
      ..add(
        _HomeSession(
          nour,
          'asg-nour-1',
          now.subtract(const Duration(hours: 44)),
        ),
      );
    _reviewMarks[nour] = [
      ReviewMark(
        reviewerName: 'ليلى سامي',
        at: now.subtract(const Duration(days: 3)),
        note: 'متابعة جيدة في البيت.',
      ),
    ];

    _assessments[nour] = [
      AssessmentRecord(
        id: 'as-1',
        assessedOn: start.add(const Duration(days: 2)),
        type: 'تقييم أولي في المركز',
        summary: 'ملخص تجريبي: يستجيب جيداً للتعليمات المصوّرة.',
        authorName: 'ليلى سامي',
        createdAt: start.add(const Duration(days: 2)),
      ),
    ];
    _observations
      ..add(
        _Observation(
          'obs-1',
          nour,
          ClinicalObservation(
            id: 'obs-1',
            observedOn: now.subtract(const Duration(days: 6)),
            context: ObservationContext.centerSession,
            visibility: ObservationVisibility.private,
            skillId: 'COG.MEM',
            body: 'احتاج إلى تلميحين في جولة الذاكرة الثانية.',
            authorName: 'ليلى سامي',
          ),
        ),
      )
      ..add(
        _Observation(
          'obs-2',
          nour,
          ClinicalObservation(
            id: 'obs-2',
            observedOn: now.subtract(const Duration(days: 2)),
            context: ObservationContext.centerSession,
            visibility: ObservationVisibility.releasable,
            skillId: 'VIS.DSC',
            body: 'أكمل نشاط الأشكال بتركيز وهدوء.',
            authorName: 'ليلى سامي',
          ),
        ),
      );
    _suggestions
      ..add(
        _Suggestion(
          nour,
          StaffSuggestion(
            id: 'sg-1',
            kind: SuggestionKind.criteriaMet,
            skillId: 'VIS.DSC',
            goalId: g1.id,
            computedAt: now.subtract(const Duration(hours: 18)),
          ),
        ),
      )
      ..add(
        _Suggestion(
          nour,
          StaffSuggestion(
            id: 'sg-2',
            kind: SuggestionKind.manyAssisted,
            skillId: 'COG.MEM',
            computedAt: now.subtract(const Duration(days: 1)),
          ),
        ),
      )
      ..add(
        _Suggestion(
          DemoDashboardBackend.childSalma,
          StaffSuggestion(
            id: 'sg-3',
            kind: SuggestionKind.noHomeActivity,
            days: 4,
            computedAt: now.subtract(const Duration(hours: 2)),
          ),
        ),
      );
  }

  // --- helpers -------------------------------------------------------------

  String _nameOf(String? userId) =>
      userId == null ? '' : _userMap[userId]?.displayName ?? '';

  bool _isSpecialistFor(String childId) {
    final me = _me().id;
    return _rolesOf(me).contains(AppRole.specialist) &&
        _isAssigned(childId, me);
  }

  /// Read access to clinical records: assigned specialist, or an admin
  /// after an audited read with a purpose (D32, D41). Guardians never.
  void _requireClinicalRead(String childId) {
    _child(childId);
    if (_isSpecialistFor(childId)) return;
    final me = _me().id;
    if (_rolesOf(me).contains(AppRole.admin) &&
        _clinicalReads.contains(childId)) {
      return;
    }
    throw const BackendException(BackendErrorKind.notAllowed);
  }

  LibraryActivity? _version(String id, int version) =>
      _content['$id@$version']?.activity;

  int? _latestPublished(String id) {
    int? best;
    for (final c in _content.values) {
      final a = c.activity;
      if (a.activityId == id &&
          a.reviewStatus == ReviewStatus.published &&
          (best == null || a.version > best)) {
        best = a.version;
      }
    }
    return best;
  }

  DateTime _weekStart() {
    final now = _clock().toUtc();
    final day = DateTime.utc(now.year, now.month, now.day);
    return day.subtract(Duration(days: now.weekday - 1));
  }

  int _doneThisWeek(String assignmentId) {
    final from = _weekStart();
    return _homeSessions
        .where((s) => s.assignmentId == assignmentId && !s.at.isBefore(from))
        .length;
  }

  PlanAssignment _assignmentView(_PlanAssignment a) {
    final d = a.draft;
    if (d.isTask) {
      return PlanAssignment(
        id: a.id,
        kind: AssignmentKind.offscreenTask,
        taskText: d.taskText,
        activityId: '',
        activityVersion: 0,
        title: d.taskText,
        engineId: '',
        goalId: d.goalId,
        skillId: d.skillId,
        place: d.place,
        frequencyPerWeek: d.frequencyPerWeek,
        days: d.days,
        guidance: d.guidance,
        status: a.status,
        homeDoneThisWeek: _doneThisWeek(a.id),
      );
    }
    final lib = _version(d.activityId, d.activityVersion);
    final latest = _latestPublished(d.activityId);
    return PlanAssignment(
      id: a.id,
      activityId: d.activityId,
      activityVersion: d.activityVersion,
      title: lib?.title ?? BiText(ar: d.activityId, en: d.activityId),
      engineId: lib?.engineId ?? '',
      goalId: d.goalId,
      skillId: d.skillId ?? lib?.primarySkill,
      place: d.place,
      frequencyPerWeek: d.frequencyPerWeek,
      days: d.days,
      difficultyMode: d.difficultyMode,
      difficulty: d.difficulty,
      difficultyLocked: d.difficultyLocked,
      overrides: d.overrides,
      guidance: d.guidance,
      status: a.status,
      newerVersion: latest != null && latest > d.activityVersion
          ? latest
          : null,
      homeDoneThisWeek: _doneThisWeek(a.id),
    );
  }

  List<PlanAssignment> _assignmentsOf(String childId) => [
    for (final a in _planAssignments)
      if (a.childId == childId) _assignmentView(a),
  ];

  ChildPlan _planView(_Plan p) => ChildPlan(
    planId: p.id,
    childId: p.childId,
    status: p.status,
    reviewDate: p.reviewDate,
    rowVersion: p.rowVersion,
    versionNo: p.versionNo,
    goals: [for (final g in p.goals) g.view],
    assignments: _assignmentsOf(p.childId),
    versions: [for (final v in p.versions.reversed) v.info],
    freePractice: _freePractice[p.childId] ?? const FreePractice(),
  );

  void _addPlanVersion(
    _Plan p, {
    required String authorName,
    required DateTime at,
    required String reason,
  }) {
    p.versionNo++;
    final info = PlanVersionInfo(
      versionNo: p.versionNo,
      authorName: authorName,
      createdAt: at,
      reason: reason,
    );
    p.versions.add(
      _Version(
        info,
        PlanVersionSnapshot(
          info: info,
          status: p.status,
          reviewDate: p.reviewDate,
          goals: [for (final g in p.goals) g.view],
          assignments: _assignmentsOf(p.childId),
        ),
      ),
    );
  }

  _Plan? _openPlan(String childId) {
    final p = _plans[childId];
    return p == null || p.status == PlanStatus.closed ? null : p;
  }

  _PlanAssignment _planAssignment(String childId, String id) {
    final a = _planAssignments
        .where((a) => a.id == id && a.childId == childId)
        .firstOrNull;
    if (a == null) throw const BackendException(BackendErrorKind.notFound);
    return a;
  }

  void _history(_PlanAssignment a, String change) {
    a.history.add(
      AssignmentHistoryEntry(
        change: change,
        byName: _me().displayName,
        at: _clock(),
      ),
    );
    _log('assignment.$change', target: a.id, child: a.childId);
  }

  void _checkDraft(_Child child, AssignmentDraft d, {bool newVersion = true}) {
    if (d.isTask) {
      // Off-screen task (FR-AS-09): home only, a text in every language
      // and a goal or a skill (assignments check, docs/11 §9).
      if (d.taskText.ar.trim().isEmpty ||
          d.taskText.en.trim().isEmpty ||
          d.place != AssignmentPlace.home ||
          (d.goalId == null && d.skillId == null) ||
          d.frequencyPerWeek < 1 ||
          d.frequencyPerWeek > 14 ||
          d.days.any((x) => x < 1 || x > 7)) {
        throw const BackendException(BackendErrorKind.invalidInput, 'task');
      }
      final plan = _openPlan(child.id);
      if (d.goalId != null &&
          (plan == null || !plan.goals.any((g) => g.id == d.goalId))) {
        throw const BackendException(BackendErrorKind.invalidInput, 'goal');
      }
      return;
    }
    final lib = _version(d.activityId, d.activityVersion);
    if (lib == null) throw const BackendException(BackendErrorKind.notFound);
    if (newVersion && !lib.assignable) {
      throw const BackendException(BackendErrorKind.notAssignable);
    }
    if (d.isHome && !lib.suitableForHome) {
      throw const BackendException(
        BackendErrorKind.notAssignable,
        'not suitable for home',
      );
    }
    if (d.frequencyPerWeek < 1 ||
        d.frequencyPerWeek > 14 ||
        d.days.any((x) => x < 1 || x > 7)) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final q = d.overrides.questionCount;
    if (q != null && (q < 1 || q > 30)) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final plan = _openPlan(child.id);
    if (d.goalId != null &&
        (plan == null || !plan.goals.any((g) => g.id == d.goalId))) {
      throw const BackendException(BackendErrorKind.invalidInput, 'goal');
    }
  }

  // --- W01 -----------------------------------------------------------------

  List<ReviewItem> _itemsFor(_Child c) {
    final items = <ReviewItem>[];
    final plan = _openPlan(c.id);
    for (final g in plan?.goals ?? const <_Goal>[]) {
      if (g.status == GoalStatus.criteriaMetPendingReview) {
        items.add(
          ReviewItem(
            kind: ReviewItemKind.criteriaMet,
            childId: c.id,
            childName: c.displayName,
            goalId: g.id,
            skillId: g.skillId,
          ),
        );
      }
    }
    final marks = _reviewMarks[c.id] ?? const [];
    // D78 / BK-118: since the last review mark, or the last 7 days.
    final DateTime? newSince = switch (_newResultsWindow) {
      NewResultsWindow.sinceLastReview => marks.isEmpty ? null : marks.first.at,
      NewResultsWindow.last7Days => _clock().subtract(const Duration(days: 7)),
    };
    final fresh = [
      for (final s in _homeSessions)
        if (s.childId == c.id && (newSince == null || s.at.isAfter(newSince)))
          s,
    ];
    if (fresh.isNotEmpty) {
      items.add(
        ReviewItem(
          kind: ReviewItemKind.newHomeResults,
          childId: c.id,
          childName: c.displayName,
          count: fresh.length,
          since: fresh.map((s) => s.at).reduce((a, b) => a.isBefore(b) ? a : b),
          lastSevenDays: _newResultsWindow == NewResultsWindow.last7Days,
        ),
      );
    }
    final sync = c.lastSyncAt;
    if (sync != null &&
        _clock().difference(sync) > Duration(hours: _unsyncedThreshold)) {
      items.add(
        ReviewItem(
          kind: ReviewItemKind.unsynced,
          childId: c.id,
          childName: c.displayName,
          since: sync,
        ),
      );
    }
    return items;
  }

  Future<SpecialistHome> specialistHome() async {
    await _delay();
    final me = _me().id;
    if (!_rolesOf(me).contains(AppRole.specialist)) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    final children = [
      for (final c in _childMap.values)
        if (c.status == ChildStatus.active && _isAssigned(c.id, me)) c,
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
    final items = <ReviewItem>[];
    final rows = <ChildMonitor>[];
    for (final c in children) {
      final own = _itemsFor(c);
      items.addAll(own);
      final home = [
        for (final s in _homeSessions)
          if (s.childId == c.id) s.at,
      ];
      final planned = _planAssignments
          .where(
            (a) =>
                a.childId == c.id &&
                a.status == AssignmentStatus.active &&
                a.draft.isHome,
          )
          .fold<int>(0, (sum, a) => sum + a.draft.frequencyPerWeek);
      final from = _weekStart();
      rows.add(
        ChildMonitor(
          childId: c.id,
          childName: c.displayName,
          lastHomeActivityAt: home.isEmpty
              ? null
              : home.reduce((a, b) => a.isAfter(b) ? a : b),
          lastSyncAt: c.lastSyncAt,
          homeDoneThisWeek: _homeSessions
              .where((s) => s.childId == c.id && !s.at.isBefore(from))
              .length,
          homePlannedThisWeek: planned,
          readyItems: own.length,
        ),
      );
    }
    return SpecialistHome(children: rows, items: items);
  }

  Future<void> markReviewed(String childId, {String? note}) async {
    await _delay();
    _assignedChild(childId);
    final trimmed = note?.trim();
    if (trimmed != null && trimmed.length > 1000) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    (_reviewMarks[childId] ??= []).insert(
      0,
      ReviewMark(
        reviewerName: _me().displayName,
        at: _clock(),
        note: trimmed == null || trimmed.isEmpty ? null : trimmed,
      ),
    );
    _log('review.marked', target: childId, child: childId);
  }

  Future<List<ReviewMark>> reviewMarks(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    return List.unmodifiable(_reviewMarks[childId] ?? const []);
  }

  // --- W04 -----------------------------------------------------------------

  Future<ChildPlan?> childPlan(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    final p = _openPlan(childId);
    return p == null ? null : _planView(p);
  }

  _Plan _newPlan(String childId) {
    final p = _Plan(_newId('plan'), childId, PlanStatus.draft);
    _plans[childId] = p;
    _log('plan.created', target: p.id, child: childId);
    return p;
  }

  Future<ChildPlan> createPlan(String childId) async {
    await _delay();
    _assignedChild(childId);
    if (_openPlan(childId) != null) {
      throw const BackendException(
        BackendErrorKind.invalidInput,
        'one open plan per child (FR-PL-01)',
      );
    }
    return _planView(_newPlan(childId));
  }

  Future<ChildPlan> savePlan(
    String childId, {
    required int expectedRowVersion,
    required String reason,
    required List<GoalDraft> goals,
    PlanStatus? status,
    DateTime? reviewDate,
  }) async {
    await _delay();
    _assignedChild(childId);
    final p = _openPlan(childId);
    if (p == null) throw const BackendException(BackendErrorKind.notFound);
    if (p.rowVersion != expectedRowVersion) {
      throw const BackendException(BackendErrorKind.conflict);
    }
    final why = reason.trim();
    if (why.isEmpty || why.length > 500) {
      throw const BackendException(BackendErrorKind.invalidInput, 'reason');
    }
    for (final g in goals) {
      if (!g.canSave || !_goalSkills.contains(g.skillId)) {
        throw const BackendException(BackendErrorKind.invalidInput, 'goal');
      }
    }
    final kept = <_Goal>[];
    for (final d in goals) {
      final existing = d.id == null
          ? null
          : p.goals.where((g) => g.id == d.id).firstOrNull;
      final g = existing ?? _Goal(_newId('goal'), d.skillId);
      g
        ..skillId = d.skillId
        ..targetLevel = d.targetLevel?.trim().isEmpty ?? true
            ? null
            : d.targetLevel!.trim()
        ..clinicalText = d.clinicalText.trim()
        ..parentText = d.parentText.trimmed()
        ..criteria = d.criteriaNotSet ? null : d.criteria
        ..status = d.status;
      kept.add(g);
    }
    // A goal left out of the list is closed, never deleted (history kept).
    for (final g in p.goals) {
      if (!kept.contains(g)) {
        g.status = GoalStatus.closed;
        kept.add(g);
      }
    }
    p.goals
      ..clear()
      ..addAll(kept);
    if (status != null) p.status = status;
    p
      ..reviewDate = reviewDate ?? p.reviewDate
      ..rowVersion += 1;
    _addPlanVersion(
      p,
      authorName: _me().displayName,
      at: _clock(),
      reason: why,
    );
    _log('plan.version_created', target: p.id, child: childId);
    return _planView(p);
  }

  Future<PlanVersionSnapshot> planVersion(String childId, int versionNo) async {
    await _delay();
    _requireClinicalRead(childId);
    final v = _plans[childId]?.versions
        .where((v) => v.info.versionNo == versionNo)
        .firstOrNull;
    if (v == null) throw const BackendException(BackendErrorKind.notFound);
    return v.snapshot;
  }

  Future<List<String>> goalSkillIds() async {
    await _delay();
    return _goalSkills;
  }

  // --- W05 -----------------------------------------------------------------

  Future<List<LibraryActivity>> library({
    bool includeUnpublished = false,
  }) async {
    await _delay();
    _me();
    final list = <LibraryActivity>[];
    for (final c in _content.values) {
      final a = c.activity;
      if (includeUnpublished) {
        list.add(a);
      } else if (a.reviewStatus == ReviewStatus.published &&
          _latestPublished(a.activityId) == a.version) {
        list.add(a);
      }
    }
    list.sort((a, b) {
      final byId = a.activityId.compareTo(b.activityId);
      return byId != 0 ? byId : a.version.compareTo(b.version);
    });
    return list;
  }

  // --- W06 -----------------------------------------------------------------

  Future<PlanAssignment> assignActivity(
    String childId,
    AssignmentDraft draft,
  ) async {
    await _delay();
    final child = _assignedChild(childId);
    _checkDraft(child, draft);
    final plan = _openPlan(childId) ?? _newPlan(childId);
    final a = _PlanAssignment(_newId('asg'), childId, plan.id, draft);
    _planAssignments.add(a);
    _history(a, 'created');
    if (draft.difficultyLocked) {
      _log('assignment.difficulty_locked', target: a.id, child: childId);
    }
    return _assignmentView(a);
  }

  Future<PlanAssignment> updateAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  ) async {
    await _delay();
    final child = _assignedChild(childId);
    final a = _planAssignment(childId, assignmentId);
    if (!a.isOpenStatus) {
      throw const BackendException(BackendErrorKind.invalidInput, 'closed');
    }
    final sameVersion =
        draft.activityId == a.draft.activityId &&
        draft.activityVersion == a.draft.activityVersion;
    _checkDraft(child, draft, newVersion: !sameVersion);
    final before = a.draft;
    a.draft = draft;
    if (draft.difficultyLocked && !before.difficultyLocked) {
      _history(a, 'difficulty_locked');
    } else if (!draft.difficultyLocked && before.difficultyLocked) {
      _history(a, 'difficulty_unlocked');
    } else {
      _history(a, 'edited');
    }
    return _assignmentView(a);
  }

  Future<void> setAssignmentStatus(
    String childId,
    String assignmentId,
    AssignmentStatus status,
  ) async {
    await _delay();
    _assignedChild(childId);
    final a = _planAssignment(childId, assignmentId);
    if (!a.isOpenStatus || status == AssignmentStatus.replaced) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    if (status == a.status) return;
    a.status = status;
    _history(a, switch (status) {
      AssignmentStatus.active => 'resumed',
      AssignmentStatus.paused => 'paused',
      _ => 'ended',
    });
  }

  Future<PlanAssignment> replaceAssignment(
    String childId,
    String assignmentId,
    AssignmentDraft draft,
  ) async {
    await _delay();
    final child = _assignedChild(childId);
    final old = _planAssignment(childId, assignmentId);
    if (!old.isOpenStatus) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    _checkDraft(child, draft);
    final a = _PlanAssignment(_newId('asg'), childId, old.planId, draft);
    _planAssignments.add(a);
    old.status = AssignmentStatus.replaced;
    _history(old, 'replaced');
    _history(a, 'created');
    return _assignmentView(a);
  }

  Future<List<AssignmentHistoryEntry>> assignmentHistory(
    String childId,
    String assignmentId,
  ) async {
    await _delay();
    _requireClinicalRead(childId);
    return List.unmodifiable(_planAssignment(childId, assignmentId).history);
  }

  Future<void> setFreePractice(String childId, FreePractice value) async {
    await _delay();
    _assignedChild(childId);
    if (value.enabled && value.domains.isEmpty) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    _freePractice[childId] = value;
    _log('free_practice.changed', target: childId, child: childId);
  }

  // --- W03 clinical tabs ---------------------------------------------------

  Future<List<AssessmentRecord>> assessments(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    return List.unmodifiable(_assessments[childId] ?? const []);
  }

  Future<AssessmentRecord> addAssessment(
    String childId, {
    required DateTime assessedOn,
    required String type,
    String? summary,
  }) async {
    await _delay();
    _assignedChild(childId);
    final t = type.trim();
    if (t.isEmpty || t.length > 120 || assessedOn.isAfter(_clock())) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final s = summary?.trim();
    final record = AssessmentRecord(
      id: _newId('as'),
      assessedOn: assessedOn,
      type: t,
      summary: s == null || s.isEmpty ? null : s,
      authorName: _me().displayName,
      createdAt: _clock(),
    );
    (_assessments[childId] ??= []).add(record);
    _log('assessment.created', target: record.id, child: childId);
    return record;
  }

  bool _released(String observationId) => _releases.any(
    (r) => r.value.observationId == observationId && r.value.active,
  );

  Future<List<ClinicalObservation>> observations(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    return [
      for (final o in _observations)
        if (o.childId == childId)
          ClinicalObservation(
            id: o.value.id,
            observedOn: o.value.observedOn,
            context: o.value.context,
            visibility: o.value.visibility,
            skillId: o.value.skillId,
            body: o.value.body,
            authorName: o.value.authorName,
            released: _released(o.id),
          ),
    ];
  }

  Future<ClinicalObservation> addObservation(
    String childId, {
    required DateTime observedOn,
    required ObservationContext context,
    required ObservationVisibility visibility,
    required String body,
    String? skillId,
  }) async {
    await _delay();
    _assignedChild(childId);
    final text = body.trim();
    if (text.isEmpty ||
        text.length > 4000 ||
        (skillId != null && !_goalSkills.contains(skillId))) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final o = ClinicalObservation(
      id: _newId('obs'),
      observedOn: observedOn,
      context: context,
      visibility: visibility,
      skillId: skillId,
      body: text,
      authorName: _me().displayName,
    );
    _observations.add(_Observation(o.id, childId, o));
    _log('observation.created', target: o.id, child: childId);
    return o;
  }

  Future<void> setObservationVisibility(
    String childId,
    String observationId,
    ObservationVisibility visibility,
  ) async {
    await _delay();
    _assignedChild(childId);
    final o = _observations
        .where((o) => o.id == observationId && o.childId == childId)
        .firstOrNull;
    if (o == null) throw const BackendException(BackendErrorKind.notFound);
    if (visibility == ObservationVisibility.private && _released(o.id)) {
      throw const BackendException(
        BackendErrorKind.invalidInput,
        'revoke the release first',
      );
    }
    final v = o.value;
    o.value = ClinicalObservation(
      id: v.id,
      observedOn: v.observedOn,
      context: v.context,
      visibility: visibility,
      skillId: v.skillId,
      body: v.body,
      authorName: v.authorName,
    );
    _log('observation.visibility_changed', target: o.id, child: childId);
  }

  Future<List<StaffSuggestion>> suggestions(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    return [
      for (final s in _suggestions)
        if (s.childId == childId && !s.dismissed) s.value,
    ];
  }

  Future<void> dismissSuggestion(String childId, String suggestionId) async {
    await _delay();
    _assignedChild(childId);
    final s = _suggestions
        .where((s) => s.childId == childId && s.value.id == suggestionId)
        .firstOrNull;
    if (s == null) throw const BackendException(BackendErrorKind.notFound);
    s.dismissed = true;
    _log('suggestion.dismissed', target: suggestionId, child: childId);
  }

  // --- releases ------------------------------------------------------------

  Future<List<ReleaseInfo>> releases(String childId) async {
    await _delay();
    _requireClinicalRead(childId);
    return [
      for (final r in _releases.reversed)
        if (r.childId == childId) r.value,
    ];
  }

  Future<ReleaseInfo> release(String childId, ReleaseDraft draft) async {
    await _delay();
    _assignedChild(childId);
    if (draft.kind == ReleaseKind.observation) {
      final o = _observations
          .where((o) => o.id == draft.observationId && o.childId == childId)
          .firstOrNull;
      if (o == null || o.value.visibility != ObservationVisibility.releasable) {
        throw const BackendException(
          BackendErrorKind.invalidInput,
          'only releasable observations (FR-CP-08)',
        );
      }
    } else if (draft.text.isEmpty) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final r = ReleaseInfo(
      id: _newId('rel'),
      kind: draft.kind,
      text: draft.text.trimmed(),
      skillId: draft.skillId,
      goalId: draft.goalId,
      observationId: draft.observationId,
      releasedByName: _me().displayName,
      releasedAt: _clock(),
    );
    _releases.add(_Release(childId, r));
    _log('release.created', target: r.id, child: childId);
    return r;
  }

  Future<void> revokeRelease(String childId, String releaseId) async {
    await _delay();
    _assignedChild(childId);
    final r = _releases
        .where((r) => r.childId == childId && r.value.id == releaseId)
        .firstOrNull;
    if (r == null) throw const BackendException(BackendErrorKind.notFound);
    if (!r.value.active) return;
    final v = r.value;
    r.value = ReleaseInfo(
      id: v.id,
      kind: v.kind,
      text: v.text,
      skillId: v.skillId,
      goalId: v.goalId,
      observationId: v.observationId,
      releasedByName: v.releasedByName,
      releasedAt: v.releasedAt,
      revokedAt: _clock(),
    );
    _log('release.revoked', target: releaseId, child: childId);
  }

  // --- W10 -----------------------------------------------------------------

  ContentVersion _contentView(_ContentState c) => ContentVersion(
    activity: c.activity,
    approvedByName: c.approvedBy == null ? null : _nameOf(c.approvedBy),
    approvedAt: c.approvedAt,
    publishedAt: c.publishedAt,
    builderFiles: c.builderFiles,
    authorId: c.builderFiles == null ? null : c.authorId,
  );

  Future<List<ContentVersion>> contentVersions() async {
    await _delay();
    final roles = _rolesOf(_me().id);
    if (roles.isEmpty || roles.every((r) => r == AppRole.guardian)) {
      throw const BackendException(BackendErrorKind.notAllowed);
    }
    final list = [for (final c in _content.values) _contentView(c)]
      ..sort((a, b) {
        final byId = a.activity.activityId.compareTo(b.activity.activityId);
        return byId != 0
            ? byId
            : a.activity.version.compareTo(b.activity.version);
      });
    return list;
  }

  Future<List<ContentReviewEntry>> contentHistory(
    String activityId,
    int version,
  ) async {
    await _delay();
    _me();
    final c = _content['$activityId@$version'];
    if (c == null) throw const BackendException(BackendErrorKind.notFound);
    return List.unmodifiable(c.history);
  }

  static const _reviewerMoves = {
    (ReviewStatus.inReview, ReviewStatus.approved),
    (ReviewStatus.inReview, ReviewStatus.changesRequested),
    (ReviewStatus.approved, ReviewStatus.changesRequested),
  };
  static const _publisherMoves = {
    (ReviewStatus.approved, ReviewStatus.published),
    (ReviewStatus.published, ReviewStatus.retired),
  };

  Future<void> reviewContent(
    String activityId,
    int version,
    ReviewStatus to, {
    String? comment,
    Map<ChecklistSection, ChecklistResult> checklist = const {},
  }) async {
    await _delay();
    final me = _me();
    final roles = _rolesOf(me.id);
    final c = _content['$activityId@$version'];
    if (c == null) throw const BackendException(BackendErrorKind.notFound);
    final from = c.activity.reviewStatus;
    final move = (from, to);
    if (_reviewerMoves.contains(move)) {
      // Clinical approval is never an admin act alone (docs/18 §3).
      if (!roles.contains(AppRole.specialist)) {
        throw const BackendException(BackendErrorKind.notAllowed);
      }
    } else if (_publisherMoves.contains(move)) {
      if (!roles.contains(AppRole.admin)) {
        throw const BackendException(BackendErrorKind.notAllowed);
      }
    } else {
      throw const BackendException(BackendErrorKind.invalidInput, 'move');
    }
    // The author of a builder version never approves it (docs/18 §2,
    // NFR-CONT-01).
    if (to == ReviewStatus.approved && c.authorId == me.id) {
      throw const BackendException(BackendErrorKind.notAllowed, 'author');
    }
    final a = c.activity;
    if ((to == ReviewStatus.approved || to == ReviewStatus.published) &&
        (a.hasTts || !a.assetNotesComplete)) {
      throw const BackendException(BackendErrorKind.publishBlocked);
    }
    if (to == ReviewStatus.approved) {
      final required = [
        ...ChecklistSection.values.where((s) => s != ChecklistSection.h),
        if (a.aiGenerated) ChecklistSection.h,
      ];
      if (required.any(
        (s) => checklist[s] == null || checklist[s] == ChecklistResult.fail,
      )) {
        throw const BackendException(
          BackendErrorKind.invalidInput,
          'checklist (docs/18 §4)',
        );
      }
    }
    final note = comment?.trim();
    if (to == ReviewStatus.changesRequested && (note == null || note.isEmpty)) {
      throw const BackendException(BackendErrorKind.invalidInput, 'comment');
    }
    c.activity = LibraryActivity(
      activityId: a.activityId,
      version: a.version,
      engineId: a.engineId,
      domain: a.domain,
      primarySkill: a.primarySkill,
      secondarySkills: a.secondarySkills,
      level: a.level,
      difficulty: a.difficulty,
      title: a.title,
      locales: a.locales,
      reviewStatus: to,
      suitableForHome: a.suitableForHome,
      questionCount: a.questionCount,
      distractorCount: a.distractorCount,
      hintLevels: a.hintLevels,
      timeLimitSeconds: a.timeLimitSeconds,
      objective: a.objective,
      aiGenerated: a.aiGenerated,
      hasTts: a.hasTts,
      assetNotesComplete: a.assetNotesComplete,
    );
    if (to == ReviewStatus.approved) {
      c
        ..approvedBy = me.id
        ..approvedAt = _clock();
    }
    if (to == ReviewStatus.published) c.publishedAt = _clock();
    c.history.add(
      ContentReviewEntry(
        from: from,
        to: to,
        actorName: me.displayName,
        at: _clock(),
        comment: note == null || note.isEmpty ? null : note,
      ),
    );
    _log(
      to == ReviewStatus.published
          ? 'content.published'
          : 'content.status_changed',
      target: '$activityId/$version',
    );
  }

  // --- device side (tests of "reaches the device at the next sync") -------

  /// What the child's device receives at its next sync for [context]
  /// (FR-SY-05, FR-AS-02): open, not paused assignments of that place, with
  /// their current version and difficulty. The real pull is BK-050.
  List<DeviceAssignment> deviceAssignments(
    String childId,
    PlayContext context,
  ) => [
    for (final a in _planAssignments)
      if (a.childId == childId &&
          a.status == AssignmentStatus.active &&
          (a.draft.place == AssignmentPlace.both ||
              (context == PlayContext.home
                  ? a.draft.place == AssignmentPlace.home
                  : a.draft.place == AssignmentPlace.center)))
        DeviceAssignment(
          assignmentId: a.id,
          activityId: a.draft.activityId,
          activityVersion: a.draft.activityVersion,
          difficulty: a.draft.difficulty,
          difficultyLocked: a.draft.difficultyLocked,
          frequencyPerWeek: a.draft.frequencyPerWeek,
        ),
  ];

  /// Released items a guardian sees after the next sync (FR-PA-05).
  List<ReleaseInfo> guardianReleases(String childId) => [
    for (final r in _releases)
      if (r.childId == childId && r.value.active) r.value,
  ];
}

extension on _PlanAssignment {
  bool get isOpenStatus =>
      status == AssignmentStatus.active || status == AssignmentStatus.paused;
}
