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
import '../widgets/clinical_tabs.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// W03 – child profile, overview tab (BK-048; FR-CP-04, FR-CP-06,
/// FR-CP-09, FR-CP-10): at a glance (plan status, last activity, last
/// sync, home / center mix), developmental profile, comfort settings and
/// accommodations.
///
/// An assigned specialist edits; opening is logged (`profile.opened`).
/// An admin first names a purpose from the list (D32, D41) and reads only;
/// the read is audit-logged with the purpose. A child with an empty
/// profile and no assessment opens normally (D19).
class ChildProfileScreen extends StatefulWidget {
  const ChildProfileScreen({super.key, required this.childId});

  final String childId;

  @override
  State<ChildProfileScreen> createState() => _ChildProfileScreenState();
}

class _ChildProfileScreenState extends State<ChildProfileScreen> {
  Future<ChildProfile>? _profile;
  ChildProfile? _current;
  bool _askPurpose = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile == null && !_askPurpose) {
      final user = DashboardScope.of(context).session.user;
      if (user != null && !user.isSpecialist && user.isAdmin) {
        _askPurpose = true;
      } else {
        _profile = _open();
      }
    }
  }

  Future<ChildProfile> _open([AccessPurpose? purpose]) async {
    try {
      final profile = await DashboardScope.of(context).backend
          .openChildProfile(widget.childId, purpose: purpose);
      _current = profile;
      return profile;
    } on BackendException catch (e) {
      if (e.kind == BackendErrorKind.purposeRequired && mounted) {
        setState(() {
          _askPurpose = true;
          _profile = null;
        });
      }
      rethrow;
    }
  }

  void _openWith(AccessPurpose purpose) => setState(() {
    _askPurpose = false;
    _profile = _open(purpose);
  });

  void _back() {
    final user = DashboardScope.of(context).session.user;
    final adminView = _current?.readOnly ?? !(user?.isSpecialist ?? false);
    context.go(
      adminView && (user?.isAdmin ?? false)
          ? DashRoutes.childAdmin(widget.childId)
          : DashRoutes.children,
    );
  }

  void _replace(ChildProfile profile) => setState(() {
    _current = profile;
    _profile = Future.value(profile);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final back = IconButton(
      key: const Key('profileBack'),
      tooltip: l.dashBackToList,
      icon: const BackButtonIcon(),
      onPressed: _back,
    );
    if (_askPurpose) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l.dashPurposeTitle, leading: back),
          Expanded(child: PurposeForm(onOpen: _openWith)),
        ],
      );
    }
    return Loader<ChildProfile>(
      future: _profile,
      onRetry: () => setState(() {
        _profile = _open();
      }),
      builder: (context, profile) =>
          _ProfileView(profile: profile, back: back, onChanged: _replace),
    );
  }
}

/// Asks an admin why a clinical record is read (D32, D41); also used by the
/// conversations and form answers of W12.
class PurposeForm extends StatefulWidget {
  const PurposeForm({super.key, required this.onOpen});

  final ValueChanged<AccessPurpose> onOpen;

  @override
  State<PurposeForm> createState() => _PurposeFormState();
}

class _PurposeFormState extends State<PurposeForm> {
  ClinicalReadPurpose? _purpose;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  static String label(AppLocalizations l, ClinicalReadPurpose p) => switch (p) {
    ClinicalReadPurpose.caseReview => l.dashPurposeCaseReview,
    ClinicalReadPurpose.specialistAbsence => l.dashPurposeSpecialistAbsence,
    ClinicalReadPurpose.guardianRequest => l.dashPurposeGuardianRequest,
    ClinicalReadPurpose.qualityReview => l.dashPurposeQualityReview,
    ClinicalReadPurpose.safeguarding => l.dashPurposeSafeguarding,
    ClinicalReadPurpose.dataRightsRequest => l.dashPurposeDataRights,
    ClinicalReadPurpose.other => l.dashPurposeOther,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = _purpose;
    final canOpen =
        p != null && (!p.requiresNote || _note.text.trim().isNotEmpty);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        BinaaSpacing.lg,
        0,
        BinaaSpacing.lg,
        BinaaSpacing.lg,
      ),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SectionCard(
            key: const Key('purposeForm'),
            title: l.dashPurposeBody,
            icon: Icons.policy_outlined,
            child: RadioGroup<ClinicalReadPurpose>(
              groupValue: _purpose,
              onChanged: (v) => setState(() => _purpose = v),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final purpose in ClinicalReadPurpose.values)
                    RadioListTile<ClinicalReadPurpose>(
                      key: Key('purpose_${purpose.code}'),
                      value: purpose,
                      title: Text(label(l, purpose)),
                    ),
                  if (p?.requiresNote ?? false)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BinaaSpacing.md,
                      ),
                      child: TextField(
                        key: const Key('purposeNote'),
                        controller: _note,
                        maxLength: 500,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: l.dashPurposeNote,
                        ),
                      ),
                    ),
                  const SizedBox(height: BinaaSpacing.md),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton(
                      key: const Key('purposeOpen'),
                      onPressed: canOpen
                          ? () => widget.onOpen(
                              AccessPurpose(
                                p,
                                note: p.requiresNote ? _note.text.trim() : null,
                              ),
                            )
                          : null,
                      child: Text(l.dashOpen),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tabs of W03 (BK-048 overview; BK-049 assessments, observations,
/// suggestions; BK-074 releases).
enum ProfileTab { overview, assessments, observations, suggestions, releases }

class _ProfileView extends StatefulWidget {
  const _ProfileView({
    required this.profile,
    required this.back,
    required this.onChanged,
  });

  final ChildProfile profile;
  final Widget back;
  final ValueChanged<ChildProfile> onChanged;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  ProfileTab _tab = ProfileTab.overview;

  static String _label(AppLocalizations l, ProfileTab t) => switch (t) {
    ProfileTab.overview => l.dashProfileOverviewTab,
    ProfileTab.assessments => l.dashTabAssessments,
    ProfileTab.observations => l.dashTabObservations,
    ProfileTab.suggestions => l.dashTabSuggestions,
    ProfileTab.releases => l.dashTabReleases,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = widget.profile;
    final back = widget.back;
    final onChanged = widget.onChanged;
    final c = profile.child;
    // An admin reads every tab only after a purpose-logged open (D32),
    // and changes nothing.
    const tabs = ProfileTab.values;
    final born = c.birthYear == null
        ? l.dashNotSet
        : c.birthMonth == null
        ? '${c.birthYear}'
        : '${c.birthMonth}/${c.birthYear}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: c.displayName,
          subtitle:
              '${l.dashBirthLabel}: $born · ${localeLabel(l, c.contentLocale)}',
          leading: back,
          actions: [
            if (profile.readOnly)
              StatusChip(
                l.dashReadOnlyBadge,
                key: const Key('readOnlyBadge'),
                tone: ChipTone.attention,
                icon: Icons.visibility_outlined,
              ),
            if (!profile.readOnly)
              OutlinedButton.icon(
                key: const Key('openResults'),
                icon: const Icon(Icons.insights_outlined),
                label: Text(l.dashOpenResults),
                onPressed: () => context.go(DashRoutes.results(c.id)),
              ),
            if (!profile.readOnly)
              FilledButton.tonalIcon(
                key: const Key('openPlan'),
                icon: const Icon(Icons.flag_outlined),
                label: Text(l.dashOpenPlan),
                onPressed: () => context.go(DashRoutes.plan(c.id)),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            BinaaSpacing.lg,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.md,
          ),
          child: Wrap(
            spacing: BinaaSpacing.xs,
            runSpacing: BinaaSpacing.xs,
            children: [
              for (final t in tabs)
                ChoiceChip(
                  key: Key('tab_${t.name}'),
                  label: Text(_label(l, t)),
                  selected: _tab == t,
                  onSelected: (_) => setState(() => _tab = t),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (_tab) {
            ProfileTab.assessments => AssessmentsTab(
              childId: c.id,
              readOnly: profile.readOnly,
            ),
            ProfileTab.observations => ObservationsTab(
              childId: c.id,
              readOnly: profile.readOnly,
            ),
            ProfileTab.suggestions => SuggestionsTab(
              childId: c.id,
              readOnly: profile.readOnly,
            ),
            ProfileTab.releases => ReleasesTab(
              childId: c.id,
              readOnly: profile.readOnly,
            ),
            ProfileTab.overview => _overview(l, profile, onChanged),
          },
        ),
      ],
    );
  }

  Widget _overview(
    AppLocalizations l,
    ChildProfile profile,
    ValueChanged<ChildProfile> onChanged,
  ) {
    final glance = _AtAGlance(profile: profile);
    final dev = _DevelopmentalProfile(profile: profile, onChanged: onChanged);
    final comfort = _ComfortCard(profile: profile, onChanged: onChanged);
    final acc = _AccommodationsCard(profile: profile, onChanged: onChanged);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = SizedBox(height: BinaaSpacing.md);
        final padding = const EdgeInsets.fromLTRB(
          BinaaSpacing.lg,
          0,
          BinaaSpacing.lg,
          BinaaSpacing.lg,
        );
        final notice = profile.readOnly
            ? Padding(
                padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
                child: Text(
                  l.dashReadOnlyAdmin,
                  key: const Key('readOnlyNotice'),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: BinaaTokens.of(context).inkMuted),
                ),
              )
            : const SizedBox.shrink();
        if (constraints.maxWidth < 900) {
          return ListView(
            key: const Key('profileView'),
            padding: padding,
            children: [notice, glance, gap, dev, gap, comfort, gap, acc],
          );
        }
        return SingleChildScrollView(
          key: const Key('profileView'),
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              notice,
              glance,
              gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: dev),
                  const SizedBox(width: BinaaSpacing.md),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [comfort, gap, acc],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AtAGlance extends StatelessWidget {
  const _AtAGlance({required this.profile});

  final ChildProfile profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plan = switch (profile.planStatus) {
      null => l.dashPlanNone,
      PlanStatus.draft => l.dashPlanDraft,
      PlanStatus.active => l.dashPlanActive,
      PlanStatus.closed => l.dashPlanClosed,
    };
    final mix = profile.contextMix;
    final tiles = [
      (Icons.flag_outlined, l.dashPlanStatus, plan, 'glancePlan'),
      (
        Icons.sports_esports_outlined,
        l.dashLastActivityLabel,
        profile.lastActivityAt == null
            ? l.dashNever
            : formatDayTime(context, profile.lastActivityAt!),
        'glanceActivity',
      ),
      (
        Icons.sync,
        l.dashLastSyncLabel,
        profile.lastSyncAt == null
            ? l.dashNever
            : formatDayTime(context, profile.lastSyncAt!),
        'glanceSync',
      ),
      (
        Icons.home_work_outlined,
        l.dashContextMix,
        mix.total == 0
            ? l.dashNever
            : l.dashContextMixValue('${mix.home}', '${mix.center}'),
        'glanceMix',
      ),
    ];
    return SectionCard(
      title: l.dashAtAGlance,
      icon: Icons.dashboard_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final perRow = constraints.maxWidth >= 700 ? 4 : 2;
          final width =
              (constraints.maxWidth - BinaaSpacing.md * (perRow - 1)) / perRow;
          return Wrap(
            spacing: BinaaSpacing.md,
            runSpacing: BinaaSpacing.md,
            children: [
              for (final (icon, label, value, key) in tiles)
                SizedBox(
                  width: width,
                  child: _GlanceTile(
                    key: Key(key),
                    icon: icon,
                    label: label,
                    value: value,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GlanceTile extends StatelessWidget {
  const _GlanceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(BinaaSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.primary),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: BinaaFonts.semiBold,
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

class _DevelopmentalProfile extends StatelessWidget {
  const _DevelopmentalProfile({required this.profile, required this.onChanged});

  final ChildProfile profile;
  final ValueChanged<ChildProfile> onChanged;

  Future<void> _add(BuildContext context) async {
    final entry = await showDialog<ProfileEntry>(
      context: context,
      builder: (_) => _AddEntryDialog(childId: profile.child.id),
    );
    if (entry != null) {
      onChanged(profile.copyWith(entries: [...profile.entries, entry]));
    }
  }

  Future<void> _remove(BuildContext context, ProfileEntry entry) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final yes = await confirm(
      context,
      title: l.dashRemove,
      body: l.dashRemoveEntryBody(skillName(l, entry.skillId)),
      action: l.dashRemove,
      destructive: true,
    );
    if (!yes || !context.mounted) return;
    final ok = await runAction(
      context,
      () => backend.removeProfileEntry(profile.child.id, entry.id),
      done: l.dashSaved,
    );
    if (ok) {
      onChanged(
        profile.copyWith(
          entries: [
            for (final e in profile.entries)
              if (e.id != entry.id) e,
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    Widget group(
      String title,
      ProfileEntryKind kind,
      IconData icon,
      Color color,
    ) {
      final entries = [
        for (final e in profile.entries)
          if (e.kind == kind) e,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: BinaaSpacing.xs),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: tokens.ink),
              ),
            ],
          ),
          const SizedBox(height: BinaaSpacing.xs),
          for (final e in entries)
            _EntryRow(
              entry: e,
              onRemove: profile.readOnly ? null : () => _remove(context, e),
            ),
        ],
      );
    }

    return SectionCard(
      key: const Key('devProfile'),
      title: l.dashDevProfile,
      icon: Icons.psychology_alt_outlined,
      trailing: profile.readOnly
          ? null
          : TextButton.icon(
              key: const Key('addEntry'),
              icon: const Icon(Icons.add),
              label: Text(l.dashAddEntry),
              onPressed: () => _add(context),
            ),
      child: profile.entries.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.spa_outlined, color: tokens.outlineStrong),
                  const SizedBox(width: BinaaSpacing.sm),
                  Expanded(
                    child: Text(
                      l.dashProfileEmpty,
                      key: const Key('profileEmpty'),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: tokens.inkMuted),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                group(
                  l.dashStrengths,
                  ProfileEntryKind.strength,
                  Icons.star_outline,
                  tokens.success,
                ),
                const SizedBox(height: BinaaSpacing.md),
                group(
                  l.dashDifficulties,
                  ProfileEntryKind.difficulty,
                  Icons.support_outlined,
                  tokens.tertiary,
                ),
              ],
            ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, this.onRemove});

  final ProfileEntry entry;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: Key('entry_${entry.id}'),
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkillChip(entry.skillId),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.note != null)
                  Text(
                    entry.note!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.ink,
                    ),
                  ),
                Text(
                  l.dashEntryBy(
                    entry.authorName,
                    formatDay(context, entry.createdAt),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              key: Key('removeEntry_${entry.id}'),
              tooltip: l.dashRemove,
              icon: const Icon(Icons.delete_outline),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

class _AddEntryDialog extends StatefulWidget {
  const _AddEntryDialog({required this.childId});

  final String childId;

  @override
  State<_AddEntryDialog> createState() => _AddEntryDialogState();
}

class _AddEntryDialogState extends State<_AddEntryDialog> {
  Future<List<String>>? _skills;
  ProfileEntryKind _kind = ProfileEntryKind.strength;
  String? _skill;
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _skills ??= DashboardScope.of(context).backend.skillIds();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final skill = _skill;
    if (skill == null) {
      setState(() => _error = l.dashFieldRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final entry = await DashboardScope.of(context).backend.addProfileEntry(
        widget.childId,
        skillId: skill,
        kind: _kind,
        note: _note.text,
      );
      if (mounted) Navigator.pop(context, entry);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return AlertDialog(
      key: const Key('addEntryDialog'),
      title: Text(l.dashAddEntry),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 400, maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.dashEntryKind,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: BinaaSpacing.xs),
            SegmentedButton<ProfileEntryKind>(
              segments: [
                ButtonSegment(
                  value: ProfileEntryKind.strength,
                  label: Text(l.dashStrengths),
                ),
                ButtonSegment(
                  value: ProfileEntryKind.difficulty,
                  label: Text(l.dashDifficulties),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: BinaaSpacing.md),
            Loader<List<String>>(
              future: _skills,
              onRetry: () => setState(() {
                _skills = DashboardScope.of(context).backend.skillIds();
              }),
              builder: (context, skills) => DropdownButtonFormField<String>(
                isExpanded: true,
                key: const Key('entrySkill'),
                initialValue: _skill,
                decoration: InputDecoration(labelText: l.dashEntrySkill),
                items: [
                  for (final s in skillsByName(l, skills))
                    DropdownMenuItem(value: s, child: Text(skillName(l, s))),
                ],
                onChanged: (v) => setState(() => _skill = v),
              ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            TextField(
              key: const Key('entryNote'),
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(labelText: l.dashEntryNote),
            ),
            if (_error != null)
              Text(_error!, style: TextStyle(color: tokens.error)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('entrySave'),
          onPressed: _busy ? null : _save,
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}

class _ComfortCard extends StatelessWidget {
  const _ComfortCard({required this.profile, required this.onChanged});

  final ChildProfile profile;
  final ValueChanged<ChildProfile> onChanged;

  Future<void> _set(BuildContext context, ComfortSettings value) async {
    final backend = DashboardScope.of(context).backend;
    final l = AppLocalizations.of(context);
    final before = profile;
    onChanged(profile.copyWith(comfort: value));
    final ok = await runAction(
      context,
      () => backend.updateComfort(profile.child.id, value),
      done: l.dashSaved,
    );
    if (!ok) onChanged(before);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = profile.comfort;
    final edit = !profile.readOnly;
    Widget toggle(
      String key,
      String label,
      bool value,
      ComfortSettings Function(bool) next,
    ) => SwitchListTile(
      key: Key(key),
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: edit ? (v) => _set(context, next(v)) : null,
    );
    return SectionCard(
      key: const Key('comfortCard'),
      title: l.dashComfortSection,
      icon: Icons.tune,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toggle(
            'comfortSound',
            l.dashSound,
            c.soundOn,
            (v) => c.copyWith(soundOn: v),
          ),
          Row(
            children: [
              Text(l.dashVolume),
              Expanded(
                child: Slider(
                  key: const Key('comfortVolume'),
                  value: c.soundVolume.toDouble(),
                  max: 100,
                  divisions: 10,
                  label: '${c.soundVolume}',
                  onChanged: edit && c.soundOn
                      ? (v) => onChanged(
                          profile.copyWith(
                            comfort: c.copyWith(soundVolume: v.round()),
                          ),
                        )
                      : null,
                  onChangeEnd: edit && c.soundOn
                      ? (v) => _set(context, c.copyWith(soundVolume: v.round()))
                      : null,
                ),
              ),
            ],
          ),
          toggle(
            'comfortAnimation',
            l.dashAnimation,
            c.animationOn,
            (v) => c.copyWith(animationOn: v),
          ),
          toggle(
            'comfortLowStim',
            l.dashLowStimulation,
            c.lowStimulation,
            (v) => c.copyWith(lowStimulation: v),
          ),
          toggle(
            'comfortContrast',
            l.dashHighContrast,
            c.highContrast,
            (v) => c.copyWith(highContrast: v),
          ),
          _SyncNote(text: l.dashSettingsSyncNote),
        ],
      ),
    );
  }
}

class _AccommodationsCard extends StatelessWidget {
  const _AccommodationsCard({required this.profile, required this.onChanged});

  final ChildProfile profile;
  final ValueChanged<ChildProfile> onChanged;

  Future<void> _set(BuildContext context, Accommodations value) async {
    final backend = DashboardScope.of(context).backend;
    final l = AppLocalizations.of(context);
    final before = profile;
    onChanged(profile.copyWith(accommodations: value));
    final ok = await runAction(
      context,
      () => backend.updateAccommodations(profile.child.id, value),
      done: l.dashSaved,
    );
    if (!ok) onChanged(before);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = profile.accommodations;
    final edit = !profile.readOnly;
    return SectionCard(
      key: const Key('accommodationsCard'),
      title: l.dashAccommodationsSection,
      icon: Icons.accessibility_new,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('accTapToPlace'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.dashTapToPlace),
            value: a.tapToPlace,
            onChanged: edit
                ? (v) => _set(context, a.copyWith(tapToPlace: v))
                : null,
          ),
          DropdownButtonFormField<NumeralStyle>(
            isExpanded: true,
            key: const Key('accNumerals'),
            initialValue: a.numeralStyle,
            decoration: InputDecoration(labelText: l.dashNumeralStyleLabel),
            items: [
              for (final n in NumeralStyle.values)
                DropdownMenuItem(value: n, child: Text(numeralLabel(l, n))),
            ],
            onChanged: edit
                ? (v) {
                    if (v != null) _set(context, a.copyWith(numeralStyle: v));
                  }
                : null,
          ),
          const SizedBox(height: BinaaSpacing.sm),
          Text(
            '${l.dashReinforcement}: ${a.reinforcementDensity ?? l.dashPendingClinicalOwner}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: BinaaTokens.of(context).inkMuted),
          ),
          _SyncNote(text: l.dashSettingsSyncNote),
        ],
      ),
    );
  }
}

class _SyncNote extends StatelessWidget {
  const _SyncNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: BinaaSpacing.sm),
      child: Row(
        children: [
          Icon(Icons.sync, size: 16, color: tokens.inkMuted),
          const SizedBox(width: BinaaSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: tokens.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}
