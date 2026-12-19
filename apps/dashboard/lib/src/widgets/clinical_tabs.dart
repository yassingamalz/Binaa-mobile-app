import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../scope.dart';
import 'common.dart';
import 'labels.dart';

/// W03 tabs of the clinical record (BK-049; FR-CP-05, FR-CP-07, FR-CP-08)
/// and of what is released to the guardians (BK-074; FR-PA-05, FR-MON-09).
///
/// Everything here is staff-only. Suggestions are computed from data
/// (criteria met, many assisted trials, no home activity) and never
/// worded as a diagnosis; they are never shown to guardians. Nothing is
/// visible to guardians until a specialist releases it; a release can be
/// revoked.

/// Reloadable list of a tab.
class _TabList<T> extends StatefulWidget {
  const _TabList({
    super.key,
    required this.load,
    required this.builder,
    this.header,
  });

  final Future<List<T>> Function() load;
  final Widget Function(
    BuildContext context,
    List<T> items,
    VoidCallback reload,
  )
  builder;
  final Widget Function(BuildContext context, VoidCallback reload)? header;

  @override
  State<_TabList<T>> createState() => _TabListState<T>();
}

class _TabListState<T> extends State<_TabList<T>> {
  late Future<List<T>> _items = widget.load();

  void _reload() => setState(() {
    _items = widget.load();
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header != null) widget.header!(context, _reload),
        Expanded(
          child: Loader<List<T>>(
            future: _items,
            onRetry: _reload,
            builder: (context, items) =>
                widget.builder(context, items, _reload),
          ),
        ),
      ],
    );
  }
}

const _padding = EdgeInsets.fromLTRB(
  BenaaSpacing.lg,
  0,
  BenaaSpacing.lg,
  BenaaSpacing.lg,
);

Widget _row(
  BuildContext context, {
  required Key key,
  required String title,
  String? body,
  String? meta,
  List<Widget> chips = const [],
  List<Widget> actions = const [],
}) {
  final tokens = BenaaTokens.of(context);
  final theme = Theme.of(context);
  return Container(
    key: key,
    margin: const EdgeInsets.only(bottom: BenaaSpacing.sm),
    padding: const EdgeInsets.all(BenaaSpacing.md),
    decoration: BoxDecoration(
      color: tokens.surfaceCard,
      border: Border.all(color: tokens.outline),
      borderRadius: const BorderRadius.all(Radius.circular(BenaaRadius.md)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: BenaaSpacing.xs,
                runSpacing: BenaaSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.ink,
                      fontWeight: BenaaFonts.bold,
                    ),
                  ),
                  ...chips,
                ],
              ),
              if (body != null && body.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: BenaaSpacing.xxs),
                  child: Text(
                    body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.ink,
                    ),
                  ),
                ),
              if (meta != null)
                Text(
                  meta,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}

Widget _toolbar(BuildContext context, String note, List<Widget> actions) {
  final tokens = BenaaTokens.of(context);
  return Padding(
    padding: const EdgeInsets.fromLTRB(
      BenaaSpacing.lg,
      0,
      BenaaSpacing.lg,
      BenaaSpacing.md,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            note,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tokens.inkMuted),
          ),
        ),
        ...actions,
      ],
    ),
  );
}

// --- Assessments --------------------------------------------------------------

class AssessmentsTab extends StatelessWidget {
  const AssessmentsTab({
    super.key,
    required this.childId,
    required this.readOnly,
  });

  final String childId;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    return _TabList<AssessmentRecord>(
      key: const Key('assessmentsTab'),
      load: () => backend.assessments(childId),
      header: (context, reload) => _toolbar(context, l.dashAssessmentsNote, [
        if (!readOnly)
          FilledButton.icon(
            key: const Key('addAssessment'),
            icon: const Icon(Icons.add),
            label: Text(l.dashAddAssessment),
            onPressed: () async {
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => _AssessmentDialog(childId: childId),
              );
              if (saved ?? false) reload();
            },
          ),
      ]),
      builder: (context, items, _) => items.isEmpty
          ? EmptyState(
              icon: Icons.assignment_outlined,
              message: l.dashAssessmentsEmpty,
            )
          : ListView(
              padding: _padding,
              children: [
                for (final a in items)
                  _row(
                    context,
                    key: Key('assessment_${a.id}'),
                    title: a.type,
                    body: a.summary,
                    chips: [StatusChip(formatDay(context, a.assessedOn))],
                    meta: l.dashEntryBy(
                      a.authorName,
                      formatDayTime(context, a.createdAt),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AssessmentDialog extends StatefulWidget {
  const _AssessmentDialog({required this.childId});

  final String childId;

  @override
  State<_AssessmentDialog> createState() => _AssessmentDialogState();
}

class _AssessmentDialogState extends State<_AssessmentDialog> {
  final _type = TextEditingController();
  final _summary = TextEditingController();
  late DateTime _date = nowOf(context);
  bool _busy = false;

  @override
  void dispose() {
    _type.dispose();
    _summary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    return AlertDialog(
      key: const Key('assessmentDialog'),
      title: Text(l.dashAddAssessment),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('assessmentDate'),
              icon: const Icon(Icons.event_outlined),
              label: Text('${l.dashDate}: ${formatDay(context, _date)}'),
              onPressed: () async {
                final now = nowOf(context);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: now.subtract(const Duration(days: 3650)),
                  lastDate: now,
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            TextField(
              key: const Key('assessmentType'),
              controller: _type,
              maxLength: 120,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.dashAssessmentType),
            ),
            TextField(
              key: const Key('assessmentSummary'),
              controller: _summary,
              maxLength: 4000,
              maxLines: 5,
              minLines: 2,
              decoration: InputDecoration(labelText: l.dashAssessmentSummary),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('assessmentSave'),
          onPressed: _busy || _type.text.trim().isEmpty
              ? null
              : () async {
                  setState(() => _busy = true);
                  final ok = await runAction(
                    context,
                    () => backend.addAssessment(
                      widget.childId,
                      assessedOn: _date,
                      type: _type.text.trim(),
                      summary: _summary.text.trim(),
                    ),
                    done: l.dashSaved,
                  );
                  if (!context.mounted) return;
                  setState(() => _busy = false);
                  if (ok) Navigator.pop(context, true);
                },
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}

// --- Observations -------------------------------------------------------------

class ObservationsTab extends StatelessWidget {
  const ObservationsTab({
    super.key,
    required this.childId,
    required this.readOnly,
  });

  final String childId;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    return _TabList<ClinicalObservation>(
      key: const Key('observationsTab'),
      load: () => backend.observations(childId),
      header: (context, reload) => _toolbar(context, l.dashObservationsNote, [
        if (!readOnly)
          FilledButton.icon(
            key: const Key('addObservation'),
            icon: const Icon(Icons.add),
            label: Text(l.dashAddObservation),
            onPressed: () async {
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => _ObservationDialog(childId: childId),
              );
              if (saved ?? false) reload();
            },
          ),
      ]),
      builder: (context, items, reload) => items.isEmpty
          ? EmptyState(
              icon: Icons.edit_note_outlined,
              message: l.dashObservationsEmpty,
            )
          : ListView(
              padding: _padding,
              children: [
                for (final o in items)
                  _row(
                    context,
                    key: Key('observation_${o.id}'),
                    title: formatDay(context, o.observedOn),
                    body: o.body,
                    chips: [
                      StatusChip(observationContextLabel(l, o.context)),
                      if (o.skillId != null) CodeChip(o.skillId!),
                      StatusChip(
                        o.visibility == ObservationVisibility.private
                            ? l.dashVisibilityPrivate
                            : l.dashVisibilityReleasable,
                        key: Key('visibility_${o.id}'),
                        tone: o.visibility == ObservationVisibility.private
                            ? ChipTone.neutral
                            : ChipTone.brand,
                        icon: o.visibility == ObservationVisibility.private
                            ? Icons.lock_outline
                            : Icons.lock_open_outlined,
                      ),
                      if (o.released)
                        StatusChip(
                          l.dashReleased,
                          key: Key('released_${o.id}'),
                          tone: ChipTone.positive,
                        ),
                    ],
                    meta: o.authorName,
                    actions: [
                      if (!readOnly)
                        PopupMenuButton<String>(
                          key: Key('observationMenu_${o.id}'),
                          tooltip: l.dashActions,
                          onSelected: (v) async {
                            final ok = v == 'release'
                                ? await showReleaseDialog(
                                    context,
                                    childId: childId,
                                    observation: o,
                                  )
                                : await runAction(
                                    context,
                                    () => backend.setObservationVisibility(
                                      childId,
                                      o.id,
                                      o.visibility ==
                                              ObservationVisibility.private
                                          ? ObservationVisibility.releasable
                                          : ObservationVisibility.private,
                                    ),
                                    done: l.dashSaved,
                                  );
                            if (ok) reload();
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              key: const Key('menuVisibility'),
                              value: 'visibility',
                              child: Text(
                                o.visibility == ObservationVisibility.private
                                    ? l.dashMakeReleasable
                                    : l.dashMakePrivate,
                              ),
                            ),
                            if (o.visibility ==
                                    ObservationVisibility.releasable &&
                                !o.released)
                              PopupMenuItem(
                                key: const Key('menuRelease'),
                                value: 'release',
                                child: Text(l.dashReleaseToParents),
                              ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _ObservationDialog extends StatefulWidget {
  const _ObservationDialog({required this.childId});

  final String childId;

  @override
  State<_ObservationDialog> createState() => _ObservationDialogState();
}

class _ObservationDialogState extends State<_ObservationDialog> {
  final _body = TextEditingController();
  late DateTime _date = nowOf(context);
  ObservationContext _context = ObservationContext.centerSession;
  ObservationVisibility _visibility = ObservationVisibility.private;
  String? _skill;
  bool _busy = false;
  late final Future<List<String>> _skills = DashboardScope.of(context).backend
      .goalSkillIds();

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    return AlertDialog(
      key: const Key('observationDialog'),
      title: Text(l.dashAddObservation),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                key: const Key('observationDate'),
                icon: const Icon(Icons.event_outlined),
                label: Text('${l.dashDate}: ${formatDay(context, _date)}'),
                onPressed: () async {
                  final now = nowOf(context);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: now.subtract(const Duration(days: 365)),
                    lastDate: now,
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              const SizedBox(height: BenaaSpacing.sm),
              SegmentedButton<ObservationContext>(
                key: const Key('observationContext'),
                segments: [
                  for (final c in ObservationContext.values)
                    ButtonSegment(
                      value: c,
                      label: Text(observationContextLabel(l, c)),
                    ),
                ],
                selected: {_context},
                onSelectionChanged: (s) => setState(() => _context = s.first),
              ),
              const SizedBox(height: BenaaSpacing.sm),
              FutureBuilder<List<String>>(
                future: _skills,
                builder: (context, snap) => DropdownButtonFormField<String?>(
                  key: const Key('observationSkill'),
                  isExpanded: true,
                  initialValue: _skill,
                  decoration: InputDecoration(labelText: l.dashSkillOptional),
                  items: [
                    DropdownMenuItem<String?>(child: Text(l.dashNotSet)),
                    for (final s in snap.data ?? const <String>[])
                      DropdownMenuItem(
                        value: s,
                        child: Text(s, textDirection: TextDirection.ltr),
                      ),
                  ],
                  onChanged: (v) => setState(() => _skill = v),
                ),
              ),
              TextField(
                key: const Key('observationBody'),
                controller: _body,
                maxLength: 4000,
                maxLines: 5,
                minLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.dashObservationBody),
              ),
              RadioGroup<ObservationVisibility>(
                groupValue: _visibility,
                onChanged: (v) =>
                    setState(() => _visibility = v ?? _visibility),
                child: Column(
                  children: [
                    RadioListTile<ObservationVisibility>(
                      key: const Key('visibilityPrivate'),
                      value: ObservationVisibility.private,
                      title: Text(l.dashVisibilityPrivate),
                      subtitle: Text(l.dashVisibilityPrivateHelp),
                    ),
                    RadioListTile<ObservationVisibility>(
                      key: const Key('visibilityReleasable'),
                      value: ObservationVisibility.releasable,
                      title: Text(l.dashVisibilityReleasable),
                      subtitle: Text(l.dashVisibilityReleasableHelp),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('observationSave'),
          onPressed: _busy || _body.text.trim().isEmpty
              ? null
              : () async {
                  setState(() => _busy = true);
                  final ok = await runAction(
                    context,
                    () => backend.addObservation(
                      widget.childId,
                      observedOn: _date,
                      context: _context,
                      visibility: _visibility,
                      body: _body.text.trim(),
                      skillId: _skill,
                    ),
                    done: l.dashSaved,
                  );
                  if (!context.mounted) return;
                  setState(() => _busy = false);
                  if (ok) Navigator.pop(context, true);
                },
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}

// --- Suggestions --------------------------------------------------------------

class SuggestionsTab extends StatelessWidget {
  const SuggestionsTab({
    super.key,
    required this.childId,
    required this.readOnly,
  });

  final String childId;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    return _TabList<StaffSuggestion>(
      key: const Key('suggestionsTab'),
      load: () => backend.suggestions(childId),
      header: (context, _) =>
          _toolbar(context, l.dashSuggestionsNote, const []),
      builder: (context, items, reload) => items.isEmpty
          ? EmptyState(
              icon: Icons.tips_and_updates_outlined,
              message: l.dashSuggestionsEmpty,
            )
          : ListView(
              padding: _padding,
              children: [
                for (final s in items)
                  _row(
                    context,
                    key: Key('suggestion_${s.id}'),
                    title: suggestionText(l, s),
                    chips: [
                      StatusChip(
                        l.dashStaffOnly,
                        tone: ChipTone.attention,
                        icon: Icons.lock_outline,
                      ),
                    ],
                    meta: formatDayTime(context, s.computedAt),
                    actions: [
                      if (!readOnly)
                        TextButton(
                          key: Key('dismiss_${s.id}'),
                          onPressed: () async {
                            final ok = await runAction(
                              context,
                              () => backend.dismissSuggestion(childId, s.id),
                              done: l.dashSaved,
                            );
                            if (ok) reload();
                          },
                          child: Text(l.dashDismiss),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

// --- Releases (BK-074) ----------------------------------------------------------

class ReleasesTab extends StatelessWidget {
  const ReleasesTab({super.key, required this.childId, required this.readOnly});

  final String childId;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final lang = uiLanguage(context);
    return _TabList<ReleaseInfo>(
      key: const Key('releasesTab'),
      load: () => backend.releases(childId),
      header: (context, reload) => _toolbar(context, l.dashReleasesNote, [
        if (!readOnly)
          FilledButton.icon(
            key: const Key('newRelease'),
            icon: const Icon(Icons.send_outlined),
            label: Text(l.dashReleaseToParents),
            onPressed: () async {
              if (await showReleaseDialog(context, childId: childId)) reload();
            },
          ),
      ]),
      builder: (context, items, reload) => items.isEmpty
          ? EmptyState(
              icon: Icons.mark_email_read_outlined,
              message: l.dashReleasesEmpty,
            )
          : ListView(
              padding: _padding,
              children: [
                for (final r in items)
                  _row(
                    context,
                    key: Key('release_${r.id}'),
                    title: releaseKindLabel(l, r.kind),
                    body: r.text.of(lang),
                    chips: [
                      if (r.skillId != null) CodeChip(r.skillId!),
                      StatusChip(
                        r.active ? l.dashReleaseActive : l.dashReleaseRevoked,
                        key: Key('releaseState_${r.id}'),
                        tone: r.active ? ChipTone.positive : ChipTone.neutral,
                      ),
                    ],
                    meta: l.dashEntryBy(
                      r.releasedByName,
                      formatDayTime(context, r.releasedAt),
                    ),
                    actions: [
                      if (!readOnly && r.active)
                        TextButton(
                          key: Key('revoke_${r.id}'),
                          onPressed: () async {
                            final yes = await confirm(
                              context,
                              title: l.dashRevoke,
                              body: l.dashRevokeBody,
                              action: l.dashRevoke,
                              destructive: true,
                            );
                            if (!yes || !context.mounted) return;
                            final ok = await runAction(
                              context,
                              () => backend.revokeRelease(childId, r.id),
                              done: l.dashSaved,
                            );
                            if (ok) reload();
                          },
                          child: Text(l.dashRevoke),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

/// Release one item to the child's guardians (FR-PA-05): the specialist
/// writes the parent-facing text in Arabic and English and confirms.
Future<bool> showReleaseDialog(
  BuildContext context, {
  required String childId,
  ClinicalObservation? observation,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _ReleaseDialog(childId: childId, observation: observation),
  );
  return saved ?? false;
}

class _ReleaseDialog extends StatefulWidget {
  const _ReleaseDialog({required this.childId, this.observation});

  final String childId;
  final ClinicalObservation? observation;

  @override
  State<_ReleaseDialog> createState() => _ReleaseDialogState();
}

class _ReleaseDialogState extends State<_ReleaseDialog> {
  late ReleaseKind _kind = widget.observation == null
      ? ReleaseKind.skillSummary
      : ReleaseKind.observation;
  late String? _skill = widget.observation?.skillId;
  final _ar = TextEditingController();
  final _en = TextEditingController();
  bool _busy = false;
  late final Future<List<String>> _skills = DashboardScope.of(context).backend
      .goalSkillIds();

  @override
  void dispose() {
    _ar.dispose();
    _en.dispose();
    super.dispose();
  }

  bool get _valid =>
      (_ar.text.trim().isNotEmpty || _en.text.trim().isNotEmpty) &&
      (_kind != ReleaseKind.skillSummary || _skill != null);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final fromObservation = widget.observation != null;
    return AlertDialog(
      key: const Key('releaseDialog'),
      title: Text(l.dashReleaseToParents),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.dashReleaseHelp),
              const SizedBox(height: BenaaSpacing.sm),
              if (!fromObservation)
                DropdownButtonFormField<ReleaseKind>(
                  key: const Key('releaseKind'),
                  isExpanded: true,
                  initialValue: _kind,
                  decoration: InputDecoration(labelText: l.dashReleaseKind),
                  items: [
                    for (final k in ReleaseKind.values)
                      if (k != ReleaseKind.observation)
                        DropdownMenuItem(
                          value: k,
                          child: Text(releaseKindLabel(l, k)),
                        ),
                  ],
                  onChanged: (v) => setState(() => _kind = v ?? _kind),
                ),
              if (!fromObservation)
                FutureBuilder<List<String>>(
                  future: _skills,
                  builder: (context, snap) => DropdownButtonFormField<String?>(
                    key: const Key('releaseSkill'),
                    isExpanded: true,
                    initialValue: _skill,
                    decoration: InputDecoration(labelText: l.dashEntrySkill),
                    items: [
                      DropdownMenuItem<String?>(child: Text(l.dashNotSet)),
                      for (final s in snap.data ?? const <String>[])
                        DropdownMenuItem(
                          value: s,
                          child: Text(s, textDirection: TextDirection.ltr),
                        ),
                    ],
                    onChanged: (v) => setState(() => _skill = v),
                  ),
                ),
              TextField(
                key: const Key('releaseAr'),
                controller: _ar,
                maxLength: 1000,
                maxLines: 3,
                minLines: 1,
                textDirection: TextDirection.rtl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.dashParentTextAr),
              ),
              TextField(
                key: const Key('releaseEn'),
                controller: _en,
                maxLength: 1000,
                maxLines: 3,
                minLines: 1,
                textDirection: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.dashParentTextEn),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('releaseConfirm'),
          onPressed: _busy || !_valid
              ? null
              : () async {
                  setState(() => _busy = true);
                  final ok = await runAction(
                    context,
                    () => backend.release(
                      widget.childId,
                      ReleaseDraft(
                        kind: _kind,
                        text: BiText(ar: _ar.text, en: _en.text).trimmed(),
                        skillId: _skill,
                        observationId: widget.observation?.id,
                      ),
                    ),
                    done: l.dashReleasedDone,
                  );
                  if (!context.mounted) return;
                  setState(() => _busy = false);
                  if (ok) Navigator.pop(context, true);
                },
          child: Text(l.dashReleaseConfirm),
        ),
      ],
    );
  }
}
