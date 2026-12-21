import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../scope.dart';
import 'common.dart';
import 'labels.dart';

/// Difficulty labels offered in W06 until the clinical owner defines the
/// levels per engine **[Assumption – pending D6]**.
const List<String> difficultyLabels = ['D1', 'D2', 'D3'];

/// Opens W06 – assign and configure (BK-070; FR-AS-01 – FR-AS-07,
/// FR-AS-10, FR-MON-07, FR-MON-08) as a side panel. [existing] edits an
/// assignment; [replacing] ends it as `replaced` and assigns [activity]
/// instead. Returns true when something was saved.
Future<bool> showAssignPanel(
  BuildContext context, {
  required String childId,
  required LibraryActivity activity,
  ChildPlan? plan,
  ContentLocale? childLocale,
  PlanAssignment? existing,
  String? replacing,
  String? initialDifficulty,
  bool? initialHintsOn,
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
          child: AssignPanel(
            childId: childId,
            activity: activity,
            plan: plan,
            childLocale: childLocale,
            existing: existing,
            replacing: replacing,
            initialDifficulty: initialDifficulty,
            initialHintsOn: initialHintsOn,
          ),
        ),
      ),
    ),
  );
  return saved ?? false;
}

class AssignPanel extends StatefulWidget {
  const AssignPanel({
    super.key,
    required this.childId,
    required this.activity,
    this.plan,
    this.childLocale,
    this.existing,
    this.replacing,
    this.initialDifficulty,
    this.initialHintsOn,
  });

  final String childId;
  final LibraryActivity activity;
  final ChildPlan? plan;
  final ContentLocale? childLocale;
  final PlanAssignment? existing;
  final String? replacing;

  /// A suggestion the specialist opened from W07 (BK-089): the panel starts
  /// with it; nothing is saved until the specialist saves.
  final String? initialDifficulty;
  final bool? initialHintsOn;

  @override
  State<AssignPanel> createState() => _AssignPanelState();
}

class _GuidanceControllers {
  _GuidanceControllers(ParentGuidance g)
    : fields = {
        'whatItTrains': (
          TextEditingController(text: g.whatItTrains.ar),
          TextEditingController(text: g.whatItTrains.en),
        ),
        'howToHelp': (
          TextEditingController(text: g.howToHelp.ar),
          TextEditingController(text: g.howToHelp.en),
        ),
        'howLong': (
          TextEditingController(text: g.howLong.ar),
          TextEditingController(text: g.howLong.en),
        ),
        'ifFrustrated': (
          TextEditingController(text: g.ifFrustrated.ar),
          TextEditingController(text: g.ifFrustrated.en),
        ),
      };

  final Map<String, (TextEditingController, TextEditingController)> fields;

  BiText _text(String key) =>
      BiText(ar: fields[key]!.$1.text, en: fields[key]!.$2.text).trimmed();

  ParentGuidance get value => ParentGuidance(
    whatItTrains: _text('whatItTrains'),
    howToHelp: _text('howToHelp'),
    howLong: _text('howLong'),
    ifFrustrated: _text('ifFrustrated'),
  );

  void dispose() {
    for (final f in fields.values) {
      f.$1.dispose();
      f.$2.dispose();
    }
  }
}

class _AssignPanelState extends State<AssignPanel> {
  late final AssignmentDraft? _start = widget.existing?.toDraft();
  late String? _goalId = _start?.goalId;
  late AssignmentPlace _place =
      _start?.place ??
      (widget.activity.suitableForHome
          ? AssignmentPlace.home
          : AssignmentPlace.center);
  late int _frequency = _start?.frequencyPerWeek ?? 2;
  late Set<int> _days = {...?_start?.days};
  late String _difficulty =
      widget.initialDifficulty ??
      _start?.difficulty ??
      (difficultyLabels.contains(widget.activity.difficulty)
          ? widget.activity.difficulty!
          : difficultyLabels.first);
  late bool _locked = _start?.difficultyLocked ?? false;
  late DifficultyMode _mode = _start?.difficultyMode ?? DifficultyMode.fixed;
  late bool _hints = widget.initialHintsOn ?? _start?.overrides.hintsOn ?? true;
  late final _questions = TextEditingController(
    text:
        (_start?.overrides.questionCount ?? widget.activity.questionCount)
            ?.toString() ??
        '',
  );
  late bool _timeLimitOn = _start?.overrides.timeLimitSeconds != null;
  late final _timeLimit = TextEditingController(
    text: (_start?.overrides.timeLimitSeconds ?? 60).toString(),
  );
  late bool _tapToPlace = _start?.overrides.tapToPlace ?? false;
  late final _guidance = _GuidanceControllers(
    _start?.guidance ?? const ParentGuidance(),
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _questions.dispose();
    _timeLimit.dispose();
    _guidance.dispose();
    super.dispose();
  }

  bool get _home =>
      _place == AssignmentPlace.home || _place == AssignmentPlace.both;

  AssignmentDraft _draft() {
    final goal = widget.plan?.goal(_goalId ?? '');
    return AssignmentDraft(
      activityId: widget.activity.activityId,
      activityVersion: widget.activity.version,
      goalId: goal?.id,
      skillId: goal == null ? widget.activity.primarySkill : null,
      place: _place,
      frequencyPerWeek: _frequency,
      days: _days.toList()..sort(),
      difficultyMode: _mode,
      difficulty: _difficulty,
      difficultyLocked: _locked,
      overrides: AssignmentOverrides(
        hintsOn: _hints,
        questionCount: int.tryParse(_questions.text.trim()),
        timeLimitSeconds: _timeLimitOn
            ? int.tryParse(_timeLimit.text.trim())
            : null,
        tapToPlace: _tapToPlace ? true : null,
      ),
      guidance: _home ? _guidance.value : const ParentGuidance(),
    );
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = _draft();
      final existing = widget.existing;
      final replacing = widget.replacing;
      if (existing != null) {
        await backend.updateAssignment(widget.childId, existing.id, draft);
      } else if (replacing != null) {
        await backend.replaceAssignment(widget.childId, replacing, draft);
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final theme = Theme.of(context);
    final a = widget.activity;
    final locale = widget.childLocale;
    final localeMissing = locale != null && !a.locales.contains(locale);
    final goals = [
      for (final g in widget.plan?.goals ?? const <PlanGoal>[])
        if (g.status != GoalStatus.closed) g,
    ];
    const gap = SizedBox(height: BenaaSpacing.md);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: BenaaSpacing.xs),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return Scaffold(
      key: const Key('assignPanel'),
      backgroundColor: tokens.surfaceCard,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: tokens.surfaceCard,
        title: Text(
          widget.existing != null
              ? l.dashEditAssignment
              : widget.replacing != null
              ? l.dashReplace
              : l.dashAssignTitle,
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
        padding: const EdgeInsets.all(BenaaSpacing.lg),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  activityTitle(context, a.title, a.activityId),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: BenaaFonts.bold,
                  ),
                ),
              ),
              CodeChip('${a.activityId} v${a.version}', tone: ChipTone.neutral),
            ],
          ),
          if (localeMissing)
            Padding(
              padding: const EdgeInsets.only(top: BenaaSpacing.sm),
              child: StatusChip(
                l.dashLocaleWarning,
                key: const Key('localeWarning'),
                tone: ChipTone.attention,
                icon: Icons.translate,
              ),
            ),
          gap,
          DropdownButtonFormField<String?>(
            key: const Key('assignGoal'),
            isExpanded: true,
            initialValue: _goalId,
            decoration: InputDecoration(labelText: l.dashAssignGoal),
            items: [
              DropdownMenuItem<String?>(
                child: Text(l.dashSkillOnly(a.primarySkill)),
              ),
              for (final g in goals)
                DropdownMenuItem<String?>(
                  value: g.id,
                  child: Text(
                    g.clinicalText.isEmpty
                        ? g.skillId
                        : '${g.skillId} – ${g.clinicalText}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _goalId = v),
          ),
          gap,
          label(l.dashPlace),
          SegmentedButton<AssignmentPlace>(
            key: const Key('assignPlace'),
            segments: [
              for (final p in AssignmentPlace.values)
                ButtonSegment(
                  value: p,
                  label: Text(placeLabel(l, p)),
                  enabled: p == AssignmentPlace.center || a.suitableForHome,
                ),
            ],
            selected: {_place},
            onSelectionChanged: (s) => setState(() => _place = s.first),
          ),
          gap,
          label(l.dashFrequency),
          Row(
            children: [
              IconButton(
                key: const Key('freqMinus'),
                tooltip: l.dashLess,
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _frequency > 1
                    ? () => setState(() => _frequency--)
                    : null,
              ),
              Text(
                l.dashPerWeek('$_frequency'),
                key: const Key('assignFrequency'),
              ),
              IconButton(
                key: const Key('freqPlus'),
                tooltip: l.dashMore,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _frequency < 14
                    ? () => setState(() => _frequency++)
                    : null,
              ),
            ],
          ),
          Wrap(
            spacing: BenaaSpacing.xs,
            runSpacing: BenaaSpacing.xs,
            children: [
              for (final d in const [6, 7, 1, 2, 3, 4, 5])
                FilterChip(
                  key: Key('day_$d'),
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
          label(l.dashDifficulty),
          Row(
            children: [
              SizedBox(
                width: 140,
                child: DropdownButtonFormField<String>(
                  key: const Key('assignDifficulty'),
                  isExpanded: true,
                  initialValue: _difficulty,
                  items: [
                    for (final d in difficultyLabels)
                      DropdownMenuItem(value: d, child: Text(d)),
                  ],
                  onChanged: (v) =>
                      setState(() => _difficulty = v ?? _difficulty),
                ),
              ),
              const Spacer(),
              Text(l.dashLockDifficulty),
              Switch(
                key: const Key('assignLock'),
                value: _locked,
                onChanged: (v) => setState(() => _locked = v),
              ),
            ],
          ),
          const SizedBox(height: BenaaSpacing.sm),
          // FR-AS-05: `fixed` (default) or `recommend` (W07 shows
          // suggestions; the specialist decides, BK-089). No automatic
          // changes **[Assumption – pending D6]**.
          SegmentedButton<DifficultyMode>(
            key: const Key('assignMode'),
            segments: [
              ButtonSegment(
                value: DifficultyMode.fixed,
                label: Text(l.dashModeFixed),
              ),
              ButtonSegment(
                value: DifficultyMode.recommend,
                label: Text(l.dashModeRecommend),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (v) => setState(() => _mode = v.first),
          ),
          if (_mode == DifficultyMode.recommend)
            Padding(
              padding: const EdgeInsets.only(top: BenaaSpacing.xs),
              child: Text(
                _locked ? l.dashModeRecommendLocked : l.dashModeRecommendHint,
                key: const Key('assignModeHint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ),
          gap,
          label(l.dashOverrides),
          SwitchListTile(
            key: const Key('assignHints'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashHintsOn),
            value: _hints,
            onChanged: (v) => setState(() => _hints = v),
          ),
          TextField(
            key: const Key('assignQuestions'),
            controller: _questions,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.dashQuestionCount),
          ),
          SwitchListTile(
            key: const Key('assignTimeLimit'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashTimeLimit),
            subtitle: Text(l.dashTimeLimitOff),
            value: _timeLimitOn,
            onChanged: (v) => setState(() => _timeLimitOn = v),
          ),
          if (_timeLimitOn)
            TextField(
              key: const Key('assignTimeLimitSeconds'),
              controller: _timeLimit,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.dashSeconds),
            ),
          SwitchListTile(
            key: const Key('assignTapToPlace'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashTapToPlace),
            value: _tapToPlace,
            onChanged: (v) => setState(() => _tapToPlace = v),
          ),
          if (_home) ...[
            gap,
            label(l.dashParentGuidance),
            for (final (key, title) in [
              ('whatItTrains', l.dashGuidanceWhat),
              ('howToHelp', l.dashGuidanceHow),
              ('howLong', l.dashGuidanceHowLong),
              ('ifFrustrated', l.dashGuidanceFrustrated),
            ]) ...[
              Text(title, style: theme.textTheme.labelLarge),
              TextField(
                key: Key('guidance_${key}_ar'),
                controller: _guidance.fields[key]!.$1,
                textDirection: TextDirection.rtl,
                maxLength: 300,
                decoration: InputDecoration(labelText: l.dashLocaleArabic),
              ),
              TextField(
                key: Key('guidance_${key}_en'),
                controller: _guidance.fields[key]!.$2,
                textDirection: TextDirection.ltr,
                maxLength: 300,
                decoration: InputDecoration(labelText: l.dashLocaleEnglish),
              ),
            ],
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: BenaaSpacing.sm),
              child: Text(
                _error!,
                key: const Key('assignError'),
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
          padding: const EdgeInsets.all(BenaaSpacing.md),
          child: FilledButton.icon(
            key: const Key('assignSave'),
            icon: const Icon(Icons.check),
            label: Text(l.dashSave),
            onPressed: _busy ? null : _save,
          ),
        ),
      ),
    );
  }
}
