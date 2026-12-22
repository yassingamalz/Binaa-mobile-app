import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/assign_panel.dart' show difficultyLabels;
import '../widgets/common.dart';
import '../widgets/labels.dart';
import '../widgets/preview_player.dart';
import 'activity_builder.dart';
import 'ai_support.dart';
import 'builder_labels.dart';
import 'offscreen_catalog.dart';

/// Activity builder (BK-092, D28 later option): specialists build an
/// activity for an engine the app already plays, from a picture bank the
/// app already has, with plain names and only choices that work (BK-124).
/// The output has the schema of
/// BK-053, is checked with the app's loader rules, can be previewed, and
/// is saved as a `draft` that goes through the W10 review (BK-062):
/// "send to review" → approved by a reviewer who is not the author →
/// published by an admin. Only published versions can be assigned (D48).
class BuilderScreen extends StatefulWidget {
  const BuilderScreen({super.key, this.read, this.list});

  /// Bundled content reader and asset lister (replaced in tests).
  final PreviewReader? read;
  final AssetLister? list;

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _Loaded {
  const _Loaded(this.catalog, this.skills);

  final BuilderCatalog catalog;
  final List<String> skills;
}

class _BuilderScreenState extends State<BuilderScreen> {
  Future<_Loaded>? _data;
  Future<List<BuilderVersion>>? _versions;
  BuilderDraft? _draft;
  final Map<String, TextEditingController> _text = {};
  List<BuilderIssue>? _issues;
  BuilderVersion? _saved;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
    _versions ??= DashboardScope.of(context).backend.builderVersions();
  }

  Future<_Loaded> _load() async {
    final backend = DashboardScope.of(context).backend;
    final catalog = await loadBuilderCatalog(
      read: widget.read,
      list: widget.list,
    );
    final skills = await backend.goalSkillIds();
    if (catalog.templates.isNotEmpty && _draft == null) {
      _start(catalog.templates.first);
    }
    return _Loaded(catalog, skills);
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _start(BuilderTemplate t) {
    for (final c in _text.values) {
      c.dispose();
    }
    _text.clear();
    final d = BuilderDraft.fromTemplate(t);
    for (final e in d.texts.entries) {
      for (final t in e.value.entries) {
        final v = t.value;
        if (v is Map) {
          for (final g in const ['boy', 'girl']) {
            _text['${e.key.wire}|${t.key}|$g'] = TextEditingController(
              text: '${v[g] ?? ''}',
            );
          }
        } else {
          _text['${e.key.wire}|${t.key}'] = TextEditingController(text: '$v');
        }
      }
    }
    _draft = d;
    _issues = null;
    _saved = null;
    _error = null;
  }

  /// Copies the text fields into the draft.
  void _sync() {
    final d = _draft!;
    for (final e in d.texts.entries) {
      for (final key in e.value.keys.toList()) {
        final v = e.value[key];
        if (v is Map) {
          e.value[key] = {
            for (final g in const ['boy', 'girl'])
              g: _text['${e.key.wire}|$key|$g']!.text.trim(),
          };
        } else {
          e.value[key] = _text['${e.key.wire}|$key']!.text.trim();
        }
      }
    }
  }

  PictureBank? _bank(_Loaded data) => data.catalog.banks
      .where((b) => b.contentSetId == _draft?.contentSetId)
      .firstOrNull;

  bool _check(_Loaded data) {
    _sync();
    setState(() => _issues = checkBuilderDraft(_draft!, _bank(data)));
    return _issues!.isEmpty;
  }

  Future<String> _readWithDraft(String path, Map<String, String> files) async =>
      files[path] ?? await (widget.read ?? bundledContent)(path);

  Future<void> _preview(_Loaded data) async {
    final l = AppLocalizations.of(context);
    if (!_check(data)) return;
    final d = _draft!;
    final files = d.files();
    await showPreview(
      context,
      activityId: builderPlaceholderId(d.domain),
      title:
          '${d.texts[ContentLocale.fromWire(uiLanguage(context))]?['title'] ?? l.dashBuilderTitle}',
      read: (p) => _readWithDraft(p, files),
    );
  }

  Future<void> _aiDraft(AiSupport ai) async {
    final l = AppLocalizations.of(context);
    final d = _draft!;
    try {
      final t = await ai.draftActivityTexts(
        engineId: d.engineId,
        primarySkill: d.primarySkill,
      );
      if (!mounted) return;
      setState(() {
        for (final loc in d.locales) {
          final title = loc == ContentLocale.ar ? t.title.ar : t.title.en;
          final instr = loc == ContentLocale.ar
              ? t.instruction.ar
              : t.instruction.en;
          _text['${loc.wire}|title']?.text = title;
          for (final g in const ['boy', 'girl']) {
            _text['${loc.wire}|instruction|$g']?.text = instr;
          }
          _text['${loc.wire}|instruction']?.text = instr;
        }
        d.aiGenerated = true;
      });
    } on Object {
      if (mounted) setState(() => _error = l.dashAiFailed);
    }
  }

  Future<void> _save(_Loaded data) async {
    final l = AppLocalizations.of(context);
    if (!_check(data)) return;
    final backend = DashboardScope.of(context).backend;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await backend.saveBuilderDraft(_draft!.submission());
      if (!mounted) return;
      showMessage(context, _savedText(saved));
      setState(() {
        _saved = saved;
        _versions = backend.builderVersions();
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _savedText(BuilderVersion v) => AppLocalizations.of(context)
      .dashBuilderSaved(
        activityTitle(context, v.activity.title, engineId: v.activity.engineId),
      );

  Future<void> _submit(BuilderVersion v) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final ok = await runAction(
      context,
      () => backend.submitForReview(v.activity.activityId, v.activity.version),
      done: l.dashBuilderSubmitted,
    );
    if (ok && mounted) {
      setState(() {
        _versions = backend.builderVersions();
        if (_saved?.activity.key == v.activity.key) _saved = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<_Loaded>(
      future: _data,
      onRetry: () => setState(() => _data = _load()),
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l.dashBuilderTitle,
            subtitle: l.dashBuilderSubtitle,
            leading: IconButton(
              key: const Key('builderBack'),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const BackButtonIcon(),
              onPressed: () => context.go(DashRoutes.content),
            ),
          ),
          Expanded(
            child: ListView(
              key: const Key('builderScreen'),
              padding: const EdgeInsets.fromLTRB(
                BinaaSpacing.lg,
                0,
                BinaaSpacing.lg,
                BinaaSpacing.lg,
              ),
              children: [
                _form(context, data),
                const SizedBox(height: BinaaSpacing.md),
                _versionsCard(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _form(BuildContext context, _Loaded data) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final d = _draft;
    if (d == null) {
      return EmptyState(
        icon: Icons.construction_outlined,
        message: l.dashBuilderNoEngines,
      );
    }
    final ai = AiSupportScope.of(context);
    final bank = _bank(data);
    // Only choices that work with the game are listed; the one in use
    // stays visible.
    final skills = skillsByName(l, [
      for (final s in data.skills)
        if (s == d.primarySkill ||
            bank == null ||
            builderFits(d, bank, primarySkill: s))
          s,
      d.primarySkill,
    ]);
    final engines = [...data.catalog.templates]
      ..sort(
        (a, b) =>
            gameTypeName(l, a.engineId).compareTo(gameTypeName(l, b.engineId)),
      );
    final banks = [
      for (final b in data.catalog.banks)
        if (b.contentSetId == d.contentSetId ||
            builderFits(d, b, itemTags: const {}))
          b,
    ];
    final counts = {
      if (bank != null) ...fittingQuestionCounts(d, bank),
      d.questionCount,
    }.toList()..sort();
    final settings = builderSettings(l, d, bank);
    void changed(VoidCallback change) => setState(() {
      change();
      final b = _bank(data);
      if (b != null) fitQuestionCount(d, b);
      _issues = null;
    });
    const gap = SizedBox(height: BinaaSpacing.md);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    Widget pair(Widget a, Widget b) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: BinaaSpacing.md),
              Expanded(child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              a,
              const SizedBox(height: BinaaSpacing.md),
              b,
            ],
          );
    final currentTag = d.itemTags.isEmpty
        ? null
        : '${d.itemTags.keys.first}=${d.itemTags.values.first}';
    // Group of pictures → its name. Groups that mean the same (two tags)
    // are listed once.
    final tagOptions = <String, String>{};
    if (currentTag != null) {
      final MapEntry(:key, :value) = d.itemTags.entries.first;
      tagOptions[currentTag] = tagName(l, key, value) ?? l.dashBuilderTagOther;
    }
    for (final e in (bank?.tags ?? const <String, Set<String>>{}).entries) {
      for (final v in e.value) {
        final name = tagName(l, e.key, v);
        if (name != null &&
            !tagOptions.containsValue(name) &&
            builderFits(d, bank!, itemTags: {e.key: v})) {
          tagOptions['${e.key}=$v'] = name;
        }
      }
    }
    final allPicturesFit =
        currentTag == null ||
        bank == null ||
        builderFits(d, bank, itemTags: const {});
    return SectionCard(
      key: const Key('builderForm'),
      title: l.dashBuilderFormTitle,
      icon: Icons.construction_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.dashBuilderNotice,
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
          gap,
          pair(
            DropdownButtonFormField<String>(
              key: const Key('builderEngine'),
              isExpanded: true,
              initialValue: d.engineId,
              decoration: InputDecoration(
                labelText: l.dashBuilderEngine,
                helperText: l.dashBuilderGameHelp,
                helperMaxLines: 3,
              ),
              items: [
                for (final t in engines)
                  DropdownMenuItem(
                    value: t.engineId,
                    child: Text(gameTypeName(l, t.engineId)),
                  ),
              ],
              onChanged: (v) => setState(
                () => _start(
                  data.catalog.templates.firstWhere((t) => t.engineId == v),
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              key: const Key('builderBank'),
              isExpanded: true,
              initialValue: bank?.contentSetId,
              decoration: InputDecoration(
                labelText: l.dashBuilderBank,
                helperText: l.dashBuilderBankHelp,
                helperMaxLines: 3,
              ),
              items: [
                for (final b in banks)
                  DropdownMenuItem(
                    value: b.contentSetId,
                    child: Text(
                      '${bankName(l, b.contentSetId)} · ${l.dashBuilderPictures('${b.itemCount}')}',
                    ),
                  ),
              ],
              onChanged: (v) => changed(() {
                d.contentSetId = v ?? d.contentSetId;
                d.itemTags = {};
              }),
            ),
          ),
          gap,
          pair(
            DropdownButtonFormField<String?>(
              key: const Key('builderTags'),
              isExpanded: true,
              initialValue: currentTag,
              decoration: InputDecoration(labelText: l.dashBuilderTags),
              items: [
                if (allPicturesFit)
                  DropdownMenuItem<String?>(
                    child: Text(l.dashBuilderAllPictures),
                  ),
                for (final t in tagOptions.entries)
                  DropdownMenuItem<String?>(value: t.key, child: Text(t.value)),
              ],
              onChanged: (v) => changed(() {
                d.itemTags = v == null
                    ? {}
                    : {v.split('=').first: v.split('=').last};
              }),
            ),
            DropdownButtonFormField<String>(
              key: const Key('builderSkill'),
              isExpanded: true,
              initialValue: d.primarySkill,
              decoration: InputDecoration(
                labelText: l.dashBuilderSkill,
                helperText: l.dashBuilderSkillHelp,
                helperMaxLines: 3,
              ),
              items: [
                for (final s in skills)
                  DropdownMenuItem(value: s, child: Text(skillName(l, s))),
              ],
              onChanged: (v) => setState(() {
                d.primarySkill = v ?? d.primarySkill;
                _issues = null;
              }),
            ),
          ),
          gap,
          pair(
            DropdownButtonFormField<String>(
              key: const Key('builderDifficulty'),
              isExpanded: true,
              initialValue: difficultyLabels.contains(d.difficulty)
                  ? d.difficulty
                  : difficultyLabels.first,
              decoration: InputDecoration(labelText: l.dashDifficulty),
              items: [
                for (final x in difficultyLabels)
                  DropdownMenuItem(value: x, child: Text(levelName(l, x))),
              ],
              onChanged: (v) =>
                  setState(() => d.difficulty = v ?? d.difficulty),
            ),
            DropdownButtonFormField<int>(
              key: const Key('builderQuestions'),
              isExpanded: true,
              initialValue: d.questionCount,
              decoration: InputDecoration(
                labelText: l.dashQuestionCount,
                helperText: l.dashBuilderQuestionsHelp,
                helperMaxLines: 3,
              ),
              items: [
                for (final n in counts)
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (v) => setState(() {
                d.questionCount = v ?? d.questionCount;
                _issues = null;
              }),
            ),
          ),
          SwitchListTile(
            key: const Key('builderHome'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashBuilderHome),
            value: d.suitableForHome,
            onChanged: (v) => setState(() => d.suitableForHome = v),
          ),
          gap,
          Text(l.dashBuilderSettings, style: theme.textTheme.titleSmall),
          const SizedBox(height: BinaaSpacing.xs),
          if (settings.length < d.engineParams.length)
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
              child: Text(
                l.dashBuilderSettingsKept,
                key: const Key('builderSettingsKept'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ),
          for (var i = 0; i < settings.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
              child: pair(
                _setting(d, settings[i], changed),
                i + 1 < settings.length
                    ? _setting(d, settings[i + 1], changed)
                    : const SizedBox.shrink(),
              ),
            ),
          gap,
          Text(l.dashBuilderTexts, style: theme.textTheme.titleSmall),
          const SizedBox(height: BinaaSpacing.xs),
          Wrap(
            spacing: BinaaSpacing.sm,
            runSpacing: BinaaSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                key: const Key('builderAi'),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(l.dashBuilderAiDraft),
                onPressed: ai.available ? () => _aiDraft(ai) : null,
              ),
              if (!ai.available)
                StatusChip(
                  l.dashAiOff,
                  key: const Key('builderAiOff'),
                  tone: ChipTone.neutral,
                  icon: Icons.block_outlined,
                ),
              if (d.aiGenerated)
                StatusChip(
                  l.dashAiGenerated,
                  key: const Key('builderAiGenerated'),
                  tone: ChipTone.attention,
                  icon: Icons.auto_awesome,
                ),
            ],
          ),
          const SizedBox(height: BinaaSpacing.sm),
          for (final e in _text.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
              child: TextField(
                key: Key('builderText_${e.key}'),
                controller: e.value,
                textDirection: e.key.startsWith('ar|')
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                maxLength: 120,
                decoration: InputDecoration(labelText: _textLabel(l, d, e.key)),
              ),
            ),
          if (_issues != null) ...[
            if (_issues!.isEmpty)
              StatusChip(
                l.dashBuilderValid,
                key: const Key('builderValid'),
                tone: ChipTone.positive,
                icon: Icons.check_circle_outline,
              )
            else ...[
              Text(
                l.dashBuilderInvalid,
                key: const Key('builderInvalid'),
                style: TextStyle(color: tokens.error),
              ),
              for (final i in {
                for (final x in _issues!) builderFix(l, x, d, bank),
              })
                Padding(
                  padding: const EdgeInsets.only(top: BinaaSpacing.xxs),
                  child: Text(
                    '• $i',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.ink,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: BinaaSpacing.sm),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
              child: Text(
                _error!,
                key: const Key('builderError'),
                style: TextStyle(color: tokens.error),
              ),
            ),
          Wrap(
            spacing: BinaaSpacing.sm,
            runSpacing: BinaaSpacing.sm,
            children: [
              OutlinedButton.icon(
                key: const Key('builderCheck'),
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(l.dashBuilderCheck),
                onPressed: () => _check(data),
              ),
              OutlinedButton.icon(
                key: const Key('builderPreview'),
                icon: const Icon(Icons.play_circle_outline),
                label: Text(l.dashPreview),
                onPressed: () => _preview(data),
              ),
              FilledButton.icon(
                key: const Key('builderSave'),
                icon: const Icon(Icons.save_outlined),
                label: Text(l.dashBuilderSave),
                onPressed: _busy ? null : () => _save(data),
              ),
            ],
          ),
          if (_saved case final s?) ...[
            gap,
            Container(
              key: const Key('builderSavedBanner'),
              padding: const EdgeInsets.all(BinaaSpacing.sm),
              decoration: BoxDecoration(
                color: tokens.surfaceTint,
                borderRadius: const BorderRadius.all(
                  Radius.circular(BinaaRadius.sm),
                ),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(_savedText(s))),
                  FilledButton.tonal(
                    key: const Key('builderSubmitSaved'),
                    onPressed: () => _submit(s),
                    child: Text(l.dashBuilderSubmit),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _setting(
    BuilderDraft d,
    BuilderSetting s,
    void Function(VoidCallback change) changed,
  ) {
    final value = d.engineParams[s.key];
    if (value is bool) {
      return SwitchListTile(
        key: Key('builderParam_${s.key}'),
        contentPadding: EdgeInsets.zero,
        title: Text(s.label),
        value: value,
        onChanged: (v) => changed(() => d.engineParams[s.key] = v),
      );
    }
    final known = s.options.any((o) => o.value == value);
    return DropdownButtonFormField<Object>(
      key: Key('builderParam_${s.key}'),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(
        labelText: s.label,
        helperText: s.help,
        helperMaxLines: 3,
      ),
      items: [
        for (final o in s.options)
          DropdownMenuItem(value: o.value, child: Text(o.label)),
        // A value of the model activity the list does not name.
        if (!known && value != null)
          DropdownMenuItem(
            value: value,
            child: Text(
              value is num
                  ? '$value'
                  : AppLocalizations.of(context).dashBuilderTagOther,
            ),
          ),
      ],
      onChanged: (v) => changed(() {
        if (v != null) d.engineParams[s.key] = v;
      }),
    );
  }

  String _textLabel(AppLocalizations l, BuilderDraft d, String key) {
    final parts = key.split('|');
    final locale = ContentLocale.fromWire(parts.first);
    final gender = parts.length > 2
        ? ' · ${parts[2] == 'boy' ? l.dashBuilderBoy : l.dashBuilderGirl}'
        : '';
    final name = builderTextLabel(l, parts[1], d.texts[locale]!.keys.toList());
    return '$name · ${localeLabel(l, locale)}$gender';
  }

  Widget _versionsCard(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('builderVersions'),
      title: l.dashBuilderVersions,
      icon: Icons.inventory_2_outlined,
      child: FutureBuilder<List<BuilderVersion>>(
        future: _versions,
        builder: (context, snap) {
          final list = snap.data;
          if (list == null) {
            return const SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (list.isEmpty) {
            return Text(
              l.dashBuilderNoVersions,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final v in list)
                ListTile(
                  key: Key('builderVersion_${v.activity.key}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    activityTitle(
                      context,
                      v.activity.title,
                      engineId: v.activity.engineId,
                    ),
                  ),
                  subtitle: Wrap(
                    spacing: BinaaSpacing.xs,
                    runSpacing: BinaaSpacing.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(l.dashVersionTitle('${v.activity.version}')),
                      StatusChip(
                        reviewStatusLabel(l, v.activity.reviewStatus),
                        tone: reviewStatusTone(v.activity.reviewStatus),
                      ),
                      if (v.activity.aiGenerated)
                        StatusChip(l.dashAiGenerated, icon: Icons.auto_awesome),
                      Text(
                        l.dashEntryBy(
                          v.authorName,
                          formatDay(context, v.createdAt),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: v.activity.reviewStatus == ReviewStatus.draft
                      ? TextButton(
                          key: Key('builderSubmit_${v.activity.key}'),
                          onPressed: () => _submit(v),
                          child: Text(l.dashBuilderSubmit),
                        )
                      : TextButton(
                          onPressed: () => context.go(DashRoutes.content),
                          child: Text(l.dashBuilderOpenReview),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}
