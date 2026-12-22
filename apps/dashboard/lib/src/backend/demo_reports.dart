part of 'demo_backend.dart';

// Admin reports, audit viewer, retention and export of the demo backend
// (BK-088, BK-091). Same rules as the SQL of 20261221800001 and
// 20261221800003: admins of the center only, counts without clinical data,
// audit rows newest first, retention periods [Assumption – pending D7],
// dry run by default and deletion off until D7.

/// Proposed retention periods in days, the same as
/// `private.retention_defaults()` **[Assumption – pending D7]**.
const Map<RetentionDataType, int> demoRetentionDefaults = {
  RetentionDataType.results: 730,
  RetentionDataType.clinical: 1825,
  RetentionDataType.auditLog: 1095,
  RetentionDataType.exportFiles: 7,
  RetentionDataType.invitations: 30,
  RetentionDataType.notifications: 180,
  RetentionDataType.communication: 730,
};

mixin _DemoReports on _DemoResults {
  // Provided by DemoDashboardBackend.
  List<AuditEntry> get _auditEntries;
  List<_Membership> get _membershipList;
  List<_Invitation> get _invitationList;
  List<_Link> get _guardianLinkList;
  void _requireAdminRole();
  @override
  void _log(String action, {String? target, String? child, String? purpose});

  final Map<RetentionDataType, int> _retentionOverrides = {};
  final List<(String, DateTime)> _exports = [];

  /// Turns deletion on. Never in the product: only tests of the mechanism
  /// use it, as the SQL test does inside a rolled-back transaction.
  bool _retentionDeletionEnabled = false;

  @visibleForTesting
  set debugRetentionDeletionEnabled(bool value) =>
      _retentionDeletionEnabled = value;

  // --- usage report (FR-RP-04) ---------------------------------------------

  Future<UsageReport> usageReport({
    required DateTime from,
    required DateTime to,
  }) async {
    await _delay();
    _requireAdminRole();
    if (to.isBefore(from) || to.difference(from).inDays > 366) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    _seedResults();
    final start = DateTime.utc(from.year, from.month, from.day);
    final end = DateTime.utc(to.year, to.month, to.day + 1);
    bool inPeriod(DateTime t) => !t.toUtc().isBefore(start) && t.isBefore(end);
    final children = _childMap.values.toList();
    final active = [
      for (final c in children)
        if (c.status == ChildStatus.active) c,
    ];
    final playedIds = {
      for (final s in _sessions)
        if (inPeriod(s.startedAt)) s.childId,
      for (final h in _homeSessions)
        if (inPeriod(h.at)) h.childId,
    };
    final activeAssignments = [
      for (final a in _planAssignments)
        if (a.status == AssignmentStatus.active) a,
    ];
    // Demo devices: one home phone per linked guardian and one center
    // tablet; a child's last sync stands for its family's phone.
    final guardianLinks = [
      for (final l in _guardianLinkList)
        if (l.endedAt == null) l,
    ];
    final threshold = Duration(hours: _unsyncedThreshold);
    final notSynced = guardianLinks.where((l) {
      final last = _childMap[l.childId]?.lastSyncAt;
      return last == null || _clock().difference(last) > threshold;
    }).length;
    int staff(AppRole role) => {
      for (final m in _membershipList)
        if (m.role == role &&
            m.revokedAt == null &&
            (_userMap[m.userId]?.active ?? false))
          m.userId,
    }.length;
    return UsageReport(
      from: from,
      to: to,
      childrenActive: active.length,
      childrenDeactivated: children
          .where((c) => c.status == ChildStatus.deactivated)
          .length,
      childrenDeletionPending: children
          .where((c) => c.deletionRequested)
          .length,
      childrenWithActivePlan: active
          .where((c) => c.planStatus == PlanStatus.active)
          .length,
      childrenPlayedInPeriod: playedIds.length,
      assignmentsActive: activeAssignments.length,
      assignmentsActiveHome: activeAssignments
          .where((a) => a.draft.place != AssignmentPlace.center)
          .length,
      assignmentsActiveCenter: activeAssignments
          .where((a) => a.draft.place != AssignmentPlace.home)
          .length,
      assignmentsPaused: _planAssignments
          .where((a) => a.status == AssignmentStatus.paused)
          .length,
      assignmentsCreatedInPeriod: _planAssignments
          .where(
            (a) =>
                a.history.any((h) => h.change == 'created' && inPeriod(h.at)),
          )
          .length,
      sessionsHome:
          _sessions
              .where(
                (s) => s.context == PlayContext.home && inPeriod(s.startedAt),
              )
              .length +
          _homeSessions.where((h) => inPeriod(h.at)).length,
      sessionsCenter: _sessions
          .where(
            (s) =>
                s.context == PlayContext.centerSession && inPeriod(s.startedAt),
          )
          .length,
      devicesActive: guardianLinks.length + 1,
      devicesHome: guardianLinks.length,
      devicesCenterTablets: 1,
      devicesNotSynced: notSynced,
      devicesWithPendingEvents: notSynced > 0 ? 1 : 0,
      rejectedBatches: _auditEntries
          .where((e) => e.action == 'ingest.rejected' && inPeriod(e.at))
          .length,
      unsyncedThresholdHours: _unsyncedThreshold,
      admins: staff(AppRole.admin),
      specialists: staff(AppRole.specialist),
      guardians: staff(AppRole.guardian),
    );
  }

  // --- audit log viewer (FR-AD-06) -----------------------------------------

  static final RegExp _actionFilter = RegExp(r'^[a-z_.]{1,60}$');

  Future<List<AuditRow>> auditLogPage(AuditQuery query) async {
    await _delay();
    _requireAdminRole();
    final prefix = query.actionPrefix;
    if (query.limit < 1 ||
        query.limit > 200 ||
        (prefix != null && !_actionFilter.hasMatch(prefix))) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
    final rows = <AuditRow>[];
    for (var i = _auditEntries.length - 1; i >= 0; i--) {
      final e = _auditEntries[i];
      final id = i + 1;
      if (query.before != null && id >= query.before!) continue;
      if (query.from != null && e.at.isBefore(query.from!)) continue;
      if (query.to != null && !e.at.isBefore(query.to!)) continue;
      if (prefix != null && !e.action.startsWith(prefix)) continue;
      if (query.childId != null && e.childId != query.childId) continue;
      final actor = e.actorId == null ? null : _userMap[e.actorId];
      rows.add(
        AuditRow(
          id: id,
          occurredAt: e.at,
          action: e.action,
          system: e.actorId == null,
          actorName: actor?.displayName,
          actorRoles: actor == null
              ? const []
              : [for (final r in _rolesOf(actor.id)) r.name],
          targetId: e.targetId,
          childId: e.childId,
          childName: e.childId == null
              ? null
              : _childMap[e.childId]?.displayName,
          purpose: e.purpose,
          client: 'dashboard',
        ),
      );
      if (rows.length == query.limit) break;
    }
    return rows;
  }

  // --- retention (BK-091) --------------------------------------------------

  RetentionPolicy _policy() => RetentionPolicy(
    days: {
      for (final t in RetentionDataType.values)
        t: _retentionOverrides[t] ?? demoRetentionDefaults[t]!,
    },
    defaults: demoRetentionDefaults,
    overridden: _retentionOverrides.keys.toSet(),
    deletionEnabled: _retentionDeletionEnabled,
  );

  Future<RetentionPolicy> retentionPolicy() async {
    await _delay();
    _requireAdminRole();
    return _policy();
  }

  Future<RetentionPolicy> updateRetentionPolicy(
    Map<RetentionDataType, int?> days,
  ) async {
    await _delay();
    _requireAdminRole();
    for (final v in days.values) {
      if (v != null && (v < retentionMinDays || v > retentionMaxDays)) {
        throw const BackendException(BackendErrorKind.invalidInput);
      }
    }
    _retentionOverrides
      ..clear()
      ..addEntries([
        for (final e in days.entries)
          if (e.value != null) MapEntry(e.key, e.value!),
      ]);
    _log('center.settings_changed', target: DemoDashboardBackend.centerId);
    return _policy();
  }

  Future<RetentionRun> runRetention({bool dryRun = true}) async {
    await _delay();
    _requireAdminRole();
    if (!dryRun && !_retentionDeletionEnabled) {
      throw const BackendException(
        BackendErrorKind.notAllowed,
        'retention deletion is disabled until D7',
      );
    }
    final policy = _policy();
    final now = _clock();
    bool older(DateTime? t, RetentionDataType type) =>
        t != null && now.difference(t).inDays > policy.days[type]!;
    final deactivated = [
      for (final c in _childMap.values)
        if (c.status == ChildStatus.deactivated) c,
    ];
    int count(RetentionDataType t) => switch (t) {
      RetentionDataType.results =>
        deactivated.where((c) => older(c.lastActivityAt, t)).length,
      RetentionDataType.clinical =>
        deactivated.where((c) => older(c.lastActivityAt, t)).length,
      RetentionDataType.auditLog =>
        _auditEntries.where((e) => older(e.at, t)).length,
      RetentionDataType.exportFiles =>
        _exports.where((e) => older(e.$2, t)).length,
      RetentionDataType.invitations =>
        _invitationList
            .where((i) => i.email != null && older(i.usedAt ?? i.expiresAt, t))
            .length,
      RetentionDataType.notifications || RetentionDataType.communication => 0,
    };
    final items = [
      for (final t in RetentionDataType.values)
        RetentionItem(type: t, days: policy.days[t]!, candidates: count(t)),
    ];
    _log(dryRun ? 'retention.dry_run' : 'retention.executed');
    return RetentionRun(
      dryRun: dryRun,
      deletionEnabled: _retentionDeletionEnabled,
      ranAt: now,
      items: items,
    );
  }

  // --- export on request (NFR-PRIV-07) --------------------------------------

  Future<ChildExport> exportChildData(String childId) async {
    await _delay();
    _requireAdminRole();
    final child = _child(childId);
    _seedResults();
    final now = _clock();
    final expires = now.add(
      Duration(days: _policy().days[RetentionDataType.exportFiles]!),
    );
    final id = _newId('export');
    _exports.add((id, now));
    _log(
      'data.exported',
      target: id,
      child: childId,
      purpose: ClinicalReadPurpose.dataRightsRequest.code,
    );
    String day(DateTime d) => d.toUtc().toIso8601String().substring(0, 10);
    final data = <String, Object?>{
      'exportId': id,
      'format': 'binaa-child-export-1',
      'exportedAt': now.toUtc().toIso8601String(),
      'expiresAt': expires.toUtc().toIso8601String(),
      'notice': 'practice data, not a diagnosis',
      'data': {
        'child': {
          'id': child.id,
          'display_name': child.displayName,
          'birth_year': child.birthYear,
          'birth_month': child.birthMonth,
          'content_locale': child.contentLocale.name,
          'status': child.status.name,
        },
        'guardianLinks': [
          for (final l in _guardianLinkList)
            if (l.childId == childId)
              {'guardianUserId': l.userId, 'linkedAt': day(l.since)},
        ],
        'plans': [
          for (final p in _plans.values)
            if (p.childId == childId)
              {'id': p.id, 'status': p.status.name, 'version': p.versionNo},
        ],
        'assignments': [
          for (final a in _planAssignments)
            if (a.childId == childId)
              {
                'id': a.id,
                'activityId': a.draft.activityId,
                'place': a.draft.place.name,
                'status': a.status.name,
              },
        ],
        'observations': [
          for (final o in _observations)
            if (o.childId == childId)
              {
                'observedOn': day(o.value.observedOn),
                'visibility': o.value.visibility.name,
                'body': o.value.body,
              },
        ],
        'releases': [
          for (final r in _releases)
            if (r.childId == childId)
              {
                'kind': r.value.kind.name,
                'releasedAt': day(r.value.releasedAt),
                'text': {'ar': r.value.text.ar, 'en': r.value.text.en},
              },
        ],
        'playSessions': [
          for (final s in _sessions)
            if (s.childId == childId)
              {
                'id': s.id,
                'activityId': s.activityId,
                'context': s.context.wire,
                'startedAt': s.startedAt.toUtc().toIso8601String(),
                'trials': s.trials.length,
              },
        ],
      },
    };
    return ChildExport(
      exportId: id,
      childId: childId,
      exportedAt: now,
      expiresAt: expires,
      json: const JsonEncoder.withIndent('  ').convert(data),
    );
  }
}
