import 'dart:async';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../backend/backend.dart';
import '../backend/models.dart' show AccessPurpose;
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';
import '../widgets/contact_dialogs.dart';
import '../widgets/contact_icon.dart';
import 'child_profile_screen.dart' show PurposeForm;

/// Tabs of W12; the names are the last part of their addresses.
enum ContactTab { messages, announcements, appointments, documents, forms }

/// W12 – contact with families (BK-030, D81): conversations about the
/// assigned children, announcements, appointments, documents and forms.
/// Admins address all families; they read conversations and answers only
/// with a purpose (D41) and answer as the administration of the center
/// (D83, BK-144). The database checks every right.
class ContactScreen extends StatefulWidget {
  const ContactScreen({
    super.key,
    this.tab = ContactTab.messages,
    this.childId,
  });

  final ContactTab tab;

  /// Child whose conversation is open.
  final String? childId;

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  Future<StaffComm>? _data;

  DashboardBackend get _backend => DashboardScope.of(context).backend;
  bool get _isAdmin => DashboardScope.of(context).session.user!.isAdmin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _backend.commOverview();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _data = _backend.commOverview();
    });
  }

  /// Reads the list again and keeps the page as it is meanwhile.
  Future<void> _refreshList() async {
    final StaffComm data;
    try {
      data = await _backend.commOverview();
    } on Object {
      return; // The list stays as it was until the page is opened again.
    }
    if (!mounted) return;
    setState(() {
      _data = SynchronousFuture(data);
    });
  }

  /// Runs [action], says so and reads everything again.
  Future<void> _run(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    await runAction(context, action, done: l.commStaffDone);
    _reload();
  }

  Future<void> _ask(
    String title,
    String body,
    String action,
    Future<void> Function() run, {
    bool destructive = false,
  }) async {
    if (await confirm(
      context,
      title: title,
      body: body,
      action: action,
      destructive: destructive,
    )) {
      await _run(run);
    }
  }

  Future<void> _dialog(Widget dialog) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => dialog,
    );
    if ((saved ?? false) && mounted) {
      showMessage(context, AppLocalizations.of(context).commStaffSaved);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l.commStaffTitle, subtitle: l.commStaffSubtitle),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: BinaaSpacing.lg),
          child: SegmentedButton<ContactTab>(
            key: const Key('contactTabs'),
            showSelectedIcon: false,
            segments: [
              for (final t in ContactTab.values)
                ButtonSegment(
                  value: t,
                  label: Text(switch (t) {
                    ContactTab.messages => l.commMessages,
                    ContactTab.announcements => l.commStaffAnnouncements,
                    ContactTab.appointments => l.commAppointments,
                    ContactTab.documents => l.commStaffDocuments,
                    ContactTab.forms => l.commFormsTitle,
                  }, key: Key('contactTab_${t.name}')),
                ),
            ],
            selected: {widget.tab},
            onSelectionChanged: (s) =>
                context.go(DashRoutes.contactTab(s.first)),
          ),
        ),
        const SizedBox(height: BinaaSpacing.md),
        Expanded(
          child: Loader<StaffComm>(
            future: _data,
            onRetry: _reload,
            builder: (context, data) => switch (widget.tab) {
              ContactTab.messages => _MessagesTab(
                data: data,
                childId: widget.childId,
                onSent: _refreshList,
              ),
              ContactTab.announcements => _announcements(l, data),
              ContactTab.appointments => _appointments(l, data),
              ContactTab.documents => _documents(l, data),
              ContactTab.forms => _forms(l, data),
            },
          ),
        ),
      ],
    );
  }

  Widget _list({
    required String key,
    required Widget? action,
    required String empty,
    required IconData icon,
    required List<Widget> items,
  }) => ListView(
    key: Key(key),
    padding: const EdgeInsets.fromLTRB(
      BinaaSpacing.lg,
      0,
      BinaaSpacing.lg,
      BinaaSpacing.lg,
    ),
    children: [
      if (action != null)
        Align(alignment: AlignmentDirectional.centerStart, child: action),
      const SizedBox(height: BinaaSpacing.md),
      if (items.isEmpty) EmptyState(icon: icon, message: empty),
      for (final i in items) ...[i, const SizedBox(height: BinaaSpacing.md)],
    ],
  );

  /// Whether the person can address any family at all.
  bool _canShare(StaffComm data) =>
      _isAdmin || data.children.any((c) => c.open);

  // --- announcements -------------------------------------------------------

  Widget _announcements(AppLocalizations l, StaffComm data) {
    final code = Localizations.localeOf(context).languageCode;
    void edit([StaffAnnouncement? a]) => _dialog(
      AnnouncementDialog(
        backend: _backend,
        isAdmin: _isAdmin,
        children: data.children,
        editing: a,
      ),
    );
    return _list(
      key: 'contactAnnouncements',
      icon: Icons.campaign_outlined,
      empty: l.commStaffAnnouncementsEmpty,
      action: _isAdmin || data.children.isNotEmpty
          ? FilledButton.icon(
              key: const Key('newAnnouncement'),
              onPressed: edit,
              icon: const Icon(Icons.add),
              label: Text(l.commStaffNewAnnouncement),
            )
          : null,
      items: [
        for (final a in data.announcements)
          _Item(
            key: Key('announcement_${a.id}'),
            title: commText(a.title, code),
            chip: _publishChip(l, a.status),
            body: commText(a.body, code),
            facts: [
              _audience(l, data, a.childIds),
              formatDayTime(context, a.at),
              if (a.status == CommPublishStatus.published)
                l.commStaffReadCount(a.readCount),
            ],
            actions: [
              if (a.mayManage) ...[
                if (a.status == CommPublishStatus.draft)
                  _publishButton(
                    l,
                    a.id,
                    () => _backend.publishAnnouncement(a.id),
                  ),
                if (a.status == CommPublishStatus.published)
                  _withdrawButton(
                    l,
                    a.id,
                    () => _backend.withdrawAnnouncement(a.id),
                  )
                else
                  TextButton(
                    key: Key('edit_${a.id}'),
                    onPressed: () => edit(a),
                    child: Text(
                      a.status == CommPublishStatus.draft
                          ? l.commStaffEdit
                          : l.commStaffEditAgain,
                    ),
                  ),
              ],
            ],
          ),
      ],
    );
  }

  String _audience(AppLocalizations l, StaffComm data, List<String> ids) {
    if (ids.isEmpty) return l.commStaffAllFamilies;
    final names = [for (final id in ids) ?data.childName(id)];
    return names.isEmpty
        ? l.commStaffChosenFamilies
        : '${l.commStaffChosenFamilies}: ${names.join(' · ')}';
  }

  Widget _publishChip(AppLocalizations l, CommPublishStatus s) => switch (s) {
    CommPublishStatus.draft => StatusChip(
      l.commStaffDraft,
      icon: Icons.edit_outlined,
    ),
    CommPublishStatus.published => StatusChip(
      l.commStaffPublished,
      tone: ChipTone.positive,
      icon: Icons.check_circle_outline,
    ),
    CommPublishStatus.withdrawn => StatusChip(
      l.commStaffWithdrawn,
      icon: Icons.visibility_off_outlined,
    ),
  };

  Widget _publishButton(
    AppLocalizations l,
    String id,
    Future<void> Function() publish,
  ) => FilledButton(
    key: Key('publish_$id'),
    onPressed: () => _ask(
      l.commStaffPublishTitle,
      l.commStaffPublishBody,
      l.commStaffPublish,
      publish,
    ),
    child: Text(l.commStaffPublish),
  );

  Widget _withdrawButton(
    AppLocalizations l,
    String id,
    Future<void> Function() withdraw,
  ) => TextButton(
    key: Key('withdraw_$id'),
    onPressed: () => _ask(
      l.commStaffWithdrawTitle,
      l.commStaffWithdrawBody,
      l.commStaffWithdraw,
      withdraw,
      destructive: true,
    ),
    child: Text(l.commStaffWithdraw),
  );

  // --- appointments --------------------------------------------------------

  Widget _appointments(AppLocalizations l, StaffComm data) {
    final now = nowOf(context);
    void propose([StaffAppointment? replacing]) => _dialog(
      AppointmentDialog(
        backend: _backend,
        now: now,
        children: data.children,
        replacing: replacing,
      ),
    );
    final upcoming = [
      for (final a in data.appointments)
        if (a.appointment.isUpcoming(now)) a,
    ];
    final past = [
      for (final a in data.appointments.reversed)
        if (!a.appointment.isUpcoming(now)) a,
    ];
    Widget card(StaffAppointment s, {required bool open}) {
      final a = s.appointment;
      final child = data.childName(s.childId);
      return _Item(
        key: Key('appointment_${a.id}'),
        title: [?child, formatDayTime(context, a.startsAt)].join(' · '),
        chip: switch (a.status) {
          AppointmentStatus.cancelled => StatusChip(
            l.commStatusCancelled,
            icon: Icons.event_busy_outlined,
          ),
          _ when !open => StatusChip(l.commStatusPast, icon: Icons.history),
          AppointmentStatus.proposed => StatusChip(
            l.commStaffWaiting,
            tone: ChipTone.brand,
            icon: Icons.schedule,
          ),
          AppointmentStatus.confirmed => StatusChip(
            l.commStaffConfirmed,
            tone: ChipTone.positive,
            icon: Icons.event_available_outlined,
          ),
          AppointmentStatus.changeRequested => StatusChip(
            l.commStaffChange,
            tone: ChipTone.attention,
            icon: Icons.update,
          ),
        },
        body: a.status == AppointmentStatus.changeRequested
            ? [
                if (a.changeReason case final r?) changeReasonLabel(l, r),
                ?a.changeNote,
              ].join('\n')
            : a.note,
        facts: [
          appointmentPurposeLabel(l, a.purpose),
          appointmentPlaceLabel(l, a.place),
          l.commMinutes(a.durationMin),
        ],
        actions: [
          if (open && child != null) ...[
            OutlinedButton(
              key: Key('newTime_${a.id}'),
              onPressed: () => propose(s),
              child: Text(l.commStaffNewTime),
            ),
            TextButton(
              key: Key('cancelAppointment_${a.id}'),
              onPressed: () => _ask(
                l.commStaffCancelTitle,
                l.commStaffCancelBody,
                l.commStaffCancelAppointment,
                () => _backend.cancelAppointment(a.id),
                destructive: true,
              ),
              child: Text(l.commStaffCancelAppointment),
            ),
          ],
        ],
      );
    }

    return _list(
      key: 'contactAppointments',
      icon: Icons.event_outlined,
      empty: l.commStaffAppointmentsEmpty,
      action: data.children.any((c) => c.open)
          ? FilledButton.icon(
              key: const Key('newAppointment'),
              onPressed: propose,
              icon: const Icon(Icons.add),
              label: Text(l.commStaffNewAppointment),
            )
          : null,
      items: [
        for (final a in upcoming) card(a, open: true),
        if (past.isNotEmpty) _Heading(l.commPast),
        for (final a in past) card(a, open: false),
      ],
    );
  }

  // --- documents -----------------------------------------------------------

  Future<void> _openFile(StaffDocument d) async {
    final l = AppLocalizations.of(context);
    await runAction(context, () async {
      final link = await _backend.documentLink(d);
      if (link == null) {
        if (mounted) showMessage(context, l.commFileDemo);
      } else if (!await launchUrl(link) && mounted) {
        showMessage(context, l.commFileError);
      }
    });
  }

  Widget _documents(AppLocalizations l, StaffComm data) {
    final code = Localizations.localeOf(context).languageCode;
    return _list(
      key: 'contactDocuments',
      icon: Icons.folder_open_outlined,
      empty: l.commDocumentsEmpty,
      action: _canShare(data)
          ? FilledButton.icon(
              key: const Key('newDocument'),
              onPressed: () => _dialog(
                DocumentDialog(
                  backend: _backend,
                  isAdmin: _isAdmin,
                  children: data.children,
                ),
              ),
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(l.commStaffShareDocument),
            )
          : null,
      items: [
        for (final d in data.documents)
          _Item(
            key: Key('document_${d.id}'),
            title: commText(d.title, code),
            chip: _publishChip(
              l,
              d.withdrawn
                  ? CommPublishStatus.withdrawn
                  : CommPublishStatus.published,
            ),
            facts: [
              _audience(l, data, [?d.childId]),
              fileLabel(l, d.mimeType, d.sizeBytes),
              formatDayTime(context, d.at),
              if (!d.withdrawn) l.commStaffReadCount(d.readCount),
            ],
            actions: [
              if (!d.withdrawn) ...[
                OutlinedButton(
                  key: Key('open_${d.id}'),
                  onPressed: () => _openFile(d),
                  child: Text(l.commOpenFile),
                ),
                if (d.mayManage)
                  _withdrawButton(
                    l,
                    d.id,
                    () => _backend.withdrawDocument(d.id),
                  ),
              ],
            ],
          ),
      ],
    );
  }

  // --- forms ---------------------------------------------------------------

  Widget _forms(AppLocalizations l, StaffComm data) {
    final code = Localizations.localeOf(context).languageCode;
    void edit([StaffForm? f]) => _dialog(
      FormDialog(
        backend: _backend,
        isAdmin: _isAdmin,
        children: data.children,
        editing: f,
      ),
    );
    return _list(
      key: 'contactForms',
      icon: Icons.assignment_outlined,
      empty: l.commStaffFormsEmpty,
      action: _canShare(data)
          ? FilledButton.icon(
              key: const Key('newForm'),
              onPressed: edit,
              icon: const Icon(Icons.add),
              label: Text(l.commStaffNewForm),
            )
          : null,
      items: [
        for (final f in data.forms)
          _Item(
            key: Key('form_${f.id}'),
            title: commText(f.title, code),
            chip: _publishChip(l, f.status),
            body: [
              for (final (i, q) in f.questions.indexed)
                '${i + 1}. ${commText(q.text, code)}',
            ].join('\n'),
            facts: [
              _audience(l, data, [?f.childId]),
              formatDayTime(context, f.at),
              if (f.status != CommPublishStatus.draft)
                l.commStaffAnswers(f.answerCount),
            ],
            actions: [
              if (f.answerCount > 0)
                OutlinedButton(
                  key: Key('answers_${f.id}'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => FormAnswersDialog(
                      backend: _backend,
                      form: f,
                      needsPurpose:
                          _isAdmin &&
                          !data.children.any(
                            (c) => c.id == f.childId && c.assigned,
                          ),
                    ),
                  ),
                  child: Text(l.commStaffShowAnswers),
                ),
              if (f.mayManage && f.status == CommPublishStatus.draft) ...[
                _publishButton(l, f.id, () => _backend.publishForm(f.id)),
                TextButton(
                  key: Key('edit_${f.id}'),
                  onPressed: () => edit(f),
                  child: Text(l.commStaffEdit),
                ),
              ],
              if (f.mayManage && f.status == CommPublishStatus.published)
                _withdrawButton(l, f.id, () => _backend.withdrawForm(f.id)),
            ],
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      color: BinaaTokens.of(context).ink,
      fontWeight: BinaaFonts.bold,
    ),
  );
}

/// One announcement, appointment, document or form.
class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.title,
    required this.chip,
    required this.facts,
    required this.actions,
    this.body,
  });

  final String title;
  final Widget chip;
  final String? body;
  final List<String> facts;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context).textTheme;
    return SectionCard(
      title: title,
      // A long status wraps instead of pushing the title out.
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: chip,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (body case final b? when b.isNotEmpty) ...[
            Text(
              b,
              textDirection: directionOf(context, b),
              textAlign: pageSide(context),
              style: theme.bodyMedium?.copyWith(color: tokens.ink),
            ),
            const SizedBox(height: BinaaSpacing.sm),
          ],
          Text(
            // Isolated, so names and numbers keep their places.
            facts.map((f) => '\u2068$f\u2069').join(' · '),
            style: theme.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: BinaaSpacing.sm),
            Wrap(
              spacing: BinaaSpacing.sm,
              runSpacing: BinaaSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

// --- messages ---------------------------------------------------------------

class _MessagesTab extends StatelessWidget {
  const _MessagesTab({
    required this.data,
    required this.childId,
    required this.onSent,
  });

  final StaffComm data;
  final String? childId;
  final VoidCallback onSent;

  /// The family wrote last and can still be answered.
  bool _waits(CommChild c) => c.open && (data.thread(c.id)?.waiting ?? false);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (data.children.isEmpty) {
      return EmptyState(
        icon: Icons.forum_outlined,
        message: l.commStaffNoChildren,
      );
    }
    // Families who wait for an answer come first, then the newest
    // conversations, then the others by name.
    final written = [
      for (final t in data.threads)
        ...data.children.where((c) => c.id == t.childId),
    ];
    final children = [
      ...written.where(_waits),
      ...written.where((c) => !_waits(c)),
      for (final c in data.children)
        if (data.thread(c.id) == null) c,
    ];
    final selected = children.where((c) => c.id == childId).firstOrNull;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 320,
          child: ListView(
            key: const Key('contactChildren'),
            padding: const EdgeInsetsDirectional.only(start: BinaaSpacing.lg),
            children: [
              for (final c in children)
                Material(
                  type: MaterialType.transparency,
                  child: _childTile(context, l, c, selected: c == selected),
                ),
            ],
          ),
        ),
        const SizedBox(width: BinaaSpacing.md),
        Expanded(
          child: selected == null
              ? EmptyState(
                  icon: Icons.forum_outlined,
                  message: l.commStaffPickChild,
                )
              : _ThreadPane(
                  key: ValueKey(selected.id),
                  child: selected,
                  onSent: onSent,
                ),
        ),
      ],
    );
  }

  Widget _childTile(
    BuildContext context,
    AppLocalizations l,
    CommChild c, {
    required bool selected,
  }) {
    final t = data.thread(c.id);
    final unread = selected ? 0 : t?.unread ?? 0;
    return ListTile(
      key: Key('contactChild_${c.id}'),
      selected: selected,
      selectedTileColor: BinaaTokens.of(context).surfaceTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      leading: InitialsAvatar(c.name),
      title: Text(c.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (t) {
            null => l.commStaffNoMessagesYet,
            CommThreadInfo(lastFromStaff: true) => l.commStaffLastCenter(
              formatDay(context, t.lastAt),
            ),
            _ => l.commStaffLastFamily(formatDay(context, t.lastAt)),
          }),
          if (unread > 0)
            StatusChip(
              l.commStaffUnread(unread),
              tone: ChipTone.brand,
              icon: Icons.mark_chat_unread_outlined,
            )
          else if (_waits(c))
            StatusChip(
              key: Key('needsAnswer_${c.id}'),
              l.commStaffNeedsAnswer,
              tone: ChipTone.attention,
              icon: Icons.schedule,
            ),
        ],
      ),
      onTap: () => context.go(DashRoutes.contactChild(c.id)),
    );
  }
}

class _ThreadPane extends StatefulWidget {
  const _ThreadPane({super.key, required this.child, required this.onSent});

  final CommChild child;
  final VoidCallback onSent;

  @override
  State<_ThreadPane> createState() => _ThreadPaneState();
}

class _ThreadPaneState extends State<_ThreadPane> {
  final _text = TextEditingController();
  Future<StaffThread>? _thread;
  bool _sending = false;

  /// Why an admin opened the conversation; used again after sending.
  AccessPurpose? _purpose;

  /// Kept while the same text is sent again: a lost answer never makes two
  /// messages.
  String? _id;
  String? _idText;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // An admin says why first (D41).
    if (widget.child.assigned) _thread ??= _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<StaffThread> _load() async {
    final thread = await DashboardScope.of(context).backend
        .commThread(widget.child.id, purpose: _purpose);
    // Reading it cleared its unread mark.
    contactChanged.value++;
    return thread;
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    if (_idText != body) {
      _id = newCommId();
      _idText = body;
    }
    setState(() => _sending = true);
    final backend = DashboardScope.of(context).backend;
    final sent = await runAction(
      context,
      () => backend.sendCommMessage(widget.child.id, id: _id!, body: body),
      done: AppLocalizations.of(context).commSent,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (sent) {
        _text.clear();
        _idText = null;
        _thread = _load();
      }
    });
    if (sent) widget.onSent();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_thread == null) {
      return PurposeForm(
        onOpen: (p) => setState(() {
          _purpose = p;
          _thread = _load();
        }),
      );
    }
    return Loader<StaffThread>(
      future: _thread,
      onRetry: () => setState(() {
        _thread = widget.child.assigned ? _load() : null;
      }),
      builder: (context, thread) => ListView(
        key: const Key('contactThread'),
        padding: const EdgeInsetsDirectional.only(
          end: BinaaSpacing.lg,
          bottom: BinaaSpacing.lg,
        ),
        children: [
          _Heading(l.commStaffThreadTitle(widget.child.name)),
          const SizedBox(height: BinaaSpacing.sm),
          ContactNotice(l.commStaffThreadNotice),
          const SizedBox(height: BinaaSpacing.md),
          if (thread.blocked)
            ContactNotice(
              key: const Key('threadBlocked'),
              l.commStaffNoConsent,
              icon: Icons.block,
            )
          else ...[
            if (!widget.child.assigned) ...[
              ContactNotice(
                key: const Key('asAdministration'),
                l.commStaffAsAdministration,
                icon: Icons.badge_outlined,
              ),
              const SizedBox(height: BinaaSpacing.md),
            ],
            TextField(
              key: const Key('threadText'),
              controller: _text,
              enabled: !_sending,
              minLines: 2,
              maxLines: 8,
              maxLength: CommLimits.message,
              decoration: InputDecoration(labelText: l.commMessageLabel),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                key: const Key('threadSend'),
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_outlined),
                label: Text(l.commSend),
              ),
            ),
          ],
          const SizedBox(height: BinaaSpacing.md),
          if (thread.messages.isEmpty) Text(l.commMessagesEmpty),
          for (final m in thread.messages) _message(context, l, m),
        ],
      ),
    );
  }

  Widget _message(BuildContext context, AppLocalizations l, StaffMessage m) {
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context).textTheme;
    return Align(
      alignment: m.fromStaff
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          key: Key('message_${m.id}'),
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
          padding: const EdgeInsets.all(BinaaSpacing.md),
          decoration: BoxDecoration(
            color: m.fromStaff ? tokens.surfaceTint : tokens.surfaceCard,
            borderRadius: const BorderRadius.all(
              Radius.circular(BinaaRadius.md),
            ),
            border: Border.all(color: tokens.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${m.fromAdministration
                    ? l.commStaffAdministration
                    : m.fromStaff
                    ? l.commStaffCenter
                    : l.commStaffFamily} · '
                '${m.mine ? l.commYou : m.sender}',
                style: theme.labelLarge?.copyWith(color: tokens.ink),
              ),
              const SizedBox(height: BinaaSpacing.xs),
              SelectableText(
                m.body,
                textDirection: directionOf(context, m.body),
                textAlign: pageSide(context),
                style: theme.bodyLarge?.copyWith(color: tokens.ink),
              ),
              const SizedBox(height: BinaaSpacing.xs),
              Text(
                formatDayTime(context, m.createdAt),
                style: theme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
