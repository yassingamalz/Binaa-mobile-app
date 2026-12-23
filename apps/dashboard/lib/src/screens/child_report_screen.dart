import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../platform/browser.dart';
import '../reports/child_report.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';

/// Printable report of one child (BK-088, FR-RP-02, FR-RP-05), opened from
/// W07 for the same period. Shows the report as a page; "Print or save as
/// PDF" opens it as a standalone document in a new browser tab.
class ChildReportScreen extends StatefulWidget {
  const ChildReportScreen({super.key, required this.childId, this.weeks = 8});

  final String childId;

  /// Length of the period, as chosen in W07.
  final int weeks;

  @override
  State<ChildReportScreen> createState() => _ChildReportScreenState();
}

class _ChildReportScreenState extends State<ChildReportScreen> {
  Future<ChildReportData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<ChildReportData> _load() async {
    final scope = DashboardScope.of(context);
    final backend = scope.backend;
    final now = scope.now().toUtc();
    final to = DateTime.utc(now.year, now.month, now.day);
    final weeks = widget.weeks.clamp(1, 52);
    final from = weekStartOf(to).subtract(Duration(days: 7 * (weeks - 1)));
    final children = await backend.listAssignedChildren();
    final name =
        children
            .where((c) => c.id == widget.childId)
            .firstOrNull
            ?.displayName ??
        '';
    final results = await backend.childResults(
      widget.childId,
      from: from,
      to: to,
    );
    final releases = await backend.releases(widget.childId);
    return ChildReportData.from(
      childName: name,
      author: scope.session.user?.displayName ?? '',
      generatedAt: scope.now(),
      results: results,
      releases: releases,
    );
  }

  void _print(ChildReportData data) {
    final l = AppLocalizations.of(context);
    final html = childReportHtml(
      data,
      l,
      languageCode: Localizations.localeOf(context).languageCode,
      tokens: BinaaTokens.of(context),
    );
    showMessage(
      context,
      openPrintableHtml(html)
          ? l.dashReportOpenedPrint
          : l.dashReportPrintUnavailable,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<ChildReportData>(
      future: _data,
      onRetry: () => setState(() => _data = _load()),
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l.dashReportTitle,
            subtitle: data.childName,
            leading: IconButton(
              key: const Key('reportBack'),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const BackButtonIcon(),
              onPressed: () => context.go(DashRoutes.results(widget.childId)),
            ),
            actions: [
              FilledButton.icon(
                key: const Key('reportPrint'),
                icon: const Icon(Icons.print_outlined),
                label: Text(l.dashReportPrint),
                onPressed: () => _print(data),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                BinaaSpacing.lg,
                0,
                BinaaSpacing.lg,
                BinaaSpacing.lg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: _ReportPage(data: data),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The report as an on-screen page (same content as the printed one).
class _ReportPage extends StatelessWidget {
  const _ReportPage({required this.data});

  final ChildReportData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final r = data.results;
    final muted = theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted);
    final body = theme.textTheme.bodyMedium?.copyWith(color: tokens.ink);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(
        top: BinaaSpacing.lg,
        bottom: BinaaSpacing.xs,
      ),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          color: tokens.primary,
          fontWeight: BinaaFonts.bold,
        ),
      ),
    );
    return DecoratedBox(
      key: const Key('reportPage'),
      decoration: tokens.cardDecoration(radius: BinaaRadius.sm),
      child: Padding(
        padding: const EdgeInsets.all(BinaaSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.dashReportTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: tokens.primary,
                fontWeight: BinaaFonts.bold,
              ),
            ),
            Text(l.dashReportChildLine(data.childName), style: body),
            Text(
              l.dashReportPeriodLine(
                formatDay(context, r.from),
                formatDay(context, r.to),
              ),
              style: body,
            ),
            Text(
              l.dashReportGeneratedLine(
                formatDay(context, data.generatedAt),
                data.author,
              ),
              key: const Key('reportGenerated'),
              style: muted,
            ),
            const SizedBox(height: BinaaSpacing.md),
            Container(
              key: const Key('reportNotice'),
              padding: const EdgeInsets.all(BinaaSpacing.sm),
              decoration: BoxDecoration(
                color: tokens.surfaceTint,
                border: Border.all(color: tokens.outline),
                borderRadius: const BorderRadius.all(
                  Radius.circular(BinaaRadius.sm),
                ),
              ),
              child: Text(l.dashResultsNotice, style: body),
            ),
            heading(l.dashReportSkills),
            Text(l.dashReportNoOverall, style: muted),
            const SizedBox(height: BinaaSpacing.xs),
            if (r.skills.isEmpty)
              Text(l.dashResultsEmpty, style: body)
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  key: const Key('reportSkills'),
                  columnSpacing: BinaaSpacing.md,
                  headingRowHeight: 40,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 44,
                  columns: [
                    for (final h in reportSkillHeader(l))
                      DataColumn(label: Text(h)),
                  ],
                  rows: [
                    for (final row in r.skills)
                      DataRow(
                        cells: [
                          for (final c in reportSkillCells(l, row))
                            DataCell(Text(c)),
                        ],
                      ),
                  ],
                ),
              ),
            heading(l.dashReportGoals),
            if (r.goals.isEmpty)
              Text(l.dashResultsEmpty, style: body)
            else
              for (final g in r.goals)
                Padding(
                  key: Key('reportGoal_${g.goal.id}'),
                  padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
                  child: Text(
                    '${skillName(l, g.goal.skillId)} · ${reportGoalState(l, g)}'
                    '${g.goal.clinicalText.isEmpty ? '' : ' — ${g.goal.clinicalText}'}',
                    style: body,
                  ),
                ),
            heading(l.dashReportRecommendations),
            if (data.recommendations.isEmpty)
              Text(l.dashReportNoRecommendations, style: body)
            else
              for (final rec in data.recommendations)
                Padding(
                  key: Key('reportRecommendation_${rec.id}'),
                  padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
                  child: Text(
                    '${rec.text.of(code)} (${formatDay(context, rec.releasedAt)})',
                    style: body,
                  ),
                ),
            const SizedBox(height: BinaaSpacing.lg),
            Text(l.dashReportFooter, style: muted),
          ],
        ),
      ),
    );
  }
}
