import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/models.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';

/// W09 – children and guardians (BK-047, FR-AD-02, FR-AD-03, FR-CP-01 –
/// FR-CP-03, FR-CP-11): create child records with the minimal fields, link
/// several guardians (siblings share guardians), assign specialists, see
/// consent per guardian, deactivate, request deletion
/// **[Assumption – pending D7]**.
class ChildrenAdminScreen extends StatefulWidget {
  const ChildrenAdminScreen({super.key, this.selectedChildId});

  final String? selectedChildId;

  @override
  State<ChildrenAdminScreen> createState() => _ChildrenAdminScreenState();
}

class _ListData {
  const _ListData(this.children, this.noConsent);

  final List<ChildSummary> children;
  final Set<String> noConsent;
}

class _ChildrenAdminScreenState extends State<ChildrenAdminScreen> {
  Future<_ListData>? _list;
  final _search = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_ListData> _load() async {
    final backend = DashboardScope.of(context).backend;
    final children = await backend.listCenterChildren();
    final noConsent = await backend.childrenWithoutConsent();
    return _ListData(children, noConsent);
  }

  void _reload() => setState(() {
    _list = _load();
  });

  Future<void> _addChild() async {
    final created = await showDialog<ChildSummary>(
      context: context,
      builder: (_) => const _AddChildDialog(),
    );
    if (created == null || !mounted) return;
    _reload();
    context.go(DashRoutes.childAdmin(created.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoPanes = constraints.maxWidth >= 840;
        final selected = widget.selectedChildId;
        final list = Loader<_ListData>(
          future: _list,
          onRetry: _reload,
          builder: (context, data) => _ChildList(
            data: data,
            search: _search,
            selectedId: selected,
            onChanged: () => setState(() {}),
          ),
        );
        if (!twoPanes && selected != null) {
          return _ChildDetail(
            key: ValueKey(selected),
            childId: selected,
            onChanged: _reload,
            showBack: true,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: l.dashChildrenAdminTitle,
              subtitle: l.dashMinimalFieldsNote,
              actions: [
                FilledButton.icon(
                  key: const Key('addChildButton'),
                  icon: const Icon(Icons.add),
                  label: Text(l.dashAddChild),
                  onPressed: _addChild,
                ),
              ],
            ),
            Expanded(
              child: twoPanes
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 340, child: list),
                        Expanded(
                          child: selected == null
                              ? EmptyState(
                                  icon: Icons.touch_app_outlined,
                                  message: l.dashSelectChild,
                                )
                              : _ChildDetail(
                                  key: ValueKey(selected),
                                  childId: selected,
                                  onChanged: _reload,
                                ),
                        ),
                      ],
                    )
                  : list,
            ),
          ],
        );
      },
    );
  }
}

class _ChildList extends StatelessWidget {
  const _ChildList({
    required this.data,
    required this.search,
    required this.selectedId,
    required this.onChanged,
  });

  final _ListData data;
  final TextEditingController search;
  final String? selectedId;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final query = search.text.trim();
    final children = [
      for (final c in data.children)
        if (query.isEmpty || c.displayName.contains(query)) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            BinaaSpacing.lg,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.sm,
          ),
          child: TextField(
            key: const Key('childrenAdminSearch'),
            controller: search,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              hintText: l.dashSearchHint,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: data.children.isEmpty
              ? EmptyState(
                  icon: Icons.child_care_outlined,
                  message: l.dashChildrenEmptyAdmin,
                )
              : children.isEmpty
              ? EmptyState(icon: Icons.search_off, message: l.dashNoMatch)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    BinaaSpacing.lg,
                    0,
                    BinaaSpacing.lg,
                    BinaaSpacing.lg,
                  ),
                  children: [
                    for (final c in children)
                      Padding(
                        padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
                        child: Material(
                          color: c.id == selectedId
                              ? tokens.surfaceTint
                              : tokens.surfaceCard,
                          shape: RoundedRectangleBorder(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(BinaaRadius.md),
                            ),
                            side: BorderSide(
                              color: c.id == selectedId
                                  ? tokens.primary
                                  : tokens.outline,
                            ),
                          ),
                          child: ListTile(
                            key: Key('adminChild_${c.id}'),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(BinaaRadius.md),
                              ),
                            ),
                            leading: InitialsAvatar(c.displayName),
                            title: Text(c.displayName),
                            subtitle: Wrap(
                              spacing: BinaaSpacing.xs,
                              runSpacing: BinaaSpacing.xs,
                              children: [
                                _ChildStatusChip(c.status),
                                if (data.noConsent.contains(c.id))
                                  StatusChip(
                                    l.dashConsentMissingFlag,
                                    key: Key('noConsent_${c.id}'),
                                    tone: ChipTone.attention,
                                    icon: Icons.warning_amber_rounded,
                                  ),
                              ],
                            ),
                            onTap: () =>
                                context.go(DashRoutes.childAdmin(c.id)),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ChildStatusChip extends StatelessWidget {
  const _ChildStatusChip(this.status);

  final ChildStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return switch (status) {
      ChildStatus.active => StatusChip(
        l.dashChildStatusActive,
        tone: ChipTone.positive,
      ),
      ChildStatus.deactivated => StatusChip(l.dashChildStatusDeactivated),
      ChildStatus.deletionPending => StatusChip(
        l.dashChildStatusDeletionPending,
        tone: ChipTone.negative,
      ),
      ChildStatus.anonymised => StatusChip(l.dashChildStatusDeletionPending),
    };
  }
}

class _ChildDetail extends StatefulWidget {
  const _ChildDetail({
    super.key,
    required this.childId,
    required this.onChanged,
    this.showBack = false,
  });

  final String childId;
  final VoidCallback onChanged;
  final bool showBack;

  @override
  State<_ChildDetail> createState() => _ChildDetailState();
}

class _ChildDetailState extends State<_ChildDetail> {
  Future<ChildAdminDetail>? _detail;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _detail ??= _load();
  }

  Future<ChildAdminDetail> _load() =>
      DashboardScope.of(context).backend.childAdminDetail(widget.childId);

  void _reload({bool list = false}) {
    setState(() {
      _detail = _load();
    });
    if (list) widget.onChanged();
  }

  Future<void> _pick({
    required bool guardian,
    required ChildAdminDetail detail,
  }) async {
    final backend = DashboardScope.of(context).backend;
    final linked = {
      for (final p in guardian ? detail.guardians : detail.specialists)
        p.userId,
    };
    final role = guardian ? AppRole.guardian : AppRole.specialist;
    final chosen = await showDialog<AccountSummary>(
      context: context,
      builder: (_) => _PickPersonDialog(role: role, exclude: linked),
    );
    if (chosen == null || !mounted) return;
    final ok = await runAction(
      context,
      () => guardian
          ? backend.linkGuardian(widget.childId, chosen.userId)
          : backend.assignSpecialist(widget.childId, chosen.userId),
      done: AppLocalizations.of(context).dashSaved,
    );
    if (ok && mounted) _reload(list: guardian);
  }

  Future<void> _remove({
    required bool guardian,
    required LinkedPerson person,
  }) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final yes = await confirm(
      context,
      title: guardian ? l.dashUnlink : l.dashEndAssignment,
      body: guardian
          ? l.dashUnlinkBody(person.displayName)
          : l.dashEndAssignmentBody(person.displayName),
      action: guardian ? l.dashUnlink : l.dashEndAssignment,
    );
    if (!yes || !mounted) return;
    final ok = await runAction(
      context,
      () => guardian
          ? backend.unlinkGuardian(widget.childId, person.userId)
          : backend.endAssignment(widget.childId, person.userId),
      done: l.dashSaved,
    );
    if (ok && mounted) _reload(list: guardian);
  }

  Future<void> _setActive(bool active) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    if (!active) {
      final yes = await confirm(
        context,
        title: l.dashDeactivateChild,
        body: l.dashDeactivateChildBody,
        action: l.dashDeactivateChild,
        destructive: true,
      );
      if (!yes || !mounted) return;
    }
    final ok = await runAction(
      context,
      () => backend.setChildActive(widget.childId, active: active),
      done: l.dashSaved,
    );
    if (ok && mounted) _reload(list: true);
  }

  Future<void> _requestDeletion() async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final yes = await confirm(
      context,
      title: l.dashRequestDeletion,
      body: l.dashRequestDeletionBody,
      action: l.dashRequestDeletion,
      destructive: true,
    );
    if (!yes || !mounted) return;
    final ok = await runAction(
      context,
      () => backend.requestChildDeletion(widget.childId),
      done: l.dashSaved,
    );
    if (ok && mounted) _reload(list: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Loader<ChildAdminDetail>(
      future: _detail,
      onRetry: _reload,
      builder: (context, d) {
        final c = d.child;
        final born = c.birthYear == null
            ? null
            : c.birthMonth == null
            ? '${c.birthYear}'
            : '${c.birthMonth}/${c.birthYear}';
        return ListView(
          key: const Key('childAdminDetail'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            BinaaSpacing.md,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.lg,
          ),
          children: [
            SectionCard(
              title: c.displayName,
              icon: Icons.child_care_outlined,
              trailing: widget.showBack
                  ? IconButton(
                      tooltip: l.dashBackToList,
                      icon: const BackButtonIcon(),
                      onPressed: () => context.go(DashRoutes.childrenAdmin),
                    )
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: BinaaSpacing.sm,
                    runSpacing: BinaaSpacing.xs,
                    children: [
                      _ChildStatusChip(c.status),
                      if (d.missingConsent)
                        StatusChip(
                          l.dashConsentMissingFlag,
                          tone: ChipTone.attention,
                          icon: Icons.warning_amber_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: BinaaSpacing.sm),
                  _Fact(label: l.dashBirthLabel, value: born ?? l.dashNotSet),
                  _Fact(
                    label: l.dashContentLocaleLabel,
                    value: localeLabel(l, c.contentLocale),
                  ),
                  _Fact(
                    label: l.dashNumeralStyleLabel,
                    value: numeralLabel(l, d.numeralStyle),
                  ),
                  if (d.adminNote != null)
                    _Fact(label: l.dashAdminNote, value: d.adminNote!),
                  const SizedBox(height: BinaaSpacing.md),
                  Wrap(
                    spacing: BinaaSpacing.sm,
                    runSpacing: BinaaSpacing.sm,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('openProfile'),
                        icon: const Icon(Icons.assignment_ind_outlined),
                        label: Text(l.dashOpenProfile),
                        onPressed: () => context.go(DashRoutes.child(c.id)),
                      ),
                      if (c.status == ChildStatus.active)
                        OutlinedButton.icon(
                          key: const Key('deactivateChild'),
                          icon: const Icon(Icons.pause_circle_outline),
                          label: Text(l.dashDeactivateChild),
                          onPressed: () => _setActive(false),
                        ),
                      if (c.status == ChildStatus.deactivated)
                        OutlinedButton.icon(
                          key: const Key('reactivateChild'),
                          icon: const Icon(Icons.play_circle_outline),
                          label: Text(l.dashReactivateChild),
                          onPressed: () => _setActive(true),
                        ),
                      if (!d.deletionRequested)
                        TextButton.icon(
                          key: const Key('requestDeletion'),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l.dashRequestDeletion),
                          onPressed: _requestDeletion,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              title: l.dashGuardiansSection,
              icon: Icons.family_restroom_outlined,
              trailing: TextButton.icon(
                key: const Key('linkGuardian'),
                icon: const Icon(Icons.link),
                label: Text(l.dashLinkGuardian),
                onPressed: () => _pick(guardian: true, detail: d),
              ),
              child: d.guardians.isEmpty
                  ? Text(l.dashNoGuardians)
                  : Column(
                      children: [
                        for (final g in d.guardians)
                          _PersonRow(
                            key: Key('guardian_${g.userId}'),
                            person: g,
                            actionLabel: l.dashUnlink,
                            actionIcon: Icons.link_off,
                            onAction: () => _remove(guardian: true, person: g),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              title: l.dashSpecialistsSection,
              icon: Icons.medical_services_outlined,
              trailing: TextButton.icon(
                key: const Key('assignSpecialist'),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l.dashAssignSpecialist),
                onPressed: () => _pick(guardian: false, detail: d),
              ),
              child: d.specialists.isEmpty
                  ? Text(l.dashNoSpecialists)
                  : Column(
                      children: [
                        for (final s in d.specialists)
                          _PersonRow(
                            key: Key('specialist_${s.userId}'),
                            person: s,
                            actionLabel: l.dashEndAssignment,
                            actionIcon: Icons.person_remove_outlined,
                            onAction: () => _remove(guardian: false, person: s),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: BinaaSpacing.md),
            SectionCard(
              title: l.dashConsentSection,
              icon: Icons.verified_user_outlined,
              child: d.consent.isEmpty
                  ? Text(l.dashNoGuardians)
                  : Column(
                      children: [
                        for (final e in d.consent) _ConsentRow(entry: e),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    super.key,
    required this.person,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });

  final LinkedPerson person;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xxs),
      child: Row(
        children: [
          InitialsAvatar(person.displayName, radius: 16),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(child: Text(person.displayName)),
          Text(
            l.dashSince(formatDay(context, person.since)),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tokens.inkMuted),
          ),
          IconButton(
            tooltip: actionLabel,
            icon: Icon(actionIcon),
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({required this.entry});

  final ConsentEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final (label, tone) = switch (entry.action) {
      ConsentAction.given => (l.dashConsentGiven, ChipTone.positive),
      ConsentAction.withdrawn => (l.dashConsentWithdrawn, ChipTone.negative),
      ConsentAction.none => (l.dashConsentNone, ChipTone.attention),
    };
    return Padding(
      key: Key('consent_${entry.guardianUserId}'),
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(entry.guardianName)),
          StatusChip(label, tone: tone),
          const SizedBox(width: BinaaSpacing.sm),
          if (entry.recordedAt != null)
            Flexible(
              flex: 3,
              child: Text(
                [
                  l.dashConsentDetail(
                    entry.version ?? '',
                    formatDay(context, entry.recordedAt!),
                  ),
                  if (entry.onPaper) l.dashConsentOnPaper,
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.inkMuted),
              ),
            ),
        ],
      ),
    );
  }
}

class _PickPersonDialog extends StatefulWidget {
  const _PickPersonDialog({required this.role, required this.exclude});

  final AppRole role;
  final Set<String> exclude;

  @override
  State<_PickPersonDialog> createState() => _PickPersonDialogState();
}

class _PickPersonDialogState extends State<_PickPersonDialog> {
  Future<List<AccountSummary>>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _people ??= _load();
  }

  Future<List<AccountSummary>> _load() async {
    final all = await DashboardScope.of(context).backend.listAccounts();
    return [
      for (final a in all)
        if (a.active &&
            a.roles.contains(widget.role) &&
            !widget.exclude.contains(a.userId))
          a,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('pickPersonDialog'),
      title: Text(
        widget.role == AppRole.guardian
            ? l.dashChooseGuardian
            : l.dashChooseSpecialist,
      ),
      content: SizedBox(
        width: 420,
        height: 320,
        child: Loader<List<AccountSummary>>(
          future: _people,
          onRetry: () => setState(() {
            _people = _load();
          }),
          builder: (context, people) => people.isEmpty
              ? EmptyState(
                  icon: Icons.person_search_outlined,
                  message: l.dashNoCandidates,
                )
              : ListView(
                  children: [
                    for (final p in people)
                      ListTile(
                        key: Key('pick_${p.userId}'),
                        leading: InitialsAvatar(p.displayName),
                        title: Text(p.displayName),
                        subtitle: p.email == null
                            ? null
                            : Text(p.email!, textDirection: TextDirection.ltr),
                        onTap: () => Navigator.pop(context, p),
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
      ],
    );
  }
}

class _AddChildDialog extends StatefulWidget {
  const _AddChildDialog();

  @override
  State<_AddChildDialog> createState() => _AddChildDialogState();
}

class _AddChildDialogState extends State<_AddChildDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  int? _year;
  int? _month;
  ContentLocale? _locale;
  NumeralStyle? _numerals;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_locale == null) {
      DashboardScope.of(context).backend.centerSettings().then((s) {
        if (mounted && _numerals == null) {
          setState(() {
            _locale ??= s.defaultLocale;
            _numerals ??= s.defaultNumeralStyle;
          });
        }
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final child = await backend.createChild(
        NewChild(
          displayName: _name.text,
          birthYear: _year,
          birthMonth: _month,
          contentLocale: _locale ?? ContentLocale.ar,
          numeralStyle: _numerals ?? NumeralStyle.western,
        ),
      );
      if (mounted) Navigator.pop(context, child);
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
    final thisYear = nowOf(context).year;
    return AlertDialog(
      key: const Key('addChildDialog'),
      title: Text(l.dashAddChild),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 400, maxWidth: 480),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('childNameField'),
                controller: _name,
                autofocus: true,
                maxLength: 60,
                decoration: InputDecoration(labelText: l.dashChildNameLabel),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? l.dashFieldRequired : null,
              ),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      key: const Key('birthYearField'),
                      initialValue: _year,
                      decoration: InputDecoration(
                        labelText: l.dashBirthYearLabel,
                      ),
                      items: [
                        for (var y = thisYear; y >= thisYear - 18; y--)
                          DropdownMenuItem(value: y, child: Text('$y')),
                      ],
                      onChanged: (v) => setState(() => _year = v),
                    ),
                  ),
                  const SizedBox(width: BinaaSpacing.md),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      key: const Key('birthMonthField'),
                      initialValue: _month,
                      decoration: InputDecoration(
                        labelText: l.dashBirthMonthLabel,
                      ),
                      items: [
                        for (var m = 1; m <= 12; m++)
                          DropdownMenuItem(value: m, child: Text('$m')),
                      ],
                      onChanged: (v) => setState(() => _month = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BinaaSpacing.md),
              DropdownButtonFormField<ContentLocale>(
                isExpanded: true,
                key: const Key('childLocaleField'),
                initialValue: _locale,
                decoration: InputDecoration(
                  labelText: l.dashContentLocaleLabel,
                ),
                items: [
                  for (final c in ContentLocale.values)
                    DropdownMenuItem(value: c, child: Text(localeLabel(l, c))),
                ],
                onChanged: (v) => setState(() => _locale = v),
              ),
              const SizedBox(height: BinaaSpacing.md),
              DropdownButtonFormField<NumeralStyle>(
                isExpanded: true,
                key: const Key('childNumeralsField'),
                initialValue: _numerals,
                decoration: InputDecoration(labelText: l.dashNumeralStyleLabel),
                items: [
                  for (final n in NumeralStyle.values)
                    DropdownMenuItem(value: n, child: Text(numeralLabel(l, n))),
                ],
                onChanged: (v) => setState(() => _numerals = v),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              Text(
                l.dashMinimalFieldsNote,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.inkMuted),
              ),
              if (_error != null) ...[
                const SizedBox(height: BinaaSpacing.sm),
                Text(_error!, style: TextStyle(color: tokens.error)),
              ],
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
          key: const Key('addChildSubmit'),
          onPressed: _busy ? null : _submit,
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}
