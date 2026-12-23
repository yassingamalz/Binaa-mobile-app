import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import '../platform/browser.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// Tabs of the admin reports page.
enum ReportsTab { usage, audit, data }

/// Admin reports and data (BK-088, BK-091): the usage report (FR-RP-04),
/// the audit log viewer (FR-AD-06) and retention with export on request
/// (NFR-PRIV-07, periods [Assumption – pending D7]).
class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key, this.tab = ReportsTab.usage});

  final ReportsTab tab;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l.dashReportsTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: BinaaSpacing.lg),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<ReportsTab>(
              key: const Key('reportsTabs'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ReportsTab.usage,
                  icon: const Icon(Icons.bar_chart_outlined),
                  label: Text(l.dashTabUsage),
                ),
                ButtonSegment(
                  value: ReportsTab.audit,
                  icon: const Icon(Icons.history_outlined),
                  label: Text(l.dashTabAudit),
                ),
                ButtonSegment(
                  value: ReportsTab.data,
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(l.dashTabData),
                ),
              ],
              selected: {tab},
              onSelectionChanged: (s) => context.go(switch (s.first) {
                ReportsTab.usage => DashRoutes.reports,
                ReportsTab.audit => DashRoutes.audit,
                ReportsTab.data => DashRoutes.dataRetention,
              }),
            ),
          ),
        ),
        const SizedBox(height: BinaaSpacing.md),
        Expanded(
          child: switch (tab) {
            ReportsTab.usage => const _UsageTab(),
            ReportsTab.audit => const _AuditTab(),
            ReportsTab.data => const _DataTab(),
          },
        ),
      ],
    );
  }
}

const _periodDays = [7, 30, 90];

Widget _periodPicker(
  BuildContext context,
  int days,
  ValueChanged<int> onChanged, {
  required Key key,
}) {
  final l = AppLocalizations.of(context);
  return SegmentedButton<int>(
    key: key,
    showSelectedIcon: false,
    segments: [
      for (final d in _periodDays)
        ButtonSegment(value: d, label: Text(l.dashLastDays(d))),
    ],
    selected: {days},
    onSelectionChanged: (s) => onChanged(s.first),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(BinaaSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.primary),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}

// --- usage (FR-RP-04) -------------------------------------------------------

class _UsageTab extends StatefulWidget {
  const _UsageTab();

  @override
  State<_UsageTab> createState() => _UsageTabState();
}

class _UsageTabState extends State<_UsageTab> {
  int _days = 30;
  Future<UsageReport>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= _load();
  }

  Future<UsageReport> _load() {
    final scope = DashboardScope.of(context);
    final now = scope.now().toUtc();
    final to = DateTime.utc(now.year, now.month, now.day);
    return scope.backend.usageReport(
      from: to.subtract(Duration(days: _days - 1)),
      to: to,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<UsageReport>(
      future: _report,
      onRetry: () => setState(() => _report = _load()),
      builder: (context, r) {
        Widget figure(String key, String label, int value) =>
            _Figure(key: Key('usage_$key'), label: label, value: value);
        return ListView(
          key: const Key('usageReport'),
          padding: const EdgeInsets.fromLTRB(
            BinaaSpacing.lg,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.lg,
          ),
          children: [
            _Notice(l.dashUsageNotice, key: const Key('usageNotice')),
            const SizedBox(height: BinaaSpacing.md),
            Wrap(
              spacing: BinaaSpacing.md,
              runSpacing: BinaaSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _periodPicker(context, _days, (d) {
                  setState(() {
                    _days = d;
                    _report = _load();
                  });
                }, key: const Key('usagePeriod')),
                Text(
                  '${formatDay(context, r.from)} – ${formatDay(context, r.to)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: BinaaSpacing.md),
            _FigureCard(
              title: l.dashUsageChildren,
              icon: Icons.child_care_outlined,
              figures: [
                figure('childrenActive', l.dashUsageActive, r.childrenActive),
                figure(
                  'childrenPlan',
                  l.dashUsageWithPlan,
                  r.childrenWithActivePlan,
                ),
                figure(
                  'childrenPlayed',
                  l.dashUsagePlayed,
                  r.childrenPlayedInPeriod,
                ),
                figure(
                  'childrenDeactivated',
                  l.dashUsageDeactivated,
                  r.childrenDeactivated,
                ),
                figure(
                  'childrenDeletion',
                  l.dashUsageDeletionPending,
                  r.childrenDeletionPending,
                ),
              ],
            ),
            const SizedBox(height: BinaaSpacing.md),
            _FigureCard(
              title: l.dashUsageAssignments,
              icon: Icons.assignment_outlined,
              figures: [
                figure(
                  'assignmentsHome',
                  l.dashUsageActiveHome,
                  r.assignmentsActiveHome,
                ),
                figure(
                  'assignmentsCenter',
                  l.dashUsageActiveCenter,
                  r.assignmentsActiveCenter,
                ),
                figure(
                  'assignmentsPaused',
                  l.dashUsagePaused,
                  r.assignmentsPaused,
                ),
                figure(
                  'assignmentsCreated',
                  l.dashUsageCreated,
                  r.assignmentsCreatedInPeriod,
                ),
              ],
            ),
            const SizedBox(height: BinaaSpacing.md),
            _FigureCard(
              title: l.dashUsageSessions,
              icon: Icons.play_circle_outline,
              figures: [
                figure('sessionsHome', l.dashPlaceHome, r.sessionsHome),
                figure('sessionsCenter', l.dashPlaceCenter, r.sessionsCenter),
              ],
            ),
            const SizedBox(height: BinaaSpacing.md),
            _FigureCard(
              title: l.dashUsageDevices,
              icon: Icons.devices_outlined,
              figures: [
                figure(
                  'devicesActive',
                  l.dashUsageDevicesActive,
                  r.devicesActive,
                ),
                figure('devicesHome', l.dashUsageDevicesHome, r.devicesHome),
                figure(
                  'devicesCenter',
                  l.dashUsageDevicesCenter,
                  r.devicesCenterTablets,
                ),
                figure(
                  'devicesNotSynced',
                  l.dashUsageNotSynced('${r.unsyncedThresholdHours}'),
                  r.devicesNotSynced,
                ),
                figure(
                  'devicesPending',
                  l.dashUsagePending,
                  r.devicesWithPendingEvents,
                ),
                figure('rejected', l.dashUsageRejected, r.rejectedBatches),
              ],
            ),
            const SizedBox(height: BinaaSpacing.md),
            _FigureCard(
              title: l.dashUsageStaff,
              icon: Icons.badge_outlined,
              figures: [
                figure('admins', roleLabel(l, AppRole.admin), r.admins),
                figure(
                  'specialists',
                  roleLabel(l, AppRole.specialist),
                  r.specialists,
                ),
                figure(
                  'guardians',
                  roleLabel(l, AppRole.guardian),
                  r.guardians,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _FigureCard extends StatelessWidget {
  const _FigureCard({
    required this.title,
    required this.icon,
    required this.figures,
  });

  final String title;
  final IconData icon;
  final List<Widget> figures;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: title,
    icon: icon,
    child: Wrap(
      spacing: BinaaSpacing.md,
      runSpacing: BinaaSpacing.md,
      children: figures,
    ),
  );
}

/// A count with its label (no charts, no colour-only meaning).
class _Figure extends StatelessWidget {
  const _Figure({super.key, required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return Container(
      width: 200,
      padding: const EdgeInsets.all(BinaaSpacing.sm),
      decoration: BoxDecoration(
        border: Border.all(color: tokens.outline),
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: tokens.ink,
              fontWeight: BinaaFonts.bold,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

// --- audit log (FR-AD-06) ----------------------------------------------------

/// Filters of the viewer: label and action prefix (docs/11 §18 codes).
List<(String, String?)> auditFilters(AppLocalizations l) => [
  (l.dashAuditAll, null),
  (l.dashAuditSignIn, 'auth.'),
  (l.dashAuditClinicalRead, 'clinical.read'),
  (l.dashAuditProfileOpened, 'profile.opened'),
  (l.dashAuditAccounts, 'membership.'),
  (l.dashAuditInvitations, 'invitation.'),
  (l.dashAuditChildren, 'child.'),
  (l.dashAuditGuardians, 'guardian.'),
  (l.dashAuditConsent, 'consent.'),
  (l.dashAuditPlans, 'plan.'),
  (l.dashAuditAssignments, 'assignment.'),
  (l.dashAuditReleases, 'release.'),
  (l.dashAuditContent, 'content.'),
  (l.dashAuditSettings, 'settings.'),
  (l.dashAuditData, 'data.'),
  (l.dashAuditRetention, 'retention.'),
];

String _purposeLabel(AppLocalizations l, String? code) {
  for (final p in ClinicalReadPurpose.values) {
    if (p.code == code) {
      return switch (p) {
        ClinicalReadPurpose.caseReview => l.dashPurposeCaseReview,
        ClinicalReadPurpose.specialistAbsence => l.dashPurposeSpecialistAbsence,
        ClinicalReadPurpose.guardianRequest => l.dashPurposeGuardianRequest,
        ClinicalReadPurpose.qualityReview => l.dashPurposeQualityReview,
        ClinicalReadPurpose.safeguarding => l.dashPurposeSafeguarding,
        ClinicalReadPurpose.dataRightsRequest => l.dashPurposeDataRights,
        ClinicalReadPurpose.other => l.dashPurposeOther,
      };
    }
  }
  return code == null ? '–' : l.dashPurposeOther;
}

String _clientLabel(AppLocalizations l, String? client) => switch (client) {
  'app' => l.dashAuditClientApp,
  'dashboard' => l.dashAuditClientDashboard,
  null => '–',
  _ => l.dashAuditClientServer,
};

class _AuditTab extends StatefulWidget {
  const _AuditTab();

  @override
  State<_AuditTab> createState() => _AuditTabState();
}

class _AuditTabState extends State<_AuditTab> {
  int _days = 30;
  String? _prefix;
  final List<AuditRow> _rows = [];
  bool _loading = false;
  bool _more = false;
  Object? _error;
  static const _page = 50;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rows.isEmpty && !_loading && _error == null) _reload();
  }

  AuditQuery get _query {
    final now = DashboardScope.of(context).now();
    return AuditQuery(
      from: now.subtract(Duration(days: _days)),
      actionPrefix: _prefix,
      limit: _page,
    );
  }

  Future<void> _fetch(AuditQuery q, {required bool append}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await DashboardScope.of(context).backend.auditLogPage(q);
      if (!mounted) return;
      setState(() {
        if (!append) _rows.clear();
        _rows.addAll(rows);
        _more = rows.length == q.limit;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _reload() => _fetch(_query, append: false);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final filters = auditFilters(l);
    if (_error != null && _rows.isEmpty) {
      return ErrorPanel(error: _error!, onRetry: _reload);
    }
    return ListView(
      key: const Key('auditLog'),
      padding: const EdgeInsets.fromLTRB(
        BinaaSpacing.lg,
        0,
        BinaaSpacing.lg,
        BinaaSpacing.lg,
      ),
      children: [
        _Notice(l.dashAuditHelp, icon: Icons.lock_outline),
        const SizedBox(height: BinaaSpacing.md),
        Wrap(
          spacing: BinaaSpacing.md,
          runSpacing: BinaaSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l.dashAuditFilter, style: theme.textTheme.labelLarge),
            DropdownButton<int>(
              key: const Key('auditFilter'),
              value: filters.indexWhere((f) => f.$2 == _prefix),
              items: [
                for (var i = 0; i < filters.length; i++)
                  DropdownMenuItem(
                    key: Key('auditFilter_$i'),
                    value: i,
                    child: Text(filters[i].$1),
                  ),
              ],
              onChanged: (i) {
                if (i == null) return;
                _prefix = filters[i].$2;
                _reload();
              },
            ),
            _periodPicker(context, _days, (d) {
              _days = d;
              _reload();
            }, key: const Key('auditPeriod')),
          ],
        ),
        const SizedBox(height: BinaaSpacing.md),
        SectionCard(
          title: l.dashTabAudit,
          icon: Icons.history_outlined,
          child: _rows.isEmpty
              ? (_loading
                    ? const Center(child: CircularProgressIndicator())
                    : EmptyState(
                        icon: Icons.history_outlined,
                        message: l.dashAuditEmpty,
                      ))
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    key: const Key('auditTable'),
                    columnSpacing: BinaaSpacing.md,
                    headingRowHeight: 40,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 56,
                    columns: [
                      DataColumn(label: Text(l.dashAuditColTime)),
                      DataColumn(label: Text(l.dashAuditColActor)),
                      DataColumn(label: Text(l.dashAuditColAction)),
                      DataColumn(label: Text(l.dashAuditColChild)),
                      DataColumn(label: Text(l.dashAuditColPurpose)),
                      DataColumn(label: Text(l.dashAuditColClient)),
                    ],
                    rows: [
                      for (final r in _rows)
                        DataRow(
                          key: ValueKey('audit_${r.id}'),
                          cells: [
                            DataCell(
                              Text(formatDayTime(context, r.occurredAt)),
                            ),
                            DataCell(
                              Text(
                                r.system
                                    ? l.dashAuditSystem
                                    : (r.actorName ?? '–'),
                              ),
                            ),
                            DataCell(
                              Text(
                                auditActionLabel(l, r.action),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.ink,
                                  fontWeight: BinaaFonts.semiBold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                r.childId == null
                                    ? '–'
                                    : (r.childName ?? l.dashAuditChildRemoved),
                              ),
                            ),
                            DataCell(
                              Text(
                                r.purpose == null
                                    ? '–'
                                    : _purposeLabel(l, r.purpose),
                              ),
                            ),
                            DataCell(Text(_clientLabel(l, r.client))),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
        if (_more) ...[
          const SizedBox(height: BinaaSpacing.sm),
          Align(
            child: OutlinedButton(
              key: const Key('auditMore'),
              onPressed: _loading
                  ? null
                  : () => _fetch(_query.olderThan(_rows.last.id), append: true),
              child: Text(l.dashAuditLoadMore),
            ),
          ),
        ],
      ],
    );
  }
}

// --- retention and export (BK-091) -------------------------------------------

String retentionLabel(AppLocalizations l, RetentionDataType t) => switch (t) {
  RetentionDataType.results => l.dashRetentionResults,
  RetentionDataType.clinical => l.dashRetentionClinical,
  RetentionDataType.auditLog => l.dashRetentionAudit,
  RetentionDataType.exportFiles => l.dashRetentionExports,
  RetentionDataType.invitations => l.dashRetentionInvitations,
  RetentionDataType.notifications => l.dashRetentionNotifications,
  RetentionDataType.communication => l.commRetention,
};

class _DataTab extends StatefulWidget {
  const _DataTab();

  @override
  State<_DataTab> createState() => _DataTabState();
}

class _DataTabState extends State<_DataTab> {
  Future<(RetentionPolicy, List<ChildSummary>)>? _data;
  final Map<RetentionDataType, TextEditingController> _fields = {
    for (final t in RetentionDataType.values) t: TextEditingController(),
  };
  RetentionRun? _run;
  String? _exportChild;
  ChildExport? _export;
  bool _invalid = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<(RetentionPolicy, List<ChildSummary>)> _load() async {
    final backend = DashboardScope.of(context).backend;
    final policy = await backend.retentionPolicy();
    final children = await backend.listCenterChildren();
    _fill(policy);
    return (policy, children);
  }

  void _fill(RetentionPolicy p) {
    for (final t in RetentionDataType.values) {
      _fields[t]!.text = p.overridden.contains(t) ? '${p.days[t]}' : '';
    }
  }

  Future<void> _save() async {
    final values = <RetentionDataType, int?>{};
    for (final t in RetentionDataType.values) {
      final text = _fields[t]!.text.trim();
      if (text.isEmpty) {
        values[t] = null;
        continue;
      }
      final v = int.tryParse(westernDigits(text));
      if (v == null || v < retentionMinDays || v > retentionMaxDays) {
        setState(() => _invalid = true);
        return;
      }
      values[t] = v;
    }
    setState(() => _invalid = false);
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final ok = await runAction(context, () async {
      final p = await backend.updateRetentionPolicy(values);
      _fill(p);
    }, done: l.dashRetentionSaved);
    if (ok && mounted) setState(() => _data = _load());
  }

  Future<void> _dryRun() async {
    final backend = DashboardScope.of(context).backend;
    await runAction(context, () async {
      final run = await backend.runRetention();
      if (mounted) setState(() => _run = run);
    });
  }

  Future<void> _doExport() async {
    final child = _exportChild;
    if (child == null) return;
    final backend = DashboardScope.of(context).backend;
    await runAction(context, () async {
      final e = await backend.exportChildData(child);
      if (mounted) setState(() => _export = e);
    });
  }

  Future<void> _download(ChildExport e) async {
    final l = AppLocalizations.of(context);
    if (downloadTextFile(e.fileName, e.json, 'application/json')) return;
    await Clipboard.setData(ClipboardData(text: e.json));
    if (mounted) showMessage(context, l.dashExportCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted);
    return Loader<(RetentionPolicy, List<ChildSummary>)>(
      future: _data,
      onRetry: () => setState(() => _data = _load()),
      builder: (context, data) {
        final (policy, children) = data;
        return ListView(
          key: const Key('dataRetention'),
          padding: const EdgeInsets.fromLTRB(
            BinaaSpacing.lg,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.lg,
          ),
          children: [
            _Notice(
              l.dashRetentionPending,
              key: const Key('retentionPending'),
              icon: Icons.gavel_outlined,
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              key: const Key('retentionPolicy'),
              title: l.dashRetentionTitle,
              icon: Icons.schedule_outlined,
              trailing: policy.deletionEnabled
                  ? null
                  : StatusChip(
                      l.dashRetentionDeletionOff,
                      tone: ChipTone.attention,
                      icon: Icons.block,
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final t in RetentionDataType.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  retentionLabel(l, t),
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: tokens.ink,
                                  ),
                                ),
                                Text(
                                  l.dashRetentionProposal(
                                    '${policy.defaults[t] ?? '–'}',
                                  ),
                                  style: muted,
                                ),
                              ],
                            ),
                          ),
                          if (policy.overridden.contains(t)) ...[
                            StatusChip(
                              l.dashRetentionCenterValue,
                              tone: ChipTone.brand,
                            ),
                            const SizedBox(width: BinaaSpacing.sm),
                          ],
                          SizedBox(
                            width: 140,
                            child: TextField(
                              key: Key('retention_${t.wire}'),
                              controller: _fields[t],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l.dashRetentionDays,
                                hintText: '${policy.days[t] ?? ''}',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_invalid)
                    Text(
                      l.dashRetentionInvalid,
                      key: const Key('retentionInvalid'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.error,
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton(
                      key: const Key('retentionSave'),
                      onPressed: _save,
                      child: Text(l.dashRetentionSave),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              key: const Key('retentionRun'),
              title: l.dashRetentionRunTitle,
              icon: Icons.fact_check_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.dashRetentionRunHelp, style: muted),
                  const SizedBox(height: BinaaSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      key: const Key('retentionDryRun'),
                      icon: const Icon(Icons.play_arrow_outlined),
                      label: Text(l.dashRetentionRunAction),
                      onPressed: _dryRun,
                    ),
                  ),
                  if (_run case final run?) ...[
                    const SizedBox(height: BinaaSpacing.sm),
                    Text(
                      l.dashRetentionRunDone(formatDayTime(context, run.ranAt)),
                      key: const Key('retentionRunDone'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.ink,
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        key: const Key('retentionItems'),
                        columns: [
                          DataColumn(label: Text(l.dashRetentionTitle)),
                          DataColumn(
                            label: Text(l.dashRetentionDays),
                            numeric: true,
                          ),
                          DataColumn(
                            label: Text(l.dashRetentionCandidates),
                            numeric: true,
                          ),
                        ],
                        rows: [
                          for (final i in run.items)
                            DataRow(
                              key: ValueKey('retentionItem_${i.type.wire}'),
                              cells: [
                                DataCell(Text(retentionLabel(l, i.type))),
                                DataCell(Text('${i.days}')),
                                DataCell(Text('${i.candidates}')),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              key: const Key('exportCard'),
              title: l.dashExportTitle,
              icon: Icons.download_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.dashExportHelp, style: muted),
                  const SizedBox(height: BinaaSpacing.sm),
                  Wrap(
                    spacing: BinaaSpacing.md,
                    runSpacing: BinaaSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l.dashExportChild,
                        style: theme.textTheme.labelLarge,
                      ),
                      DropdownButton<String>(
                        key: const Key('exportChild'),
                        value: _exportChild,
                        hint: Text(l.dashExportChild),
                        items: [
                          for (final c in children)
                            DropdownMenuItem(
                              key: Key('exportChild_${c.id}'),
                              value: c.id,
                              child: Text(c.displayName),
                            ),
                        ],
                        onChanged: (v) => setState(() {
                          _exportChild = v;
                          _export = null;
                        }),
                      ),
                      FilledButton.tonalIcon(
                        key: const Key('exportAction'),
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(l.dashExportAction),
                        onPressed: _exportChild == null ? null : _doExport,
                      ),
                    ],
                  ),
                  if (_export case final e?) ...[
                    const SizedBox(height: BinaaSpacing.sm),
                    Text(
                      l.dashExportReady(formatDay(context, e.expiresAt)),
                      key: const Key('exportReady'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: BinaaSpacing.xs),
                    Wrap(
                      spacing: BinaaSpacing.sm,
                      children: [
                        FilledButton.icon(
                          key: const Key('exportDownload'),
                          icon: const Icon(Icons.save_alt_outlined),
                          label: Text(l.dashExportDownload),
                          onPressed: () => _download(e),
                        ),
                        OutlinedButton.icon(
                          key: const Key('exportCopy'),
                          icon: const Icon(Icons.copy_outlined),
                          label: Text(l.dashExportCopy),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: e.json),
                            );
                            if (context.mounted) {
                              showMessage(context, l.dashExportCopied);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
