import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../router.dart';
import '../scope.dart';
import '../tools/specialist_support.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';
import '../widgets/parent_said.dart';

/// W07 – progress and results (BK-072; FR-MON-02 – FR-MON-05, FR-RA-03 –
/// FR-RA-07, FR-RA-09, FR-RP-01, FR-RP-05).
///
/// Per skill (primary and secondary apart) with home / center and source;
/// independent and assisted always as two values; no total across skills;
/// a weekly trend with plan-version and difficulty marks; goals with their
/// criteria status and the assignments feeding them; home adherence
/// ("2 of 3", parent reports apart); observations of the period; drill-down
/// to sessions and trials. Labelled practice results, never a diagnosis.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.childId});

  final String childId;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _Data {
  const _Data(this.name, this.results, this.observations);

  final String name;
  final ChildResults results;
  final List<ClinicalObservation> observations;
}

class _ResultsScreenState extends State<ResultsScreen> {
  static const _periods = [4, 8, 12];
  int _weeks = 8;
  PlayContext? _context;
  Future<_Data>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  (DateTime, DateTime) get _range {
    final now = DashboardScope.of(context).now().toUtc();
    final to = DateTime.utc(now.year, now.month, now.day);
    final from = weekStartOf(to).subtract(Duration(days: 7 * (_weeks - 1)));
    return (from, to);
  }

  Future<_Data> _load() async {
    final backend = DashboardScope.of(context).backend;
    final (from, to) = _range;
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
      context: _context,
    );
    final observations = [
      for (final o in await backend.observations(widget.childId))
        if (!o.observedOn.isBefore(from) &&
            !o.observedOn.isAfter(to.add(const Duration(days: 1))))
          o,
    ];
    return _Data(name, results, observations);
  }

  void _reload() => setState(() {
    _data = _load();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final back = IconButton(
      key: const Key('resultsBack'),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      icon: const BackButtonIcon(),
      onPressed: () => context.go(DashRoutes.child(widget.childId)),
    );
    return Loader<_Data>(
      future: _data,
      onRetry: _reload,
      builder: (context, data) {
        final r = data.results;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: l.dashResultsTitle,
              subtitle: l.dashResultsSubtitle(
                data.name,
                formatDay(context, r.from),
                formatDay(context, r.to),
              ),
              leading: back,
              actions: [
                OutlinedButton.icon(
                  key: const Key('resultsReport'),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(l.dashReportAction),
                  onPressed: () => context.go(
                    DashRoutes.report(widget.childId, weeks: _weeks),
                  ),
                ),
                FilledButton.tonalIcon(
                  key: const Key('resultsUpdatePlan'),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(l.dashUpdatePlan),
                  onPressed: () => context.go(DashRoutes.plan(widget.childId)),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  BinaaSpacing.lg,
                  0,
                  BinaaSpacing.lg,
                  BinaaSpacing.lg,
                ),
                children: [
                  _Notice(text: l.dashResultsNotice),
                  const SizedBox(height: BinaaSpacing.md),
                  _filters(l),
                  const SizedBox(height: BinaaSpacing.md),
                  _SkillsCard(
                    rows: r.skills,
                    onSessions: (skill) => _openSessions(skill, r),
                  ),
                  const SizedBox(height: BinaaSpacing.md),
                  _TrendCard(results: r),
                  const SizedBox(height: BinaaSpacing.md),
                  _GoalsCard(goals: r.goals, childId: widget.childId),
                  const SizedBox(height: BinaaSpacing.md),
                  _AdherenceCard(adherence: r.adherence),
                  const SizedBox(height: BinaaSpacing.md),
                  _ObservationsCard(observations: data.observations),
                  const SizedBox(height: BinaaSpacing.md),
                  // BK-089: suggestions and AI support, staff-only.
                  SpecialistSupportSection(
                    childId: widget.childId,
                    results: r,
                    onChanged: _reload,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _filters(AppLocalizations l) => Wrap(
    spacing: BinaaSpacing.md,
    runSpacing: BinaaSpacing.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(l.dashPeriodLabel, style: Theme.of(context).textTheme.labelLarge),
      SegmentedButton<int>(
        key: const Key('resultsPeriod'),
        segments: [
          for (final w in _periods)
            ButtonSegment(value: w, label: Text(l.dashPeriodWeeks(w))),
        ],
        selected: {_weeks},
        onSelectionChanged: (s) {
          _weeks = s.first;
          _reload();
        },
      ),
      SegmentedButton<String>(
        key: const Key('resultsContext'),
        segments: [
          ButtonSegment(value: 'all', label: Text(l.dashContextAll)),
          ButtonSegment(value: 'home', label: Text(l.dashPlaceHome)),
          ButtonSegment(value: 'center', label: Text(l.dashPlaceCenter)),
        ],
        selected: {
          switch (_context) {
            null => 'all',
            PlayContext.home => 'home',
            PlayContext.centerSession => 'center',
          },
        },
        onSelectionChanged: (s) {
          _context = switch (s.first) {
            'home' => PlayContext.home,
            'center' => PlayContext.centerSession,
            _ => null,
          };
          _reload();
        },
      ),
    ],
  );

  Future<void> _openSessions(String skillId, ChildResults r) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _SessionsDialog(
        childId: widget.childId,
        skillId: skillId,
        from: r.from,
        to: r.to,
        placeFilter: _context,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      key: const Key('resultsNotice'),
      padding: const EdgeInsets.all(BinaaSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: tokens.primary),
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

String _sourceLabel(AppLocalizations l, ResultSource s) => switch (s) {
  ResultSource.game => l.dashSourceGame,
  ResultSource.parentReport => l.dashSourceParentReport,
  ResultSource.specialistObservation => l.dashSourceObservation,
};

String _countPct(AppLocalizations l, int count, int? pct) =>
    pct == null ? '$count' : l.dashCountPct('$count', '$pct');

class _SkillsCard extends StatelessWidget {
  const _SkillsCard({required this.rows, required this.onSessions});

  final List<SkillResultRow> rows;
  final ValueChanged<String> onSessions;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final help = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: tokens.inkMuted);
    return SectionCard(
      key: const Key('resultsSkills'),
      title: l.dashSkillsSection,
      icon: Icons.insights_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.dashSkillsHelp, style: help),
          const SizedBox(height: BinaaSpacing.sm),
          if (rows.isEmpty)
            EmptyState(
              icon: Icons.insights_outlined,
              message: l.dashResultsEmpty,
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: BinaaSpacing.sm,
                horizontalMargin: BinaaSpacing.xs,
                headingRowHeight: 40,
                dataRowMinHeight: 40,
                dataRowMaxHeight: 48,
                columns: [
                  DataColumn(label: Text(l.dashColSkill)),
                  DataColumn(label: Text(l.dashColRole)),
                  DataColumn(label: Text(l.dashColContext)),
                  DataColumn(label: Text(l.dashColSource)),
                  DataColumn(label: Text(l.dashColDays), numeric: true),
                  DataColumn(label: Text(l.dashColTrials), numeric: true),
                  DataColumn(label: Text(l.dashColIndependent), numeric: true),
                  DataColumn(label: Text(l.dashColAssisted), numeric: true),
                  DataColumn(label: Text(l.dashColHints), numeric: true),
                  DataColumn(label: Text(l.dashColCompleted), numeric: true),
                  const DataColumn(label: SizedBox.shrink()),
                ],
                rows: [
                  for (final r in rows)
                    DataRow(
                      key: ValueKey(
                        'row_${r.skillId}_${r.role.wire}_${r.context.wire}_'
                        '${r.source.wire}_${r.freePractice}',
                      ),
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SkillChip(r.skillId),
                              if (r.freePractice) ...[
                                const SizedBox(width: BinaaSpacing.xs),
                                StatusChip(l.dashFreePracticeTag),
                              ],
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            r.role == SkillRole.primary
                                ? l.dashRolePrimary
                                : l.dashRoleSecondary,
                          ),
                        ),
                        DataCell(Text(contextLabel(l, r.context))),
                        DataCell(Text(_sourceLabel(l, r.source))),
                        DataCell(Text('${r.daysPractised}')),
                        DataCell(Text(r.trials == 0 ? '–' : '${r.trials}')),
                        DataCell(
                          Text(
                            r.trials == 0
                                ? '–'
                                : _countPct(
                                    l,
                                    r.correctIndependent,
                                    r.independentPct,
                                  ),
                          ),
                        ),
                        DataCell(
                          Text(
                            r.trials == 0
                                ? '–'
                                : _countPct(
                                    l,
                                    r.correctAssisted,
                                    r.assistedPct,
                                  ),
                          ),
                        ),
                        DataCell(Text(r.trials == 0 ? '–' : '${r.hints}')),
                        DataCell(Text('${r.activitiesCompleted}')),
                        DataCell(
                          r.source == ResultSource.game &&
                                  r.role == SkillRole.primary
                              ? TextButton(
                                  key: Key(
                                    'sessions_${r.skillId}_${r.context.wire}',
                                  ),
                                  onPressed: () => onSessions(r.skillId),
                                  child: Text(l.dashSessionsAction),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TrendCard extends StatefulWidget {
  const _TrendCard({required this.results});

  final ChildResults results;

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  String? _skill;

  /// " (title)" of the activity of a mark, when the results name it.
  String _markerTitle(BuildContext context, TimelineMarker m) {
    final a = [
      for (final g in widget.results.goals) ...g.assignments,
      for (final h in widget.results.adherence) h.assignment,
    ].where((a) => m.activityId != null && a.activityId == m.activityId);
    if (a.isEmpty) return '';
    return ' (${activityTitle(context, a.first.title, engineId: a.first.engineId)})';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final r = widget.results;
    final skills = r.trendSkills;
    final skill = skills.contains(_skill)
        ? _skill!
        : (skills.isEmpty ? null : skills.first);
    final weeks = <DateTime>[
      for (
        var w = weekStartOf(r.from);
        !w.isAfter(r.to);
        w = w.add(const Duration(days: 7))
      )
        w,
    ];
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: tokens.inkMuted);
    return SectionCard(
      key: const Key('resultsTrend'),
      title: l.dashTrendSection,
      icon: Icons.show_chart,
      trailing: skills.isEmpty
          ? null
          : DropdownButton<String>(
              key: const Key('trendSkill'),
              value: skill,
              items: [
                for (final s in skills)
                  DropdownMenuItem(value: s, child: Text(skillName(l, s))),
              ],
              onChanged: (v) => setState(() => _skill = v),
            ),
      child: skill == null
          ? EmptyState(icon: Icons.show_chart, message: l.dashResultsEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.dashTrendHelp, style: small),
                const SizedBox(height: BinaaSpacing.sm),
                SizedBox(
                  height: 190,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final w in weeks)
                        Expanded(
                          child: _WeekBars(
                            week: w,
                            points: [
                              for (final p in r.trend)
                                if (p.skillId == skill &&
                                    weekStartOf(p.weekStart) == w)
                                  p,
                            ],
                            marked: r.markers.any(
                              (m) => weekStartOf(m.at.toUtc()) == w,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: BinaaSpacing.sm),
                Wrap(
                  spacing: BinaaSpacing.lg,
                  children: [
                    Text(l.dashTrendLegendIndependent, style: small),
                    Text(l.dashTrendLegendAssisted, style: small),
                  ],
                ),
                if (r.markers.isNotEmpty) ...[
                  const SizedBox(height: BinaaSpacing.sm),
                  for (final m in r.markers)
                    Row(
                      children: [
                        Icon(
                          m.kind == MarkerKind.planVersion
                              ? Icons.flag_outlined
                              : Icons.tune,
                          size: 16,
                          color: tokens.tertiary,
                        ),
                        const SizedBox(width: BinaaSpacing.xs),
                        Text(
                          l.dashMarkerOn(
                            m.kind == MarkerKind.planVersion
                                ? l.dashMarkerPlan('${m.versionNo ?? ''}')
                                : '${l.dashMarkerDifficulty}'
                                      '${_markerTitle(context, m)}',
                            formatDay(context, m.at),
                          ),
                          style: small,
                        ),
                      ],
                    ),
                ],
              ],
            ),
    );
  }
}

/// Two bars per week: correct without help (solid, letter W) and with help
/// (outlined, letter H). Values are printed, so colour is never the only
/// carrier of meaning (NFR-A11Y-13).
class _WeekBars extends StatelessWidget {
  const _WeekBars({
    required this.week,
    required this.points,
    required this.marked,
  });

  final DateTime week;
  final List<TrendPoint> points;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final trials = points.fold<int>(0, (s, p) => s + p.trials);
    final ind = points.fold<int>(0, (s, p) => s + p.correctIndependent);
    final ass = points.fold<int>(0, (s, p) => s + p.correctAssisted);
    final indPct = trials == 0 ? 0 : (100 * ind / trials).round();
    final assPct = trials == 0 ? 0 : (100 * ass / trials).round();
    final label = Theme.of(context).textTheme.labelSmall;
    Widget bar(int pct, String letter, {required bool solid}) => Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(trials == 0 ? '' : '$pct', style: label),
        Container(
          width: 14,
          height: 1.0 * pct,
          decoration: BoxDecoration(
            color: solid ? tokens.primary : tokens.surfaceTint,
            border: Border.all(color: tokens.primary),
          ),
        ),
        Text(letter, style: label),
      ],
    );
    return Column(
      key: Key('week_${week.toIso8601String().substring(0, 10)}'),
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: 16,
          child: marked
              ? Icon(Icons.arrow_drop_down, size: 16, color: tokens.tertiary)
              : null,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            bar(indPct, l.dashTrendIndependentShort, solid: true),
            const SizedBox(width: 2),
            bar(assPct, l.dashTrendAssistedShort, solid: false),
          ],
        ),
        Text(
          westernDigits('${week.day}/${week.month}'),
          style: label?.copyWith(color: tokens.inkMuted),
        ),
      ],
    );
  }
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard({required this.goals, required this.childId});

  final List<GoalProgress> goals;
  final String childId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('resultsGoals'),
      title: l.dashGoalsSection,
      icon: Icons.flag_outlined,
      child: goals.isEmpty
          ? EmptyState(icon: Icons.flag_outlined, message: l.dashResultsEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final g in goals)
                  Container(
                    key: Key('goalProgress_${g.goal.id}'),
                    margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                    padding: const EdgeInsets.all(BinaaSpacing.sm),
                    decoration: BoxDecoration(
                      color: tokens.surfaceTint,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(BinaaRadius.sm),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: BinaaSpacing.xs,
                          runSpacing: BinaaSpacing.xs,
                          children: [
                            SkillChip(g.goal.skillId),
                            StatusChip(goalStatusLabel(l, g.goal.status)),
                            if (!g.criteriaSet)
                              StatusChip(l.dashCriteriaNotSet)
                            else if (g.met ?? false)
                              StatusChip(
                                l.dashGoalCriteriaMet,
                                tone: ChipTone.positive,
                                icon: Icons.check,
                              )
                            else
                              StatusChip(
                                l.dashGoalCriteriaNotYet,
                                tone: ChipTone.attention,
                              ),
                          ],
                        ),
                        if (g.goal.clinicalText.isNotEmpty) ...[
                          const SizedBox(height: BinaaSpacing.xs),
                          Text(
                            g.goal.clinicalText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.ink,
                            ),
                          ),
                        ],
                        if (g.criteriaSet &&
                            (g.trials ?? 0) > 0 &&
                            g.independentPct != null)
                          Text(
                            l.dashGoalFigures(
                              '${g.trials}',
                              '${g.independentPct}',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        if (g.assignments.isNotEmpty) ...[
                          const SizedBox(height: BinaaSpacing.xs),
                          Text(
                            '${l.dashGoalFeeds}: ${g.assignments.map((a) => activityTitle(context, a.title, engineId: a.engineId)).join('، ')}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AdherenceCard extends StatelessWidget {
  const _AdherenceCard({required this.adherence});

  final List<HomeAdherence> adherence;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted);
    return SectionCard(
      key: const Key('resultsAdherence'),
      title: l.dashAdherenceSection,
      icon: Icons.home_outlined,
      child: adherence.isEmpty
          ? EmptyState(icon: Icons.home_outlined, message: l.dashResultsEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.dashAdherenceHelp, style: small),
                const SizedBox(height: BinaaSpacing.sm),
                for (final a in adherence) ...[
                  Text(
                    activityTitle(
                      context,
                      a.assignment.title,
                      engineId: a.assignment.engineId,
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: BinaaSpacing.xs),
                  Wrap(
                    spacing: BinaaSpacing.xs,
                    runSpacing: BinaaSpacing.xs,
                    children: [
                      for (final w in a.weeks)
                        Container(
                          key: Key(
                            'adherence_${a.assignment.id}_'
                            '${w.weekStart.toIso8601String().substring(0, 10)}',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: BinaaSpacing.sm,
                            vertical: BinaaSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: tokens.outline),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(BinaaRadius.sm),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                westernDigits(
                                  '${w.weekStart.day}/${w.weekStart.month}',
                                ),
                                style: small,
                              ),
                              Text(
                                weekProgress(l, w.doneGame, w.planned),
                                style: theme.textTheme.labelLarge,
                              ),
                              if (w.doneParentReport > 0)
                                Text(
                                  l.dashAdherenceParent(
                                    '${w.doneParentReport}',
                                  ),
                                  style: small,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (a.feedback.isNotEmpty) ParentSaid(adherence: a),
                  const SizedBox(height: BinaaSpacing.sm),
                ],
              ],
            ),
    );
  }
}

class _ObservationsCard extends StatelessWidget {
  const _ObservationsCard({required this.observations});

  final List<ClinicalObservation> observations;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('resultsObservations'),
      title: l.dashObservationsPeriod,
      icon: Icons.edit_note,
      child: observations.isEmpty
          ? EmptyState(icon: Icons.edit_note, message: l.dashObservationsEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final o in observations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
                    child: Text(
                      '${formatDay(context, o.observedOn)} · '
                      '${observationContextLabel(l, o.context)}'
                      '${o.skillId == null ? '' : ' · ${skillName(l, o.skillId!)}'} — ${o.body}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.ink,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SessionsDialog extends StatefulWidget {
  const _SessionsDialog({
    required this.childId,
    required this.skillId,
    required this.from,
    required this.to,
    required this.placeFilter,
  });

  final String childId;
  final String skillId;
  final DateTime from;
  final DateTime to;
  final PlayContext? placeFilter;

  @override
  State<_SessionsDialog> createState() => _SessionsDialogState();
}

class _SessionsDialogState extends State<_SessionsDialog> {
  Future<List<ResultSession>>? _sessions;
  ResultSession? _open;
  Future<List<TrialDetail>>? _trials;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sessions ??= DashboardScope.of(context).backend.resultSessions(
      widget.childId,
      skillId: widget.skillId,
      from: widget.from,
      to: widget.to,
      context: widget.placeFilter,
    );
  }

  void _openSession(ResultSession s) => setState(() {
    _open = s;
    _trials = DashboardScope.of(context).backend
        .sessionTrials(widget.childId, s.id);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final open = _open;
    return AlertDialog(
      key: const Key('sessionsDialog'),
      title: Text(
        open == null
            ? l.dashSessionsTitle(skillName(l, widget.skillId))
            : l.dashTrialsTitle(activityTitle(context, open.title)),
      ),
      content: SizedBox(
        width: 760,
        height: 440,
        child: open == null
            ? Loader<List<ResultSession>>(
                future: _sessions,
                onRetry: () {},
                builder: (context, list) => list.isEmpty
                    ? EmptyState(
                        icon: Icons.event_note,
                        message: l.dashSessionsEmpty,
                      )
                    : ListView(
                        children: [
                          for (final s in list)
                            ListTile(
                              key: Key('session_${s.id}'),
                              title: Text(activityTitle(context, s.title)),
                              subtitle: Text(
                                '${l.dashSessionLine(formatDayTime(context, s.startedAt), contextLabel(l, s.context), '${s.activityVersion}')} · '
                                '${l.dashColIndependent}: ${s.correctIndependent}/${s.trials} · '
                                '${l.dashColAssisted}: ${s.correctAssisted}/${s.trials}'
                                '${s.adultAssisted > 0 ? ' · ${l.dashSessionAdultHelped(s.adultAssisted)}' : ''}',
                              ),
                              trailing: Wrap(
                                spacing: BinaaSpacing.xs,
                                children: [
                                  if (s.centerSession)
                                    StatusChip(
                                      l.dashTagCenterSession,
                                      key: Key('sessionCenter_${s.id}'),
                                      tone: ChipTone.brand,
                                      icon: Icons.groups_outlined,
                                    ),
                                  if (s.completed case final done?)
                                    StatusChip(
                                      done
                                          ? l.dashSessionCompleted
                                          : l.dashSessionStopped,
                                    ),
                                ],
                              ),
                              onTap: () => _openSession(s),
                            ),
                        ],
                      ),
              )
            : Loader<List<TrialDetail>>(
                future: _trials,
                onRetry: () => _openSession(open),
                builder: (context, trials) => SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      key: const Key('trialsTable'),
                      columnSpacing: BinaaSpacing.md,
                      columns: [
                        const DataColumn(label: Text('#'), numeric: true),
                        DataColumn(label: Text(l.dashColOutcome)),
                        DataColumn(
                          label: Text(l.dashColAttempts),
                          numeric: true,
                        ),
                        DataColumn(label: Text(l.dashColHints), numeric: true),
                        DataColumn(
                          label: Text(l.dashColResponse),
                          numeric: true,
                        ),
                        DataColumn(label: Text(l.dashColHelp)),
                        DataColumn(label: Text(l.dashColErrorType)),
                      ],
                      rows: [
                        for (final t in trials)
                          DataRow(
                            cells: [
                              DataCell(Text('${t.index}')),
                              DataCell(Text(_outcome(l, t.outcome))),
                              DataCell(Text('${t.attempts ?? '–'}')),
                              DataCell(Text('${t.hints}')),
                              DataCell(
                                Text(
                                  t.responseMs == null
                                      ? '–'
                                      : l.dashSecondsValue(
                                          (t.responseMs! / 1000)
                                              .toStringAsFixed(1),
                                        ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  t.outcome != TrialOutcome.correct
                                      ? '–'
                                      : t.independent
                                      ? l.dashHelpNone
                                      : t.adultAssisted
                                      ? l.dashHelpAdult
                                      : l.dashHelpGiven,
                                ),
                              ),
                              DataCell(
                                Text(
                                  t.errorType == null
                                      ? '–'
                                      : errorTypeLabel(l, t.errorType!),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      actions: [
        if (open != null)
          TextButton(
            key: const Key('trialsBack'),
            onPressed: () => setState(() => _open = null),
            child: Text(l.dashSessionsAction),
          ),
        TextButton(
          key: const Key('sessionsClose'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.dashClose),
        ),
      ],
    );
  }

  static String _outcome(AppLocalizations l, TrialOutcome o) => switch (o) {
    TrialOutcome.correct => l.dashOutcomeCorrect,
    TrialOutcome.incorrect => l.dashOutcomeIncorrect,
    TrialOutcome.timedOut => l.dashOutcomeTimedOut,
    TrialOutcome.modelled => l.dashOutcomeModelled,
  };
}
