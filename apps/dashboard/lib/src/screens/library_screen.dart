import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/assign_panel.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';
import '../widgets/preview_player.dart';

/// W05 – activity library (BK-069; FR-LIB-01 – FR-LIB-06, FR-LIB-09,
/// FR-LIB-11). Lists published activity versions with filters by domain,
/// skill, level, engine, locale and home suitability. "Preview" plays the
/// activity without recording anything. Opened for a child
/// (`?child=<id>`), "assign" opens W06; with `&replace=<assignment>` it
/// replaces that assignment.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.childId, this.replacing});

  final String? childId;
  final String? replacing;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryData {
  const _LibraryData(this.activities, this.child, this.plan);

  final List<LibraryActivity> activities;
  final ChildSummary? child;
  final ChildPlan? plan;
}

class _LibraryScreenState extends State<LibraryScreen> {
  Future<_LibraryData>? _data;
  final _search = TextEditingController();
  String? _domain;
  String? _skill;
  String? _level;
  String? _engine;
  ContentLocale? _locale;
  bool _homeOnly = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_LibraryData> _load() async {
    final backend = DashboardScope.of(context).backend;
    final activities = await backend.library();
    final childId = widget.childId;
    if (childId == null) return _LibraryData(activities, null, null);
    final mine = await backend.listAssignedChildren();
    final child = mine.where((c) => c.id == childId).firstOrNull;
    final plan = child == null ? null : await backend.childPlan(childId);
    return _LibraryData(activities, child, plan);
  }

  void _reload() => setState(() {
    _data = _load();
  });

  LibraryFilter get _filter => LibraryFilter(
    text: _search.text,
    domain: _domain,
    skillId: _skill,
    level: _level,
    engineId: _engine,
    locale: _locale,
    homeOnly: _homeOnly,
  );

  Future<void> _assign(_LibraryData data, LibraryActivity a) async {
    final child = data.child;
    if (child == null) return;
    final saved = await showAssignPanel(
      context,
      childId: child.id,
      childLocale: child.contentLocale,
      activity: a,
      plan: data.plan,
      replacing: widget.replacing,
    );
    if (saved && mounted) context.go(DashRoutes.plan(child.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<_LibraryData>(
      future: _data,
      onRetry: _reload,
      builder: (context, data) {
        final all = data.activities;
        final shown = [
          for (final a in all)
            if (_filter.matches(a)) a,
        ];
        List<String> values(Iterable<String?> v) =>
            ({for (final x in v) ?x}.toList()..sort());
        final child = data.child;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: child == null
                  ? l.dashLibraryTitle
                  : l.dashLibraryForChild(child.displayName),
              subtitle: widget.replacing != null
                  ? l.dashLibraryReplacing
                  : l.dashLibrarySubtitle,
              leading: child == null
                  ? null
                  : IconButton(
                      key: const Key('libraryBack'),
                      tooltip: l.dashBackToPlan,
                      icon: const BackButtonIcon(),
                      onPressed: () => context.go(DashRoutes.plan(child.id)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BenaaSpacing.lg,
                0,
                BenaaSpacing.lg,
                BenaaSpacing.md,
              ),
              child: Wrap(
                spacing: BenaaSpacing.sm,
                runSpacing: BenaaSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      key: const Key('librarySearch'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l.dashSearchHint,
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                      ),
                    ),
                  ),
                  _Filter(
                    key: const Key('filterDomain'),
                    label: l.dashFilterDomain,
                    value: _domain,
                    values: values(all.map((a) => a.domain)),
                    onChanged: (v) => setState(() => _domain = v),
                  ),
                  _Filter(
                    key: const Key('filterSkill'),
                    label: l.dashFilterSkill,
                    value: _skill,
                    values: values([
                      for (final a in all) ...[
                        a.primarySkill,
                        ...a.secondarySkills,
                      ],
                    ]),
                    onChanged: (v) => setState(() => _skill = v),
                  ),
                  _Filter(
                    key: const Key('filterLevel'),
                    label: l.dashFilterLevel,
                    value: _level,
                    values: values(all.map((a) => a.difficulty ?? a.level)),
                    onChanged: (v) => setState(() => _level = v),
                  ),
                  _Filter(
                    key: const Key('filterEngine'),
                    label: l.dashFilterEngine,
                    value: _engine,
                    values: values(all.map((a) => a.engineId)),
                    onChanged: (v) => setState(() => _engine = v),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<ContentLocale?>(
                      key: const Key('filterLocale'),
                      isExpanded: true,
                      initialValue: _locale,
                      decoration: InputDecoration(
                        labelText: l.dashFilterLocale,
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem<ContentLocale?>(
                          child: Text(l.dashAll),
                        ),
                        for (final c in ContentLocale.values)
                          DropdownMenuItem(
                            value: c,
                            child: Text(localeLabel(l, c)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _locale = v),
                    ),
                  ),
                  FilterChip(
                    key: const Key('filterHome'),
                    label: Text(l.dashFilterHome),
                    selected: _homeOnly,
                    onSelected: (v) => setState(() => _homeOnly = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? EmptyState(icon: Icons.search_off, message: l.dashNoMatch)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = (constraints.maxWidth / 420)
                            .floor()
                            .clamp(1, 3);
                        return GridView.count(
                          key: const Key('libraryGrid'),
                          padding: const EdgeInsets.fromLTRB(
                            BenaaSpacing.lg,
                            0,
                            BenaaSpacing.lg,
                            BenaaSpacing.lg,
                          ),
                          crossAxisCount: columns,
                          mainAxisSpacing: BenaaSpacing.md,
                          crossAxisSpacing: BenaaSpacing.md,
                          childAspectRatio: 1.9,
                          children: [
                            for (final a in shown)
                              _ActivityCard(
                                activity: a,
                                childLocale: child?.contentLocale,
                                onAssign: child == null
                                    ? null
                                    : () => _assign(data, a),
                              ),
                          ],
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

class _Filter extends StatelessWidget {
  const _Filter({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<String> values;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      width: 170,
      child: DropdownButtonFormField<String?>(
        isExpanded: true,
        initialValue: value,
        decoration: InputDecoration(labelText: label, isDense: true),
        items: [
          DropdownMenuItem<String?>(child: Text(l.dashAll)),
          for (final v in values)
            DropdownMenuItem(
              value: v,
              child: Text(v, textDirection: TextDirection.ltr),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.childLocale,
    required this.onAssign,
  });

  final LibraryActivity activity;
  final ContentLocale? childLocale;
  final VoidCallback? onAssign;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final theme = Theme.of(context);
    final a = activity;
    final title = activityTitle(context, a.title, a.activityId);
    final objective = a.objective.of(uiLanguage(context));
    final localeMissing =
        childLocale != null && !a.locales.contains(childLocale);
    return Material(
      key: Key('activity_${a.activityId}'),
      color: tokens.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(BenaaRadius.md)),
        side: BorderSide(color: tokens.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BenaaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.ink,
                      fontWeight: BenaaFonts.bold,
                    ),
                  ),
                ),
                CodeChip('v${a.version}', tone: ChipTone.neutral),
              ],
            ),
            const SizedBox(height: BenaaSpacing.xs),
            Wrap(
              spacing: BenaaSpacing.xs,
              runSpacing: BenaaSpacing.xxs,
              children: [
                CodeChip(a.primarySkill),
                for (final s in a.secondarySkills)
                  CodeChip(s, tone: ChipTone.neutral),
                CodeChip(a.engineId, tone: ChipTone.neutral),
                if (a.difficulty != null)
                  StatusChip(l.dashDifficultyValue(a.difficulty!)),
                for (final c in a.locales) StatusChip(localeLabel(l, c)),
                if (a.suitableForHome)
                  StatusChip(
                    l.dashSuitableForHome,
                    tone: ChipTone.positive,
                    icon: Icons.home_outlined,
                  ),
                if (localeMissing)
                  StatusChip(
                    l.dashLocaleWarning,
                    key: Key('localeWarning_${a.activityId}'),
                    tone: ChipTone.attention,
                    icon: Icons.translate,
                  ),
              ],
            ),
            const SizedBox(height: BenaaSpacing.xs),
            Expanded(
              child: Text(
                [
                  if (objective.isNotEmpty) objective,
                  [
                    if (a.questionCount != null)
                      l.dashQuestionsValue('${a.questionCount}'),
                    if (a.distractorCount != null)
                      l.dashDistractorsValue('${a.distractorCount}'),
                    if (a.hintLevels.isNotEmpty)
                      l.dashHintLevelsValue(a.hintLevels.join('، ')),
                    a.timeLimitSeconds == null
                        ? l.dashTimeLimitOff
                        : l.dashTimeLimitValue('${a.timeLimitSeconds}'),
                  ].join(' · '),
                ].join('\n'),
                overflow: TextOverflow.fade,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ),
            Row(
              children: [
                OutlinedButton.icon(
                  key: Key('preview_${a.activityId}'),
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(l.dashPreview),
                  onPressed: () => showPreview(
                    context,
                    activityId: a.activityId,
                    title: title,
                  ),
                ),
                const Spacer(),
                if (onAssign != null)
                  FilledButton.icon(
                    key: Key('assign_${a.activityId}'),
                    icon: const Icon(Icons.add_task),
                    label: Text(l.dashAssign),
                    onPressed: onAssign,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
