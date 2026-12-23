import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../scope.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';
import '../widgets/preview_player.dart' show PreviewReader;
import 'offscreen_catalog.dart';

/// Opens W06 for an off-screen task (BK-090; FR-AS-09, FR-AS-06) as a side
/// panel: a task from the catalogue as a starting point, or the
/// specialist's own text, with the guidance for the guardian. The guardian
/// marks it done / not done in P02 (FR-PA-07); W07 shows the marks as
/// parent reports, apart from game data (FR-RA-06). [existing] edits a
/// task. Returns true when something was saved.
Future<bool> showOffscreenTaskPanel(
  BuildContext context, {
  required String childId,
  ChildPlan? plan,
  PlanAssignment? existing,
  PreviewReader? read,
  AssetLister? list,
}) async {
  final l = AppLocalizations.of(context);
  final saved = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l.dashCancel,
    pageBuilder: (context, _, _) => Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Material(
        elevation: 8,
        child: SizedBox(
          width: 560,
          height: double.infinity,
          child: OffscreenTaskPanel(
            childId: childId,
            plan: plan,
            existing: existing,
            catalog: loadOffscreenCatalog(read: read, list: list),
          ),
        ),
      ),
    ),
  );
  return saved ?? false;
}

class OffscreenTaskPanel extends StatefulWidget {
  const OffscreenTaskPanel({
    super.key,
    required this.childId,
    required this.catalog,
    this.plan,
    this.existing,
  });

  final String childId;
  final ChildPlan? plan;
  final PlanAssignment? existing;
  final Future<List<OffscreenTaskTemplate>> catalog;

  @override
  State<OffscreenTaskPanel> createState() => _OffscreenTaskPanelState();
}

typedef _Pair = (TextEditingController, TextEditingController);

class _OffscreenTaskPanelState extends State<OffscreenTaskPanel> {
  static const _guidanceKeys = [
    'whatItTrains',
    'howToHelp',
    'howLong',
    'ifFrustrated',
  ];

  late final PlanAssignment? _old = widget.existing;
  String? _templateId;
  late String? _goalId = _old?.goalId;
  late String? _skillId = _old?.skillId;
  late int _frequency = _old?.frequencyPerWeek ?? 2;
  late Set<int> _days = {...?_old?.days};
  late final _Pair _task = _pair(_old?.taskText ?? const BiText());
  late final Map<String, _Pair> _guidance = {
    for (final k in _guidanceKeys)
      k: _pair(_guidanceOf(_old?.guidance ?? const ParentGuidance(), k)),
  };
  bool _busy = false;
  String? _error;

  static _Pair _pair(BiText t) =>
      (TextEditingController(text: t.ar), TextEditingController(text: t.en));

  static BiText _guidanceOf(ParentGuidance g, String key) => switch (key) {
    'whatItTrains' => g.whatItTrains,
    'howToHelp' => g.howToHelp,
    'howLong' => g.howLong,
    _ => g.ifFrustrated,
  };

  static void _set(_Pair p, BiText t) {
    p.$1.text = t.ar;
    p.$2.text = t.en;
  }

  static BiText _value(_Pair p) =>
      BiText(ar: p.$1.text, en: p.$2.text).trimmed();

  @override
  void dispose() {
    for (final p in [_task, ..._guidance.values]) {
      p.$1.dispose();
      p.$2.dispose();
    }
    super.dispose();
  }

  void _useTemplate(OffscreenTaskTemplate? t) {
    setState(() {
      _templateId = t?.taskId;
      if (t == null) return;
      _set(_task, t.task);
      for (final k in _guidanceKeys) {
        _set(_guidance[k]!, _guidanceOf(t.guidance, k));
      }
      _skillId = t.primarySkill;
      _frequency = t.suggestedFrequencyPerWeek;
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final task = _value(_task);
    if (task.ar.isEmpty || task.en.isEmpty) {
      setState(() => _error = l.dashOffscreenNeedText);
      return;
    }
    final goal = widget.plan?.goal(_goalId ?? '');
    if (goal == null && (_skillId == null || _skillId!.isEmpty)) {
      setState(() => _error = l.dashOffscreenNeedSkill);
      return;
    }
    final draft = AssignmentDraft.offscreenTask(
      taskText: task,
      frequencyPerWeek: _frequency,
      goalId: goal?.id,
      skillId: goal == null ? _skillId : null,
      days: _days.toList()..sort(),
      guidance: ParentGuidance(
        whatItTrains: _value(_guidance['whatItTrains']!),
        howToHelp: _value(_guidance['howToHelp']!),
        howLong: _value(_guidance['howLong']!),
        ifFrustrated: _value(_guidance['ifFrustrated']!),
      ),
    );
    final backend = DashboardScope.of(context).backend;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final old = _old;
      if (old != null) {
        await backend.updateAssignment(widget.childId, old.id, draft);
      } else {
        await backend.assignActivity(widget.childId, draft);
      }
      if (!mounted) return;
      showMessage(context, l.dashSavedNextSync);
      Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _biFields(String keyPrefix, _Pair p, {int maxLength = 300}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: Key('${keyPrefix}_ar'),
        controller: p.$1,
        textDirection: TextDirection.rtl,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: AppLocalizations.of(context).dashLocaleArabic,
        ),
      ),
      TextField(
        key: Key('${keyPrefix}_en'),
        controller: p.$2,
        textDirection: TextDirection.ltr,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: AppLocalizations.of(context).dashLocaleEnglish,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final goals = [
      for (final g in widget.plan?.goals ?? const <PlanGoal>[])
        if (g.status != GoalStatus.closed) g,
    ];
    const gap = SizedBox(height: BinaaSpacing.md);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return Scaffold(
      key: const Key('offscreenPanel'),
      backgroundColor: tokens.surfaceCard,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: tokens.surfaceCard,
        title: Text(
          _old != null ? l.dashOffscreenEditTitle : l.dashAddOffscreenTask,
        ),
        actions: [
          IconButton(
            tooltip: l.dashClose,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(BinaaSpacing.lg),
        children: [
          Text(
            l.dashOffscreenNote,
            style: theme.textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
          gap,
          if (_old == null) ...[
            FutureBuilder<List<OffscreenTaskTemplate>>(
              future: widget.catalog,
              builder: (context, snap) {
                final list = snap.data ?? const <OffscreenTaskTemplate>[];
                final lang = uiLanguage(context);
                return DropdownButtonFormField<String?>(
                  key: const Key('offscreenTemplate'),
                  isExpanded: true,
                  initialValue: _templateId,
                  decoration: InputDecoration(
                    labelText: l.dashOffscreenTemplate,
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      child: Text(l.dashOffscreenTemplateNone),
                    ),
                    for (final (i, t) in list.indexed) ...[
                      // The catalogue is sorted by world: its name heads
                      // each group (BK-135).
                      if (i == 0 || _domainOf(list[i - 1]) != _domainOf(t))
                        DropdownMenuItem<String?>(
                          key: Key('templateWorld_${_domainOf(t)}'),
                          value: 'world:${_domainOf(t)}',
                          enabled: false,
                          child: Text(
                            domainName(l, _domainOf(t)),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tokens.primaryDark,
                            ),
                          ),
                        ),
                      DropdownMenuItem<String?>(
                        key: Key('template_${t.taskId}'),
                        value: t.taskId,
                        child: Text(
                          '${t.title.of(lang)} · ${skillName(l, t.primarySkill)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                  onChanged: (v) => _useTemplate(
                    list.where((t) => t.taskId == v).firstOrNull,
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.xs),
              child: StatusChip(
                l.dashOffscreenDraftNote,
                tone: ChipTone.attention,
                icon: Icons.rate_review_outlined,
              ),
            ),
            gap,
          ],
          label(l.dashOffscreenTaskText),
          _biFields('offscreenTask', _task),
          DropdownButtonFormField<String?>(
            key: const Key('offscreenGoal'),
            isExpanded: true,
            initialValue: _goalId,
            decoration: InputDecoration(labelText: l.dashAssignGoal),
            items: [
              DropdownMenuItem<String?>(
                child: Text(
                  _skillId == null
                      ? l.dashOffscreenNoGoal
                      : l.dashSkillOnly(skillName(l, _skillId!)),
                ),
              ),
              for (final g in goals)
                DropdownMenuItem<String?>(
                  value: g.id,
                  child: Text(
                    goalLabel(l, g.skillId, g.clinicalText),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _goalId = v),
          ),
          gap,
          label(l.dashFrequency),
          Row(
            children: [
              IconButton(
                key: const Key('offscreenFreqMinus'),
                tooltip: l.dashLess,
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _frequency > 1
                    ? () => setState(() => _frequency--)
                    : null,
              ),
              Text(
                l.dashPerWeek(_frequency),
                key: const Key('offscreenFrequency'),
              ),
              IconButton(
                key: const Key('offscreenFreqPlus'),
                tooltip: l.dashMore,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _frequency < 14
                    ? () => setState(() => _frequency++)
                    : null,
              ),
            ],
          ),
          Wrap(
            spacing: BinaaSpacing.xs,
            runSpacing: BinaaSpacing.xs,
            children: [
              for (final d in const [6, 7, 1, 2, 3, 4, 5])
                FilterChip(
                  key: Key('offscreenDay_$d'),
                  label: Text(weekdayLabel(l, d)),
                  selected: _days.contains(d),
                  onSelected: (on) => setState(() {
                    _days = {..._days};
                    on ? _days.add(d) : _days.remove(d);
                  }),
                ),
            ],
          ),
          gap,
          label(l.dashParentGuidance),
          for (final (key, title) in [
            ('whatItTrains', l.dashGuidanceWhat),
            ('howToHelp', l.dashGuidanceHow),
            ('howLong', l.dashGuidanceHowLong),
            ('ifFrustrated', l.dashGuidanceFrustrated),
          ]) ...[
            Text(title, style: theme.textTheme.labelLarge),
            _biFields('offscreenGuidance_$key', _guidance[key]!),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.sm),
              child: Text(
                _error!,
                key: const Key('offscreenError'),
                style: TextStyle(color: tokens.error),
              ),
            ),
          gap,
          Text(
            l.dashSyncNote,
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BinaaSpacing.md),
          child: FilledButton.icon(
            key: const Key('offscreenSave'),
            icon: const Icon(Icons.check),
            label: Text(l.dashSave),
            onPressed: _busy ? null : _save,
          ),
        ),
      ),
    );
  }
}

/// World of a task: the first part of its skill (`DLS.HYG`).
String _domainOf(OffscreenTaskTemplate t) => t.primarySkill.split('.').first;
