/// View models of the admin reports (BK-088: FR-RP-04 usage report,
/// FR-AD-06 audit log viewer) and of data retention and export (BK-091,
/// NFR-PRIV-07).
///
/// The usage report holds counts only: no per-skill result, accuracy or
/// clinical text ever reaches these classes (FR-RP-04). Audit rows carry
/// codes and IDs, never clinical text (docs/11 §18, NFR-PRIV-04). Every
/// retention period is **[Assumption – pending D7]**; deletion stays off
/// until D7 is decided.
library;

import 'package:flutter/foundation.dart';

/// Admin usage report of the center for a period (FR-RP-04).
@immutable
class UsageReport {
  const UsageReport({
    required this.from,
    required this.to,
    this.childrenActive = 0,
    this.childrenDeactivated = 0,
    this.childrenDeletionPending = 0,
    this.childrenWithActivePlan = 0,
    this.childrenPlayedInPeriod = 0,
    this.assignmentsActive = 0,
    this.assignmentsActiveHome = 0,
    this.assignmentsActiveCenter = 0,
    this.assignmentsPaused = 0,
    this.assignmentsCreatedInPeriod = 0,
    this.sessionsHome = 0,
    this.sessionsCenter = 0,
    this.devicesActive = 0,
    this.devicesHome = 0,
    this.devicesCenterTablets = 0,
    this.devicesNotSynced = 0,
    this.devicesWithPendingEvents = 0,
    this.rejectedBatches = 0,
    this.unsyncedThresholdHours = 72,
    this.admins = 0,
    this.specialists = 0,
    this.guardians = 0,
  });

  final DateTime from;
  final DateTime to;
  final int childrenActive;
  final int childrenDeactivated;
  final int childrenDeletionPending;
  final int childrenWithActivePlan;
  final int childrenPlayedInPeriod;
  final int assignmentsActive;
  final int assignmentsActiveHome;
  final int assignmentsActiveCenter;
  final int assignmentsPaused;
  final int assignmentsCreatedInPeriod;
  final int sessionsHome;
  final int sessionsCenter;
  final int devicesActive;
  final int devicesHome;
  final int devicesCenterTablets;
  final int devicesNotSynced;
  final int devicesWithPendingEvents;
  final int rejectedBatches;
  final int unsyncedThresholdHours;
  final int admins;
  final int specialists;
  final int guardians;
}

/// One row of the audit log (docs/11 §11.8) as the viewer shows it.
@immutable
class AuditRow {
  const AuditRow({
    required this.id,
    required this.occurredAt,
    required this.action,
    this.system = false,
    this.actorName,
    this.actorRoles = const [],
    this.targetTable,
    this.targetId,
    this.childId,
    this.childName,
    this.purpose,
    this.client,
  });

  /// Increasing id; the viewer pages with it.
  final int id;
  final DateTime occurredAt;

  /// Action code, e.g. `clinical.read`.
  final String action;

  /// Written by a job, not a person.
  final bool system;
  final String? actorName;
  final List<String> actorRoles;
  final String? targetTable;
  final String? targetId;
  final String? childId;

  /// Null once the child is anonymised (docs/11 §17).
  final String? childName;

  /// Purpose code of an admin clinical read (D41).
  final String? purpose;

  /// `app`, `dashboard`, `edge_function`, `ci` or `sql`.
  final String? client;
}

/// Filters of the audit log viewer.
@immutable
class AuditQuery {
  const AuditQuery({
    this.from,
    this.to,
    this.actionPrefix,
    this.childId,
    this.before,
    this.limit = 50,
  });

  final DateTime? from;
  final DateTime? to;

  /// e.g. `auth.` or `clinical.read`; letters, dots and underscores only.
  final String? actionPrefix;
  final String? childId;

  /// Only rows with a smaller id (older); for "load more".
  final int? before;
  final int limit;

  AuditQuery olderThan(int id) => AuditQuery(
    from: from,
    to: to,
    actionPrefix: actionPrefix,
    childId: childId,
    before: id,
    limit: limit,
  );
}

/// Data types of the retention job (BK-091). Every period is
/// **[Assumption – pending D7]**.
enum RetentionDataType {
  /// Play sessions and results of a deactivated child.
  results('results', 'resultsDaysAfterDeactivation'),

  /// Plans and clinical records of a deactivated child.
  clinical('clinical', 'clinicalDaysAfterDeactivation'),
  auditLog('auditLog', 'auditLogDays'),
  exportFiles('exportFiles', 'exportFilesDays'),
  invitations('invitations', 'invitationsDays'),
  notifications('notifications', 'notificationsDays'),

  /// Messages, announcements, appointments, documents and forms (BK-030).
  communication('communication', 'communicationDays');

  const RetentionDataType(this.wire, this.policyKey);

  /// Name in the job result.
  final String wire;

  /// Key in `center_settings.retention`.
  final String policyKey;

  static RetentionDataType? fromWire(Object? value) {
    for (final t in values) {
      if (t.wire == value || t.policyKey == value) return t;
    }
    return null;
  }
}

/// Lowest and highest period a center may set (whole days).
const int retentionMinDays = 1;
const int retentionMaxDays = 3650;

/// The retention periods of the center.
@immutable
class RetentionPolicy {
  const RetentionPolicy({
    required this.days,
    required this.defaults,
    this.overridden = const {},
    this.deletionEnabled = false,
  });

  /// Effective period per type, in days.
  final Map<RetentionDataType, int> days;

  /// Proposed periods **[Assumption – pending D7]**.
  final Map<RetentionDataType, int> defaults;

  /// Types the center set itself.
  final Set<RetentionDataType> overridden;

  /// False until D7 is decided: no run removes anything.
  final bool deletionEnabled;
}

/// One data type of a retention run.
@immutable
class RetentionItem {
  const RetentionItem({
    required this.type,
    required this.days,
    required this.candidates,
  });

  final RetentionDataType type;
  final int days;

  /// Rows (or children, for results and clinical records) past the period.
  final int candidates;
}

/// Result of a retention run.
@immutable
class RetentionRun {
  const RetentionRun({
    required this.dryRun,
    required this.deletionEnabled,
    required this.ranAt,
    required this.items,
  });

  final bool dryRun;
  final bool deletionEnabled;
  final DateTime ranAt;
  final List<RetentionItem> items;
}

/// Everything stored about one child, exported on request (NFR-PRIV-07).
@immutable
class ChildExport {
  const ChildExport({
    required this.exportId,
    required this.childId,
    required this.exportedAt,
    required this.expiresAt,
    required this.json,
  });

  final String exportId;
  final String childId;
  final DateTime exportedAt;
  final DateTime expiresAt;

  /// The export as formatted JSON text.
  final String json;

  /// File name of the download, without names (NFR-PRIV-04).
  String get fileName =>
      'binaa-export-${childId.length > 8 ? childId.substring(0, 8) : childId}-'
      '${exportedAt.toUtc().toIso8601String().substring(0, 10)}.json';
}
