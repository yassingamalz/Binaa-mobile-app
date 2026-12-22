import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import '../router.dart';
import '../scope.dart';
import '../tools/offscreen_task_panel.dart';
import '../widgets/assign_panel.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// W04 – individual plan (BK-068; FR-PL-01 – FR-PL-04, FR-PL-06 – FR-PL-08,
/// FR-AS-07, FR-AS-08, FR-AS-10, FR-LIB-11, FR-MON-05 – FR-MON-08).
///
/// Goals are edited as a working copy; "save as new version" asks for a
/// reason and creates version n+1 with author and date. Earlier versions
/// stay read-only. A save over someone else's newer save is refused with
/// a conflict message and nothing is overwritten (FR-PL-07). Criteria
/// fields start empty; "criteria not yet set" is a deliberate choice
/// (NFR-CONT-06). Assignment changes (pause, resume, replace, end, edit,
/// difficulty lock) are saved at once and reach the child's device at the
/// next sync.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.childId});

  final String childId;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanData {
  const _PlanData(this.plan, this.child, this.readOnly, this.skills);

  final ChildPlan? plan;
  final ChildSummary? child;
  final bool readOnly;
  final List<String> skills;
}

class _PlanScreenState extends State<PlanScreen> {
  Future<_PlanData>? _data;
  ChildPlan? _plan;
  List<GoalDraft> _goals = const [];
  PlanStatus? _status;
  DateTime? _reviewDate;
  bool _dirty = false;
  bool _conflict = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_PlanData> _load() async {
    final backend = DashboardScope.of(context).backend;
    ChildSummary? child;
    var readOnly = true;
    try {
      final mine = await backend.listAssignedChildren();
      child = mine.where((c) => c.id == widget.childId).firstOrNull;
      readOnly = child == null;
    } on BackendException {
      readOnly = true;
    }
    final plan = await backend.childPlan(widget.childId);
    final skills = await backend.goalSkillIds();
    _take(plan);
    return _PlanData(plan, child, readOnly, skills);
  }

  void _take(ChildPlan? plan) {
    _plan = plan;
    _goals = [
      for (final g in plan?.goals ?? const <PlanGoal>[]) GoalDraft.of(g),
    ];
    _status = plan?.status;
    _reviewDate = plan?.reviewDate;
    _dirty = false;
    _conflict = false;
  }

  void _reload() => setState(() {
    _data = _load();
  });

  void _edit(VoidCallback change) => setState(() {
    change();
    _dirty = true;
  });

  Future<void> _create() async {
    final backend = DashboardScope.of(context).backend;
    final l = AppLocalizations.of(context);
    final ok = await runAction(
      context,
      () => backend.createPlan(widget.childId),
      done: l.dashSaved,
    );
    if (ok) _reload();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final plan = _plan;
    if (plan == null) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null || !mounted) return;
    try {
      final saved = await backend.savePlan(
        widget.childId,
        expectedRowVersion: plan.rowVersion,
        reason: reason,
        goals: _goals,
        status: _status,
        reviewDate: _reviewDate,
      );
      if (!mounted) return;
      setState(() => _take(saved));
      showMessage(context, l.dashPlanSavedVersion('${saved.versionNo}'));
    } on BackendException catch (e) {
      if (!mounted) return;
      if (e.kind == BackendErrorKind.conflict) {
        setState(() => _conflict = true);
      }
      showMessage(context, errorMessage(l, e));
    }
  }

  Future<void> _editGoal(List<String> skills, [int? index]) async {
    final draft = await showDialog<GoalDraft>(
      context: context,
      builder: (_) => GoalDialog(
        skills: skills,
        initial: index == null ? null : _goals[index],
      ),
    );
    if (draft == null) return;
    _edit(() {
      _goals = [..._goals];
      if (index == null) {
        _goals.add(draft);
      } else {
        _goals[index] = draft;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<_PlanData>(
      future: _data,
      onRetry: _reload,
      builder: (context, data) {
        final plan = _plan;
        final back = IconButton(
          key: const Key('planBack'),
          tooltip: l.dashBackToProfile,
          icon: const BackButtonIcon(),
          onPressed: () => context.go(DashRoutes.child(widget.childId)),
        );
        final name = data.child?.displayName ?? '';
        if (plan == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(title: l.dashPlanTitle(name), leading: back),
              Expanded(
                child: EmptyState(
                  icon: Icons.flag_outlined,
                  message: l.dashPlanEmpty,
                  action: data.readOnly
                      ? null
                      : FilledButton.icon(
                          key: const Key('createPlan'),
                          icon: const Icon(Icons.add),
                          label: Text(l.dashCreatePlan),
                          onPressed: _create,
                        ),
                ),
              ),
            ],
          );
        }
        final edit = !data.readOnly;
        final goalsCard = _GoalsCard(
          goals: _goals,
          readOnly: !edit,
          onAdd: () => _editGoal(data.skills),
          onEdit: (i) => _editGoal(data.skills, i),
          onStatus: (i, s) => _edit(() {
            _goals = [..._goals];
            _goals[i] = _goals[i].copyWith(status: s);
          }),
          onRemove: (i) => _edit(() {
            _goals = [..._goals]..removeAt(i);
          }),
        );
        final assignments = _AssignmentsCard(
          plan: plan,
          child: data.child,
          readOnly: !edit,
          onChanged: _reload,
        );
        final side = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FreePracticeCard(
              childId: widget.childId,
              value: plan.freePractice,
              readOnly: !edit,
              onChanged: _reload,
            ),
            const SizedBox(height: BinaaSpacing.md),
            _VersionsCard(childId: widget.childId, versions: plan.versions),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: l.dashPlanTitle(name),
              subtitle: l.dashPlanSubtitle(
                planStatusLabel(l, plan.status),
                '${plan.versionNo}',
              ),
              leading: back,
              actions: [
                if (!edit)
                  StatusChip(
                    l.dashReadOnlyBadge,
                    tone: ChipTone.attention,
                    icon: Icons.visibility_outlined,
                  ),
                if (edit)
                  OutlinedButton.icon(
                    key: const Key('planAddActivity'),
                    icon: const Icon(Icons.library_add_outlined),
                    label: Text(l.dashAddActivity),
                    onPressed: () =>
                        context.go(DashRoutes.libraryFor(widget.childId)),
                  ),
                if (edit)
                  FilledButton.icon(
                    key: const Key('planSave'),
                    icon: const Icon(Icons.save_outlined),
                    label: Text(l.dashSaveVersion),
                    onPressed: _dirty && _goals.every((g) => g.canSave)
                        ? _save
                        : null,
                  ),
              ],
            ),
            if (_conflict)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BinaaSpacing.lg,
                  0,
                  BinaaSpacing.lg,
                  BinaaSpacing.md,
                ),
                child: MaterialBanner(
                  key: const Key('planConflict'),
                  content: Text(l.dashPlanConflict),
                  leading: const Icon(Icons.warning_amber_outlined),
                  actions: [
                    TextButton(
                      key: const Key('planReload'),
                      onPressed: _reload,
                      child: Text(l.dashReloadPlan),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const padding = EdgeInsets.fromLTRB(
                    BinaaSpacing.lg,
                    0,
                    BinaaSpacing.lg,
                    BinaaSpacing.lg,
                  );
                  final header = _PlanCard(
                    status: _status ?? plan.status,
                    reviewDate: _reviewDate,
                    readOnly: !edit,
                    onStatus: (s) => _edit(() => _status = s),
                    onReviewDate: (d) => _edit(() => _reviewDate = d),
                  );
                  const gap = SizedBox(height: BinaaSpacing.md);
                  if (constraints.maxWidth < 1000) {
                    return ListView(
                      key: const Key('planView'),
                      padding: padding,
                      children: [
                        header,
                        gap,
                        goalsCard,
                        gap,
                        assignments,
                        gap,
                        side,
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    key: const Key('planView'),
                    padding: padding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              header,
                              gap,
                              goalsCard,
                              gap,
                              assignments,
                            ],
                          ),
                        ),
                        const SizedBox(width: BinaaSpacing.md),
                        Expanded(flex: 2, child: side),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.status,
    required this.reviewDate,
    required this.readOnly,
    required this.onStatus,
    required this.onReviewDate,
  });

  final PlanStatus status;
  final DateTime? reviewDate;
  final bool readOnly;
  final ValueChanged<PlanStatus> onStatus;
  final ValueChanged<DateTime> onReviewDate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      key: const Key('planCard'),
      title: l.dashPlanSection,
      icon: Icons.flag_outlined,
      child: Wrap(
        spacing: BinaaSpacing.lg,
        runSpacing: BinaaSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<PlanStatus>(
              key: const Key('planStatus'),
              isExpanded: true,
              initialValue: status,
              decoration: InputDecoration(labelText: l.dashPlanStatus),
              items: [
                for (final s in PlanStatus.values)
                  DropdownMenuItem(
                    value: s,
                    child: Text(planStatusLabel(l, s)),
                  ),
              ],
              onChanged: readOnly
                  ? null
                  : (v) {
                      if (v != null) onStatus(v);
                    },
            ),
          ),
          OutlinedButton.icon(
            key: const Key('planReviewDate'),
            icon: const Icon(Icons.event_outlined),
            label: Text(
              '${l.dashReviewDate}: ${reviewDate == null ? l.dashNotSet : formatDay(context, reviewDate!)}',
            ),
            onPressed: readOnly
                ? null
                : () async {
                    final now = nowOf(context);
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: reviewDate ?? now,
                      firstDate: now.subtract(const Duration(days: 365)),
                      lastDate: now.add(const Duration(days: 730)),
                    );
                    if (picked != null) {
                      onReviewDate(
                        DateTime.utc(picked.year, picked.month, picked.day),
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard({
    required this.goals,
    required this.readOnly,
    required this.onAdd,
    required this.onEdit,
    required this.onStatus,
    required this.onRemove,
  });

  final List<GoalDraft> goals;
  final bool readOnly;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final void Function(int index, GoalStatus status) onStatus;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final lang = uiLanguage(context);
    return SectionCard(
      key: const Key('goalsCard'),
      title: l.dashGoalsSection,
      icon: Icons.track_changes_outlined,
      trailing: readOnly
          ? null
          : TextButton.icon(
              key: const Key('addGoal'),
              icon: const Icon(Icons.add),
              label: Text(l.dashAddGoal),
              onPressed: onAdd,
            ),
      child: goals.isEmpty
          ? Text(
              l.dashGoalsEmpty,
              key: const Key('goalsEmpty'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < goals.length; i++)
                  if (goals[i].status != GoalStatus.closed)
                    Container(
                      key: Key('goal_${goals[i].id ?? 'new$i'}'),
                      margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                      padding: const EdgeInsets.all(BinaaSpacing.sm),
                      decoration: BoxDecoration(
                        border: Border.all(color: tokens.outline),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(BinaaRadius.sm),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: BinaaSpacing.sm,
                                  runSpacing: BinaaSpacing.xxs,
                                  children: [
                                    SkillChip(goals[i].skillId),
                                    StatusChip(
                                      goalStatusLabel(l, goals[i].status),
                                      tone:
                                          goals[i].status ==
                                              GoalStatus
                                                  .criteriaMetPendingReview
                                          ? ChipTone.positive
                                          : ChipTone.neutral,
                                    ),
                                    if (goals[i].targetLevel != null)
                                      StatusChip(
                                        l.dashTargetLevelValue(
                                          levelName(l, goals[i].targetLevel!),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (!readOnly) ...[
                                IconButton(
                                  key: Key('editGoal_$i'),
                                  tooltip: l.dashEdit,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => onEdit(i),
                                ),
                                IconButton(
                                  key: Key('closeGoal_$i'),
                                  tooltip: l.dashCloseGoal,
                                  icon: const Icon(Icons.archive_outlined),
                                  onPressed: () => goals[i].id == null
                                      ? onRemove(i)
                                      : onStatus(i, GoalStatus.closed),
                                ),
                              ],
                            ],
                          ),
                          if (goals[i].clinicalText.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: BinaaSpacing.xs,
                              ),
                              child: Text(
                                goals[i].clinicalText,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                          if (!goals[i].parentText.isEmpty)
                            Text(
                              l.dashParentTextValue(
                                goals[i].parentText.of(lang),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                          Text(
                            goals[i].criteria == null
                                ? l.dashCriteriaNotSet
                                : l.dashCriteriaSummary(
                                    metricLabel(l, goals[i].criteria!.metric),
                                    '${goals[i].criteria!.threshold}',
                                    '${goals[i].criteria!.sessions}',
                                    [
                                      for (final c
                                          in goals[i].criteria!.contexts)
                                        contextLabel(l, c),
                                    ].join(' + '),
                                  ),
                            key: Key('criteria_$i'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                          if (!readOnly &&
                              goals[i].status ==
                                  GoalStatus.criteriaMetPendingReview)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: BinaaSpacing.xs,
                              ),
                              child: Wrap(
                                spacing: BinaaSpacing.sm,
                                children: [
                                  FilledButton.tonal(
                                    key: Key('keepGoal_$i'),
                                    onPressed: () =>
                                        onStatus(i, GoalStatus.active),
                                    child: Text(l.dashKeepGoal),
                                  ),
                                  OutlinedButton(
                                    key: Key('completeGoal_$i'),
                                    onPressed: () =>
                                        onStatus(i, GoalStatus.closed),
                                    child: Text(l.dashCloseGoal),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
              ],
            ),
    );
  }
}

/// Add or edit one goal (FR-PL-02, FR-PL-03, FR-PL-08). Criteria start
/// empty; the goal is saved only with complete criteria or "criteria not
/// yet set".
class GoalDialog extends StatefulWidget {
  const GoalDialog({super.key, required this.skills, this.initial});

  final List<String> skills;
  final GoalDraft? initial;

  @override
  State<GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<GoalDialog> {
  late String? _skill = widget.initial?.skillId;
  final _level = TextEditingController();

  /// The stored level (`D2`) is shown as "Level 2" and kept when the field
  /// does not change.
  String? _levelShown;
  late final _clinical = TextEditingController(
    text: widget.initial?.clinicalText,
  );
  late final _parentAr = TextEditingController(
    text: widget.initial?.parentText.ar,
  );
  late final _parentEn = TextEditingController(
    text: widget.initial?.parentText.en,
  );
  late bool _notSet = widget.initial?.criteriaNotSet ?? false;
  late CriteriaMetric? _metric = widget.initial?.criteria?.metric;
  late final _threshold = TextEditingController(
    text: widget.initial?.criteria?.threshold.toString(),
  );
  late final _sessions = TextEditingController(
    text: widget.initial?.criteria?.sessions.toString(),
  );
  late Set<PlayContext> _contexts = {...?widget.initial?.criteria?.contexts};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stored = widget.initial?.targetLevel;
    if (_levelShown != null || stored == null) return;
    _levelShown = levelName(AppLocalizations.of(context), stored);
    _level.text = _levelShown!;
  }

  String? get _targetLevel {
    final text = _level.text.trim();
    if (text == _levelShown) return widget.initial?.targetLevel;
    return text.isEmpty ? null : text;
  }

  @override
  void dispose() {
    for (final c in [
      _level,
      _clinical,
      _parentAr,
      _parentEn,
      _threshold,
      _sessions,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  GoalDraft? get _draft {
    final skill = _skill;
    if (skill == null) return null;
    final metric = _metric;
    final criteria = _notSet || metric == null
        ? null
        : MasteryCriteria(
            metric: metric,
            threshold: int.tryParse(_threshold.text.trim()) ?? 0,
            sessions: int.tryParse(_sessions.text.trim()) ?? 0,
            contexts: _contexts,
          );
    return GoalDraft(
      id: widget.initial?.id,
      skillId: skill,
      targetLevel: _targetLevel,
      clinicalText: _clinical.text.trim(),
      parentText: BiText(ar: _parentAr.text, en: _parentEn.text).trimmed(),
      criteria: criteria,
      criteriaNotSet: _notSet,
      status: widget.initial?.status ?? GoalStatus.active,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final draft = _draft;
    final canSave = draft?.canSave ?? false;
    final theme = Theme.of(context);
    void changed() => setState(() {});
    return AlertDialog(
      key: const Key('goalDialog'),
      title: Text(widget.initial == null ? l.dashAddGoal : l.dashEditGoal),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 480, maxWidth: 560),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: const Key('goalSkill'),
                isExpanded: true,
                initialValue: _skill,
                decoration: InputDecoration(labelText: l.dashEntrySkill),
                items: [
                  for (final s in skillsByName(l, widget.skills))
                    DropdownMenuItem(value: s, child: Text(skillName(l, s))),
                ],
                onChanged: (v) => setState(() => _skill = v),
              ),
              TextField(
                key: const Key('goalLevel'),
                controller: _level,
                maxLength: 40,
                onChanged: (_) => changed(),
                decoration: InputDecoration(
                  labelText: l.dashTargetLevel,
                  helperText: l.dashPendingClinicalOwner,
                ),
              ),
              TextField(
                key: const Key('goalClinical'),
                controller: _clinical,
                maxLength: 500,
                maxLines: 3,
                minLines: 1,
                onChanged: (_) => changed(),
                decoration: InputDecoration(labelText: l.dashGoalClinicalText),
              ),
              TextField(
                key: const Key('goalParentAr'),
                controller: _parentAr,
                maxLength: 300,
                textDirection: TextDirection.rtl,
                onChanged: (_) => changed(),
                decoration: InputDecoration(labelText: l.dashParentTextAr),
              ),
              TextField(
                key: const Key('goalParentEn'),
                controller: _parentEn,
                maxLength: 300,
                textDirection: TextDirection.ltr,
                onChanged: (_) => changed(),
                decoration: InputDecoration(labelText: l.dashParentTextEn),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              Text(l.dashCriteriaSection, style: theme.textTheme.titleSmall),
              Text(
                l.dashCriteriaHelp,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              CheckboxListTile(
                key: const Key('criteriaNotSet'),
                contentPadding: EdgeInsets.zero,
                value: _notSet,
                title: Text(l.dashCriteriaNotSet),
                onChanged: (v) => setState(() => _notSet = v ?? false),
              ),
              if (!_notSet) ...[
                DropdownButtonFormField<CriteriaMetric>(
                  key: const Key('criteriaMetric'),
                  isExpanded: true,
                  initialValue: _metric,
                  decoration: InputDecoration(labelText: l.dashCriteriaMetric),
                  items: [
                    for (final m in CriteriaMetric.values)
                      DropdownMenuItem(
                        value: m,
                        child: Text(metricLabel(l, m)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _metric = v),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('criteriaThreshold'),
                        controller: _threshold,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => changed(),
                        decoration: InputDecoration(
                          labelText: l.dashCriteriaThreshold,
                        ),
                      ),
                    ),
                    const SizedBox(width: BinaaSpacing.md),
                    Expanded(
                      child: TextField(
                        key: const Key('criteriaSessions'),
                        controller: _sessions,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => changed(),
                        decoration: InputDecoration(
                          labelText: l.dashCriteriaSessions,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BinaaSpacing.sm),
                Wrap(
                  spacing: BinaaSpacing.sm,
                  children: [
                    for (final c in PlayContext.values)
                      FilterChip(
                        key: Key('criteriaContext_${c.wire}'),
                        label: Text(contextLabel(l, c)),
                        selected: _contexts.contains(c),
                        onSelected: (on) => setState(() {
                          _contexts = {..._contexts};
                          on ? _contexts.add(c) : _contexts.remove(c);
                        }),
                      ),
                  ],
                ),
              ],
              if (!canSave)
                Padding(
                  padding: const EdgeInsets.only(top: BinaaSpacing.sm),
                  child: Text(
                    l.dashGoalIncomplete,
                    key: const Key('goalIncomplete'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('goalSave'),
          onPressed: canSave ? () => Navigator.pop(context, draft) : null,
          child: Text(l.dashApply),
        ),
      ],
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('reasonDialog'),
      title: Text(l.dashSaveVersion),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 400, maxWidth: 480),
        child: TextField(
          key: const Key('planReason'),
          controller: _reason,
          maxLength: 500,
          maxLines: 3,
          minLines: 1,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: l.dashChangeReason),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('reasonSave'),
          onPressed: _reason.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _reason.text.trim()),
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}

class _AssignmentsCard extends StatelessWidget {
  const _AssignmentsCard({
    required this.plan,
    required this.child,
    required this.readOnly,
    required this.onChanged,
  });

  final ChildPlan plan;
  final ChildSummary? child;
  final bool readOnly;
  final VoidCallback onChanged;

  Future<void> _status(
    BuildContext context,
    PlanAssignment a,
    AssignmentStatus status,
  ) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    if (status == AssignmentStatus.ended) {
      final yes = await confirm(
        context,
        title: l.dashEndActivity,
        body: l.dashEndActivityBody,
        action: l.dashEndActivity,
        destructive: true,
      );
      if (!yes || !context.mounted) return;
    }
    final ok = await runAction(
      context,
      () => backend.setAssignmentStatus(plan.childId, a.id, status),
      done: l.dashSavedNextSync,
    );
    if (ok) onChanged();
  }

  Future<void> _edit(BuildContext context, PlanAssignment a) async {
    if (a.isTask) {
      final saved = await showOffscreenTaskPanel(
        context,
        childId: plan.childId,
        plan: plan,
        existing: a,
      );
      if (saved && context.mounted) onChanged();
      return;
    }
    final backend = DashboardScope.of(context).backend;
    final lib = await backend.library(includeUnpublished: true);
    if (!context.mounted) return;
    final activity = lib
        .where(
          (x) => x.activityId == a.activityId && x.version == a.activityVersion,
        )
        .firstOrNull;
    if (activity == null) return;
    final saved = await showAssignPanel(
      context,
      childId: plan.childId,
      childLocale: child?.contentLocale,
      activity: activity,
      plan: plan,
      existing: a,
    );
    if (saved && context.mounted) onChanged();
  }

  Future<void> _history(BuildContext context, PlanAssignment a) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('historyDialog'),
        title: Text(l.dashHistory),
        content: SizedBox(
          width: 420,
          child: FutureBuilder<List<AssignmentHistoryEntry>>(
            future: backend.assignmentHistory(plan.childId, a.id),
            builder: (context, snap) {
              final rows = snap.data;
              if (rows == null) {
                return const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final h in rows)
                    ListTile(
                      dense: true,
                      title: Text(historyChangeLabel(l, h.change)),
                      subtitle: Text(
                        l.dashEntryBy(h.byName, formatDayTime(context, h.at)),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.dashClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final open = [
      for (final a in plan.assignments)
        if (a.isOpen) a,
    ];
    return SectionCard(
      key: const Key('assignmentsCard'),
      title: l.dashAssignmentsSection,
      icon: Icons.playlist_add_check_outlined,
      // Off-screen task (BK-090, FR-AS-09).
      trailing: readOnly
          ? null
          : TextButton.icon(
              key: const Key('addOffscreenTask'),
              icon: const Icon(Icons.directions_run_outlined),
              label: Text(l.dashAddOffscreenTask),
              onPressed: () async {
                final saved = await showOffscreenTaskPanel(
                  context,
                  childId: plan.childId,
                  plan: plan,
                );
                if (saved && context.mounted) onChanged();
              },
            ),
      child: open.isEmpty
          ? Text(
              l.dashAssignmentsEmpty,
              key: const Key('assignmentsEmpty'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final a in open)
                  Container(
                    key: Key('assignment_${a.id}'),
                    margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                    padding: const EdgeInsets.all(BinaaSpacing.sm),
                    decoration: BoxDecoration(
                      color: tokens.surfaceTint,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(BinaaRadius.sm),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: BinaaSpacing.sm,
                                runSpacing: BinaaSpacing.xxs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    activityTitle(
                                      context,
                                      a.title,
                                      engineId: a.engineId,
                                    ),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: tokens.ink,
                                      fontWeight: BinaaFonts.bold,
                                    ),
                                  ),
                                  StatusChip(
                                    assignmentStatusLabel(l, a.status),
                                    key: Key('status_${a.id}'),
                                    tone: assignmentStatusTone(a.status),
                                  ),
                                  if (a.isTask)
                                    StatusChip(
                                      l.dashOffscreenTask,
                                      key: Key('task_${a.id}'),
                                      tone: ChipTone.brand,
                                      icon: Icons.directions_run_outlined,
                                    )
                                  else
                                    StatusChip(
                                      l.dashVersionTitle(
                                        '${a.activityVersion}',
                                      ),
                                    ),
                                  if (a.newerVersion != null)
                                    StatusChip(
                                      l.dashNewerVersion('${a.newerVersion}'),
                                      key: Key('newer_${a.id}'),
                                      tone: ChipTone.attention,
                                      icon: Icons.upgrade,
                                    ),
                                ],
                              ),
                              Text(
                                [
                                  placeLabel(l, a.place),
                                  l.dashPerWeek(a.frequencyPerWeek),
                                  if (a.days.isNotEmpty)
                                    a.days
                                        .map((d) => weekdayLabel(l, d))
                                        .join('، '),
                                  if (!a.isTask)
                                    l.dashDifficultyValue(
                                      a.difficulty == null
                                          ? l.dashNotSet
                                          : levelName(l, a.difficulty!),
                                    ),
                                  if (a.difficultyLocked) l.dashLocked,
                                  if (a.difficultyMode ==
                                      DifficultyMode.recommend)
                                    l.dashModeRecommend,
                                  if (a.isHome)
                                    weekProgress(
                                      l,
                                      a.homeDoneThisWeek,
                                      a.frequencyPerWeek,
                                    ),
                                ].join(' · '),
                                key: Key('assignmentLine_${a.id}'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!readOnly)
                          PopupMenuButton<String>(
                            key: Key('assignmentMenu_${a.id}'),
                            tooltip: l.dashActions,
                            onSelected: (v) => switch (v) {
                              'edit' => _edit(context, a),
                              'pause' => _status(
                                context,
                                a,
                                AssignmentStatus.paused,
                              ),
                              'resume' => _status(
                                context,
                                a,
                                AssignmentStatus.active,
                              ),
                              'end' => _status(
                                context,
                                a,
                                AssignmentStatus.ended,
                              ),
                              'replace' => context.go(
                                DashRoutes.libraryFor(
                                  plan.childId,
                                  replace: a.id,
                                ),
                              ),
                              _ => _history(context, a),
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                key: const Key('menuEdit'),
                                value: 'edit',
                                child: Text(l.dashEditAssignment),
                              ),
                              if (a.status == AssignmentStatus.active)
                                PopupMenuItem(
                                  key: const Key('menuPause'),
                                  value: 'pause',
                                  child: Text(l.dashPause),
                                )
                              else
                                PopupMenuItem(
                                  key: const Key('menuResume'),
                                  value: 'resume',
                                  child: Text(l.dashResume),
                                ),
                              if (!a.isTask)
                                PopupMenuItem(
                                  key: const Key('menuReplace'),
                                  value: 'replace',
                                  child: Text(l.dashReplace),
                                ),
                              PopupMenuItem(
                                key: const Key('menuEnd'),
                                value: 'end',
                                child: Text(l.dashEndActivity),
                              ),
                              PopupMenuItem(
                                key: const Key('menuHistory'),
                                value: 'history',
                                child: Text(l.dashHistory),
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

class _FreePracticeCard extends StatelessWidget {
  const _FreePracticeCard({
    required this.childId,
    required this.value,
    required this.readOnly,
    required this.onChanged,
  });

  final String childId;
  final FreePractice value;
  final bool readOnly;
  final VoidCallback onChanged;

  static const _domains = ['ATT', 'COG', 'LNG', 'SOC', 'VIS'];

  Future<void> _set(BuildContext context, FreePractice next) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final ok = await runAction(
      context,
      () => backend.setFreePractice(childId, next),
      done: l.dashSavedNextSync,
    );
    if (ok) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      key: const Key('freePracticeCard'),
      title: l.dashFreePractice,
      icon: Icons.explore_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('freePracticeSwitch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashFreePracticeSwitch),
            subtitle: Text(l.dashFreePracticeHelp),
            value: value.enabled,
            onChanged: readOnly
                ? null
                : (on) => _set(
                    context,
                    FreePractice(
                      enabled: on,
                      domains: on && value.domains.isEmpty
                          ? _domains.toSet()
                          : value.domains,
                    ),
                  ),
          ),
          if (value.enabled)
            Wrap(
              spacing: BinaaSpacing.xs,
              runSpacing: BinaaSpacing.xs,
              children: [
                for (final d in _domains)
                  FilterChip(
                    key: Key('fpDomain_$d'),
                    label: Text(domainName(l, d)),
                    selected: value.domains.contains(d),
                    onSelected: readOnly
                        ? null
                        : (on) {
                            final next = {...value.domains};
                            on ? next.add(d) : next.remove(d);
                            if (next.isEmpty) return;
                            _set(
                              context,
                              FreePractice(enabled: true, domains: next),
                            );
                          },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _VersionsCard extends StatelessWidget {
  const _VersionsCard({required this.childId, required this.versions});

  final String childId;
  final List<PlanVersionInfo> versions;

  Future<void> _open(BuildContext context, PlanVersionInfo v) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('versionDialog'),
        title: Text(l.dashVersionTitle('${v.versionNo}')),
        content: SizedBox(
          width: 520,
          child: FutureBuilder<PlanVersionSnapshot>(
            future: backend.planVersion(childId, v.versionNo),
            builder: (context, snap) {
              final s = snap.data;
              if (s == null) {
                return const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.dashEntryBy(
                        s.info.authorName,
                        formatDayTime(context, s.info.createdAt),
                      ),
                    ),
                    Text('${l.dashChangeReason}: ${s.info.reason}'),
                    Text(
                      '${l.dashPlanStatus}: ${planStatusLabel(l, s.status)}',
                    ),
                    const Divider(),
                    Text(
                      l.dashGoalsSection,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final g in s.goals)
                      ListTile(
                        dense: true,
                        leading: SkillChip(g.skillId),
                        title: Text(
                          g.clinicalText.isEmpty
                              ? skillName(l, g.skillId)
                              : g.clinicalText,
                        ),
                        subtitle: Text(goalStatusLabel(l, g.status)),
                      ),
                    Text(
                      l.dashReadOnlyVersion,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.dashClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return SectionCard(
      key: const Key('versionsCard'),
      title: l.dashVersionsSection,
      icon: Icons.history,
      child: versions.isEmpty
          ? Text(
              l.dashVersionsEmpty,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.inkMuted),
            )
          : Column(
              children: [
                for (final v in versions)
                  ListTile(
                    key: Key('version_${v.versionNo}'),
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: tokens.surfaceTint,
                      child: Text(
                        '${v.versionNo}',
                        style: TextStyle(color: tokens.primary),
                      ),
                    ),
                    title: Text(v.reason, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      l.dashEntryBy(
                        v.authorName,
                        formatDayTime(context, v.createdAt),
                      ),
                    ),
                    onTap: () => _open(context, v),
                  ),
              ],
            ),
    );
  }
}
