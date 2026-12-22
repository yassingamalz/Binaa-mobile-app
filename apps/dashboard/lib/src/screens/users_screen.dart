import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/models.dart';
import '../scope.dart';
import '../widgets/common.dart';

/// W08 – users and invitations (BK-046, FR-AD-01, FR-ID-01): invite,
/// resend, cancel, change the fixed roles, deactivate. There is no role
/// editor: the roles are admin, specialist and guardian; the child profile
/// has no sign-in (FR-ID-03). Every change is audit-logged by the backend.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersData {
  const _UsersData(this.accounts, this.invitations);

  final List<AccountSummary> accounts;
  final List<InvitationInfo> invitations;
}

class _UsersScreenState extends State<UsersScreen> {
  Future<_UsersData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_UsersData> _load() async {
    final backend = DashboardScope.of(context).backend;
    final accounts = await backend.listAccounts();
    final invitations = await backend.listInvitations();
    return _UsersData(accounts, invitations);
  }

  void _reload() => setState(() {
    _data = _load();
  });

  String _link(InvitationTicket ticket) {
    final config = DashboardScope.of(context).config;
    final here = Uri.base;
    final web = here.scheme == 'http' || here.scheme == 'https';
    var base = config.publicUrl.isNotEmpty
        ? config.publicUrl
        : (web ? '${here.origin}${here.path}' : '');
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    return '$base/#/invite/${ticket.token}';
  }

  Future<void> _showTicket(InvitationTicket ticket) async {
    final l = AppLocalizations.of(context);
    final link = _link(ticket);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('inviteLinkDialog'),
        title: Text(l.dashInviteLinkTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.dashInviteLinkBody(
                  formatDayTime(context, ticket.expiresAt),
                  ticket.email,
                ),
              ),
              const SizedBox(height: BinaaSpacing.md),
              SelectableText(
                link,
                key: const Key('inviteLink'),
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: BinaaSpacing.sm),
              Text(
                l.dashInviteEmailPending,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: BinaaTokens.of(context).inkMuted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy),
            label: Text(l.dashCopyLink),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: link));
              if (context.mounted) showMessage(context, l.dashLinkCopied);
            },
          ),
          FilledButton(
            key: const Key('inviteLinkClose'),
            onPressed: () => Navigator.pop(context),
            child: Text(l.dashClose),
          ),
        ],
      ),
    );
  }

  Future<void> _invite() async {
    final ticket = await showDialog<InvitationTicket>(
      context: context,
      builder: (_) => const _InviteDialog(),
    );
    if (ticket == null || !mounted) return;
    _reload();
    await _showTicket(ticket);
  }

  Future<void> _resend(InvitationInfo inv) async {
    final backend = DashboardScope.of(context).backend;
    InvitationTicket? ticket;
    final ok = await runAction(context, () async {
      ticket = await backend.resendInvitation(inv.id);
    });
    if (!mounted || !ok) return;
    _reload();
    await _showTicket(ticket!);
  }

  Future<void> _cancel(InvitationInfo inv) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final ok = await runAction(
      context,
      () => backend.cancelInvitation(inv.id),
      done: l.dashInvitationCancelled,
    );
    if (ok && mounted) _reload();
  }

  Future<void> _roles(AccountSummary account) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _RolesDialog(account: account),
    );
    if ((changed ?? false) && mounted) _reload();
  }

  Future<void> _deactivate(AccountSummary account) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final yes = await confirm(
      context,
      title: l.dashDeactivateConfirmTitle(account.displayName),
      body: l.dashDeactivateConfirmBody,
      action: l.dashDeactivate,
      destructive: true,
    );
    if (!yes || !mounted) return;
    final ok = await runAction(
      context,
      () => backend.deactivateAccount(account.userId),
      done: l.dashSaved,
    );
    if (ok && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l.dashUsersTitle,
          subtitle: l.dashRolesFixedNote,
          actions: [
            FilledButton.icon(
              key: const Key('inviteButton'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(l.dashInviteButton),
              onPressed: _invite,
            ),
          ],
        ),
        Expanded(
          child: Loader<_UsersData>(
            future: _data,
            onRetry: _reload,
            builder: (context, data) => ListView(
              padding: const EdgeInsets.fromLTRB(
                BinaaSpacing.lg,
                0,
                BinaaSpacing.lg,
                BinaaSpacing.lg,
              ),
              children: [
                SectionCard(
                  title: l.dashAccountsSection,
                  icon: Icons.people_alt_outlined,
                  child: Column(
                    children: [
                      for (final a in data.accounts)
                        _AccountRow(
                          account: a,
                          onRoles: () => _roles(a),
                          onDeactivate: () => _deactivate(a),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: BinaaSpacing.md),
                SectionCard(
                  title: l.dashInvitationsSection,
                  icon: Icons.mark_email_unread_outlined,
                  child: data.invitations.isEmpty
                      ? Text(l.dashNoInvitations)
                      : Column(
                          children: [
                            for (final i in data.invitations)
                              _InvitationRow(
                                invitation: i,
                                onResend: () => _resend(i),
                                onCancel: () => _cancel(i),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.onRoles,
    required this.onDeactivate,
  });

  final AccountSummary account;
  final VoidCallback onRoles;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final me =
        DashboardScope.of(context).session.user?.userId == account.userId;
    return Padding(
      key: Key('account_${account.userId}'),
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xs),
      child: Row(
        children: [
          InitialsAvatar(account.displayName),
          const SizedBox(width: BinaaSpacing.md),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  me
                      ? '${account.displayName} ${l.dashYou}'
                      : account.displayName,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: tokens.ink,
                    fontWeight: BinaaFonts.semiBold,
                  ),
                ),
                if (account.email != null)
                  Text(
                    account.email!,
                    textDirection: TextDirection.ltr,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Wrap(
              spacing: BinaaSpacing.xs,
              runSpacing: BinaaSpacing.xs,
              children: [
                for (final r in AppRole.values)
                  if (account.roles.contains(r))
                    StatusChip(roleLabel(l, r), tone: ChipTone.brand),
              ],
            ),
          ),
          SizedBox(
            width: 124,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(
                account.active ? l.dashStatusActive : l.dashStatusDeactivated,
                tone: account.active ? ChipTone.positive : ChipTone.neutral,
              ),
            ),
          ),
          IconButton(
            key: Key('roles_${account.userId}'),
            tooltip: l.dashEditRoles,
            icon: const Icon(Icons.badge_outlined),
            onPressed: onRoles,
          ),
          IconButton(
            key: Key('deactivate_${account.userId}'),
            tooltip: l.dashDeactivate,
            icon: const Icon(Icons.person_off_outlined),
            onPressed: me || !account.active ? null : onDeactivate,
          ),
        ],
      ),
    );
  }
}

class _InvitationRow extends StatelessWidget {
  const _InvitationRow({
    required this.invitation,
    required this.onResend,
    required this.onCancel,
  });

  final InvitationInfo invitation;
  final VoidCallback onResend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final state = invitation.stateAt(nowOf(context));
    final (label, tone) = switch (state) {
      InvitationState.pending => (l.dashInvitationPending, ChipTone.attention),
      InvitationState.expired => (l.dashInvitationExpired, ChipTone.neutral),
      InvitationState.used => (l.dashInvitationUsed, ChipTone.positive),
    };
    return Padding(
      key: Key('invitation_${invitation.id}'),
      padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xs),
      child: Row(
        children: [
          Icon(Icons.mail_outline, color: tokens.outlineStrong),
          const SizedBox(width: BinaaSpacing.md),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invitation.email ?? l.dashInvitationNoEmail,
                  textDirection: invitation.email == null
                      ? null
                      : TextDirection.ltr,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(color: tokens.ink),
                ),
                Text(
                  state == InvitationState.used
                      ? formatDay(context, invitation.usedAt!)
                      : l.dashInvitationExpires(
                          formatDayTime(context, invitation.expiresAt),
                        ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(
                roleLabel(l, invitation.role),
                tone: ChipTone.brand,
              ),
            ),
          ),
          SizedBox(
            width: 124,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(label, tone: tone),
            ),
          ),
          IconButton(
            key: Key('resend_${invitation.id}'),
            tooltip: l.dashResend,
            icon: const Icon(Icons.forward_to_inbox_outlined),
            onPressed: state == InvitationState.used || invitation.email == null
                ? null
                : onResend,
          ),
          IconButton(
            key: Key('cancelInvitation_${invitation.id}'),
            tooltip: l.dashCancelInvitation,
            icon: const Icon(Icons.cancel_schedule_send_outlined),
            onPressed: state == InvitationState.pending ? onCancel : null,
          ),
        ],
      ),
    );
  }
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  AppRole _role = AppRole.specialist;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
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
      final ticket = await backend.createInvitation(_email.text, _role);
      if (mounted) Navigator.pop(context, ticket);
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
      key: const Key('inviteDialog'),
      title: Text(l.dashInviteDialogTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 380, maxWidth: 480),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('inviteEmailField'),
                controller: _email,
                autofocus: true,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l.dashEmailLabel),
                validator: (v) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch((v ?? '').trim())
                    ? null
                    : l.dashEmailInvalid,
              ),
              const SizedBox(height: BinaaSpacing.md),
              Text(
                l.dashInviteRoleLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: BinaaSpacing.xs),
              SegmentedButton<AppRole>(
                key: const Key('inviteRole'),
                segments: [
                  for (final r in AppRole.values)
                    ButtonSegment(
                      value: r,
                      label: Text(
                        roleLabel(l, r),
                        key: Key('inviteRole_${r.wire}'),
                      ),
                    ),
                ],
                selected: {_role},
                onSelectionChanged: (s) => setState(() => _role = s.first),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              Text(
                l.dashRolesFixedNote,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.inkMuted),
              ),
              if (_error != null) ...[
                const SizedBox(height: BinaaSpacing.sm),
                Text(
                  _error!,
                  key: const Key('inviteDialogError'),
                  style: TextStyle(color: tokens.error),
                ),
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
          key: const Key('inviteSubmit'),
          onPressed: _busy ? null : _submit,
          child: Text(l.dashInviteSend),
        ),
      ],
    );
  }
}

class _RolesDialog extends StatefulWidget {
  const _RolesDialog({required this.account});

  final AccountSummary account;

  @override
  State<_RolesDialog> createState() => _RolesDialogState();
}

class _RolesDialogState extends State<_RolesDialog> {
  late final Set<AppRole> _roles = {...widget.account.roles};
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_roles.isEmpty) {
      setState(() => _error = l.dashRolesAtLeastOne);
      return;
    }
    final backend = DashboardScope.of(context).backend;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await backend.setAccountRoles(widget.account.userId, _roles);
      if (mounted) Navigator.pop(context, true);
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
      key: const Key('rolesDialog'),
      title: Text(l.dashRolesDialogTitle(widget.account.displayName)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 360, maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in AppRole.values)
              CheckboxListTile(
                key: Key('roleBox_${r.wire}'),
                value: _roles.contains(r),
                title: Text(roleLabel(l, r)),
                onChanged: (v) => setState(
                  () => v == true ? _roles.add(r) : _roles.remove(r),
                ),
              ),
            Text(
              l.dashRolesFixedNote,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: tokens.inkMuted),
            ),
            if (_error != null) ...[
              const SizedBox(height: BinaaSpacing.sm),
              Text(
                _error!,
                key: const Key('rolesError'),
                style: TextStyle(color: tokens.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('rolesSave'),
          onPressed: _busy ? null : _save,
          child: Text(l.dashSave),
        ),
      ],
    );
  }
}
