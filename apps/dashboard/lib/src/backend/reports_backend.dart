/// Admin reports, audit log viewer, retention and data export (BK-088,
/// BK-091), part of [DashboardBackend].
///
/// Admin only, for the admin's own center; the database checks the same
/// rules (`20261221800001_reports_audit.sql`,
/// `20261221800003_retention_export.sql`).
library;

import 'reports_models.dart';

abstract interface class ReportsBackend {
  /// FR-RP-04: counts of the center between [from] and [to] (dates,
  /// inclusive). No clinical data.
  Future<UsageReport> usageReport({
    required DateTime from,
    required DateTime to,
  });

  /// FR-AD-06: audit rows of the center, newest first.
  Future<List<AuditRow>> auditLogPage(AuditQuery query);

  /// BK-091: the retention periods of the center
  /// **[Assumption – pending D7]**.
  Future<RetentionPolicy> retentionPolicy();

  /// Saves the center's periods; null for a type goes back to the
  /// proposal. Throws [BackendErrorKind.invalidInput] for values outside
  /// [retentionMinDays] – [retentionMaxDays].
  Future<RetentionPolicy> updateRetentionPolicy(
    Map<RetentionDataType, int?> days,
  );

  /// Runs the retention job. A dry run counts and removes nothing; a real
  /// run is refused ([BackendErrorKind.notAllowed]) while deletion is off
  /// (until D7).
  Future<RetentionRun> runRetention({bool dryRun = true});

  /// Everything stored about [childId], for a family's request
  /// (NFR-PRIV-07). Audited as `data.exported`.
  Future<ChildExport> exportChildData(String childId);
}
