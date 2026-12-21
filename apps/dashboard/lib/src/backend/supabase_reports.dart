part of 'supabase_backend.dart';

// Admin reports, audit viewer, retention and export on Supabase (BK-088,
// BK-091): the RPCs of 20261221800001_reports_audit.sql and
// 20261221800003_retention_export.sql. Admin rights are checked by the
// database.
//
// [Unverified] Not run against a live project yet (no project until D7).
// The SQL is covered by backend/supabase/tests/sql/80 and 82.

mixin _SupabaseReports on _SupabaseSpecialist {
  String get _center;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  static Map<String, dynamic> _map(Object? v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};

  Future<UsageReport> usageReport({
    required DateTime from,
    required DateTime to,
  }) => _call(() async {
    final r = _map(
      await _db.rpc<dynamic>(
        'admin_usage_report',
        params: {'p_center': _center, 'p_from': _day(from), 'p_to': _day(to)},
      ),
    );
    final children = _map(r['children']);
    final assignments = _map(r['assignments']);
    final sessions = _map(r['sessions']);
    final devices = _map(r['devices']);
    final sync = _map(r['sync']);
    final staff = _map(r['staff']);
    return UsageReport(
      from: from,
      to: to,
      childrenActive: _int(children['active']),
      childrenDeactivated: _int(children['deactivated']),
      childrenDeletionPending: _int(children['deletionPending']),
      childrenWithActivePlan: _int(children['withActivePlan']),
      childrenPlayedInPeriod: _int(children['playedInPeriod']),
      assignmentsActive: _int(assignments['active']),
      assignmentsActiveHome: _int(assignments['activeHome']),
      assignmentsActiveCenter: _int(assignments['activeCenter']),
      assignmentsPaused: _int(assignments['paused']),
      assignmentsCreatedInPeriod: _int(assignments['createdInPeriod']),
      sessionsHome: _int(sessions['home']),
      sessionsCenter: _int(sessions['center']),
      devicesActive: _int(devices['active']),
      devicesHome: _int(devices['home']),
      devicesCenterTablets: _int(devices['centerTablets']),
      devicesNotSynced: _int(devices['notSynced']),
      devicesWithPendingEvents: _int(devices['withPendingEvents']),
      rejectedBatches: _int(sync['rejectedBatches']),
      unsyncedThresholdHours: _int(sync['unsyncedThresholdHours']),
      admins: _int(staff['admins']),
      specialists: _int(staff['specialists']),
      guardians: _int(staff['guardians']),
    );
  });

  Future<List<AuditRow>> auditLogPage(AuditQuery query) => _call(() async {
    final rows = _SupabaseSpecialist._list(
      await _db.rpc<dynamic>(
        'admin_audit_log',
        params: {
          'p_center': _center,
          'p_from': query.from?.toUtc().toIso8601String(),
          'p_to': query.to?.toUtc().toIso8601String(),
          'p_action': query.actionPrefix,
          'p_child': query.childId,
          'p_before': query.before,
          'p_limit': query.limit,
        },
      ),
    );
    return [
      for (final r in rows)
        AuditRow(
          id: _int(r['id']),
          occurredAt:
              _SupabaseSpecialist._at(r['occurredAt']) ?? DateTime.now(),
          action: r['action'] as String? ?? '',
          system: r['actorKind'] == 'system',
          actorName: r['actorName'] as String?,
          actorRoles: [
            for (final role in (r['actorRoles'] as List<dynamic>? ?? const []))
              '$role',
          ],
          targetTable: r['targetTable'] as String?,
          targetId: r['targetId'] as String?,
          childId: r['childId'] as String?,
          childName: r['childName'] as String?,
          purpose: r['purpose'] as String?,
          client: r['client'] as String?,
        ),
    ];
  });

  static RetentionPolicy _policy(Map<String, dynamic> r) {
    Map<RetentionDataType, int> days(Object? json) => {
      for (final e in _map(json).entries)
        ?RetentionDataType.fromWire(e.key): _int(e.value),
    };
    return RetentionPolicy(
      days: days(r['policy']),
      defaults: days(r['defaults']),
      overridden: days(r['overrides']).keys.toSet(),
      deletionEnabled: r['deletionEnabled'] == true,
    );
  }

  Future<RetentionPolicy> retentionPolicy() => _call(() async {
    return _policy(
      _map(
        await _db.rpc<dynamic>(
          'admin_retention_policy',
          params: {'p_center': _center},
        ),
      ),
    );
  });

  Future<RetentionPolicy> updateRetentionPolicy(
    Map<RetentionDataType, int?> days,
  ) => _call(() async {
    return _policy(
      _map(
        await _db.rpc<dynamic>(
          'admin_set_retention_policy',
          params: {
            'p_center': _center,
            'p_policy': {
              for (final e in days.entries) e.key.policyKey: e.value,
            },
          },
        ),
      ),
    );
  });

  Future<RetentionRun> runRetention({bool dryRun = true}) => _call(() async {
    final r = _map(
      await _db.rpc<dynamic>(
        'run_retention',
        params: {'p_center': _center, 'p_dry_run': dryRun},
      ),
    );
    return RetentionRun(
      dryRun: r['dryRun'] != false,
      deletionEnabled: r['deletionEnabled'] == true,
      ranAt: _SupabaseSpecialist._at(r['ranAt']) ?? DateTime.now(),
      items: [
        for (final i in _SupabaseSpecialist._list(r['items']))
          if (RetentionDataType.fromWire(i['dataType']) case final t?)
            RetentionItem(
              type: t,
              days: _int(i['days']),
              candidates: _int(i['candidates']),
            ),
      ],
    );
  });

  Future<ChildExport> exportChildData(String childId) => _call(() async {
    final r = _map(
      await _db.rpc<dynamic>(
        'admin_export_child_data',
        params: {'p_child': childId},
      ),
    );
    return ChildExport(
      exportId: r['exportId'] as String? ?? '',
      childId: childId,
      exportedAt: _SupabaseSpecialist._at(r['exportedAt']) ?? DateTime.now(),
      expiresAt: _SupabaseSpecialist._at(r['expiresAt']) ?? DateTime.now(),
      json: const JsonEncoder.withIndent('  ').convert(r),
    );
  });
}
