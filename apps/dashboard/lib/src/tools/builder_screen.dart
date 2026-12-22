import 'dart:convert';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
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
import 'offscreen_catalog.dart';

/// Activity builder (BK-092, D28 later option): specialists build an
/// activity for an engine the app already plays, from a picture bank the
/// app already has, without JSON files. The output has the schema of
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
  final Map<String, TextEditingController> _params = {};
  final _questions = TextEditingController();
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
    for (final c in [..._text.values, ..._params.values, _questions]) {
      c.dispose();
    }
    super.dispose();
  }

  void _start(BuilderTemplate t) {
    for (final c in [..._text.values, ..._params.values]) {
      c.dispose();
    }
    _text.clear();
    _params.clear();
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
    for (final e in d.engineParams.entries) {
      final v = e.value;
      _params[e.key] = TextEditingController(
        text: v is String || v is num ? '$v' : jsonEncode(v),
      );
    }
    _questions.text = '${d.questionCount}';
    _draft = d;
    _issues = null;
    _saved = null;
    _error = null;
  }

  /// Copies the fields into the draft. Returns false when a field cannot
  /// be read (a number or JSON value).
  bool _sync() {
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
    final q = int.tryParse(_questions.text.trim());
    if (q == null) return false;
    d.questionCount = q;
    for (final e
        in d.template.config['engineParams'] is Map
            ? (d.template.config['engineParams']! as Map).entries
            : const <MapEntry<Object?, Object?>>[]) {
      final key = '${e.key}';
      final raw = _params[key]!.text.trim();
      final Object? value;
      if (e.value is int) {
        value = int.tryParse(raw);
      } else if (e.value is num) {
        value = num.tryParse(raw);
      } else if (e.value is String) {
        value = raw;
      } else {
        try {
          value = jsonDecode(raw);
        } on FormatException {
          return false;
        }
      }
      if (value == null) return false;
      d.engineParams[key] = value;
    }
    return true;
  }

  PictureBank? _bank(_Loaded data) => data.catalog.banks
      .where((b) => b.contentSetId == _draft?.contentSetId)
      .firstOrNull;

  bool _check(_Loaded data) {
    final ok = _sync();
    setState(() {
      _issues = ok
          ? checkBuilderDraft(_draft!, _bank(data))
          : [const BuilderIssue('engineParams', 'not a valid value')];
    });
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

  Future<void> _showFiles() async {
    final l = AppLocalizations.of(context);
    _sync();
    final files = _saved?.files ?? _draft!.files();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('builderFilesDialog'),
        title: Text(l.dashBuilderFiles),
        content: SizedBox(
          width: 640,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(l.dashBuilderFilesNote),
              for (final e in files.entries) ...[
                const SizedBox(height: BinaaSpacing.sm),
                CodeChip('content/${e.key}', tone: ChipTone.neutral),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    e.value,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ],
            ],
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
      showMessage(context, l.dashBuilderSaved(saved.activity.activityId));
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
    final skills = {...data.skills, d.primarySkill}.toList()..sort();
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
    final tagOptions = [
      for (final e in (bank?.tags ?? const <String, Set<String>>{}).entries)
        for (final v in e.value.toList()..sort()) '${e.key}=$v',
    ];
    final currentTag = d.itemTags.isEmpty
        ? null
        : '${d.itemTags.keys.first}=${d.itemTags.values.first}';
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
              decoration: InputDecoration(labelText: l.dashBuilderEngine),
              items: [
                for (final t in data.catalog.templates)
                  DropdownMenuItem(
                    value: t.engineId,
                    child: Text(t.engineId, textDirection: TextDirection.ltr),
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
              decoration: InputDecoration(labelText: l.dashBuilderBank),
              items: [
                for (final b in data.catalog.banks)
                  DropdownMenuItem(
                    value: b.contentSetId,
                    child: Text(
                      '${b.contentSetId} · ${l.dashBuilderPictures('${b.itemCount}')}',
                    ),
                  ),
              ],
              onChanged: (v) => setState(() {
                d.contentSetId = v ?? d.contentSetId;
                d.itemTags = {};
                _issues = null;
              }),
            ),
          ),
          gap,
          pair(
            DropdownButtonFormField<String?>(
              key: const Key('builderTags'),
              isExpanded: true,
              initialValue: tagOptions.contains(currentTag) ? currentTag : null,
              decoration: InputDecoration(labelText: l.dashBuilderTags),
              items: [
                DropdownMenuItem<String?>(
                  child: Text(l.dashBuilderAllPictures),
                ),
                for (final t in tagOptions)
                  DropdownMenuItem<String?>(value: t, child: Text(t)),
              ],
              onChanged: (v) => setState(() {
                d.itemTags = v == null
                    ? {}
                    : {v.split('=').first: v.split('=').last};
                _issues = null;
              }),
            ),
            DropdownButtonFormField<String>(
              key: const Key('builderSkill'),
              isExpanded: true,
              initialValue: d.primarySkill,
              decoration: InputDecoration(labelText: l.dashBuilderSkill),
              items: [
                for (final s in skills)
                  DropdownMenuItem(value: s, child: Text(s)),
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
                  DropdownMenuItem(value: x, child: Text(x)),
              ],
              onChanged: (v) =>
                  setState(() => d.difficulty = v ?? d.difficulty),
            ),
            TextField(
              key: const Key('builderQuestions'),
              controller: _questions,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.dashQuestionCount),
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
          for (final e in _params.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
              child: TextField(
                key: Key('builderParam_${e.key}'),
                controller: e.value,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: e.key),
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
                decoration: InputDecoration(labelText: _textLabel(l, e.key)),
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
              for (final i in _issues!)
                Padding(
                  padding: const EdgeInsets.only(top: BinaaSpacing.xxs),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: CodeChip('$i', tone: ChipTone.negative),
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
              OutlinedButton.icon(
                key: const Key('builderShowFiles'),
                icon: const Icon(Icons.data_object),
                label: Text(l.dashBuilderFiles),
                onPressed: _showFiles,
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
                  Expanded(
                    child: Text(l.dashBuilderSaved(s.activity.activityId)),
                  ),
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

  String _textLabel(AppLocalizations l, String key) {
    final parts = key.split('|');
    final locale = parts.first == 'ar'
        ? l.dashLocaleArabic
        : l.dashLocaleEnglish;
    final gender = parts.length > 2
        ? ' · ${parts[2] == 'boy' ? l.dashBuilderBoy : l.dashBuilderGirl}'
        : '';
    return '${parts[1]} · $locale$gender';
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
                      v.activity.activityId,
                    ),
                  ),
                  subtitle: Wrap(
                    spacing: BinaaSpacing.xs,
                    runSpacing: BinaaSpacing.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CodeChip(
                        '${v.activity.activityId} v${v.activity.version}',
                        tone: ChipTone.neutral,
                      ),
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
