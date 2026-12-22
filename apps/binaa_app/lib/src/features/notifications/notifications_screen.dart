/// A08 – Notifications / الإشعارات (BK-087; FR-NT-02 – FR-NT-04).
///
/// The guardian's in-app list (newest first, unread marked by a label and
/// a dot, not only by colour), "mark all as read", and the choices: which
/// kinds, phone alerts **[pending D30/D7]** and quiet hours. Texts are
/// fixed ARB sentences per kind: no results, no clinical words, nothing
/// addressed to the child.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/adult_widgets.dart';
import '../parent/parent_providers.dart';
import '../parent/parent_widgets.dart';
import 'notification_models.dart';
import 'notifications_providers.dart';

/// The fixed sentence of [kind].
String notificationText(AppLocalizations l10n, NotificationKind kind) =>
    switch (kind) {
      NotificationKind.homeActivity => l10n.parentNotifHomeActivity,
      NotificationKind.planChanged => l10n.parentNotifPlanChanged,
      NotificationKind.noteShared => l10n.parentNotifNoteShared,
      NotificationKind.progressShared => l10n.parentNotifProgressShared,
      NotificationKind.announcement => l10n.commNotifAnnouncement,
      NotificationKind.message => l10n.commNotifMessage,
      NotificationKind.appointment => l10n.commNotifAppointment,
      NotificationKind.document => l10n.commNotifDocument,
    };

IconData _icon(NotificationKind kind) => switch (kind) {
  NotificationKind.homeActivity => Icons.home_rounded,
  NotificationKind.planChanged => Icons.event_note_rounded,
  NotificationKind.noteShared => Icons.chat_bubble_outline_rounded,
  NotificationKind.progressShared => Icons.insights_rounded,
  NotificationKind.announcement => Icons.campaign_outlined,
  NotificationKind.message => Icons.forum_outlined,
  NotificationKind.appointment => Icons.event_outlined,
  NotificationKind.document => Icons.folder_open_outlined,
};

/// A08.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({
    super.key,
    required this.onBack,
    required this.onOpen,
  });

  final VoidCallback onBack;

  /// Opens the page of a notification (P02, P03, P04 or P06).
  final ValueChanged<NotificationKind> onOpen;

  Future<void> _open(WidgetRef ref, GuardianNotification n) async {
    final children = ref.read(parentChildrenProvider);
    if (children.any((c) => c.childRef == n.childRef)) {
      ref.read(selectedParentChildRefProvider.notifier).select(n.childRef);
    }
    if (!n.read) {
      try {
        await ref.read(notificationsRepositoryProvider).markRead([n.id]);
      } on Object {
        // Read state is a convenience: opening the page still works.
      }
      ref.invalidate(guardianNotificationsProvider);
    }
    onOpen(n.kind);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final children = {
      for (final c in ref.watch(parentChildrenProvider))
        c.childRef: c.displayName,
    };
    return AdultPage.twoColumns(
      key: const Key('notificationsScreen'),
      title: l10n.parentNotifTitle,
      onBack: onBack,
      picture: AdultPicture.family,
      first: [
        ...switch (ref.watch(guardianNotificationsProvider)) {
          AsyncData(:final value) => [
            // Below each other when the text is large.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.parentNotifUnread(value.where((n) => !n.read).length),
                  key: const Key('notifUnreadCount'),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: BinaaTokens.of(context).ink),
                ),
                if (value.any((n) => !n.read))
                  TextButton(
                    key: const Key('notifMarkAllRead'),
                    onPressed: () async {
                      try {
                        await ref
                            .read(notificationsRepositoryProvider)
                            .markRead();
                      } on Object {
                        // Shown again as unread; nothing else to do.
                      }
                      ref.invalidate(guardianNotificationsProvider);
                    },
                    child: Text(l10n.parentNotifMarkAllRead),
                  ),
              ],
            ),
            const SizedBox(height: BinaaSpacing.sm),
            if (value.isEmpty)
              AdultMessage(key: const Key('notifEmpty'), l10n.parentNotifEmpty)
            else
              for (final n in value)
                _NotificationCard(
                  notification: n,
                  childName: children[n.childRef],
                  onTap: () => _open(ref, n),
                ),
          ],
          AsyncError() => [
            ParentLoadError(
              onRetry: () => ref.invalidate(guardianNotificationsProvider),
            ),
          ],
          _ => [const ParentLoading()],
        },
      ],
      second: [
        ParentSectionTitle(l10n.parentNotifSettings),
        const _PrefsSection(),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.childName,
    required this.onTap,
  });

  final GuardianNotification notification;
  final String? childName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final n = notification;
    final when = n.createdAt.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
      child: Material(
        key: Key('notif_${n.id}'),
        color: n.read ? tokens.surfaceCard : tokens.surfaceTint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          side: BorderSide(
            color: n.read ? tokens.outline : tokens.primary,
            width: tokens.outlineWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BinaaSizes.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(BinaaSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(_icon(n.kind), color: tokens.primaryDark),
                  const SizedBox(width: BinaaSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!n.read)
                          Row(
                            key: Key('notifNew_${n.id}'),
                            children: [
                              Icon(
                                Icons.circle,
                                size: BinaaSpacing.sm,
                                color: tokens.primaryDark,
                              ),
                              const SizedBox(width: BinaaSpacing.xs),
                              Text(
                                l10n.parentNotifNew,
                                style: text.labelMedium?.copyWith(
                                  color: tokens.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        Text(
                          notificationText(l10n, n.kind),
                          style: text.bodyLarge?.copyWith(color: tokens.ink),
                        ),
                        const SizedBox(height: BinaaSpacing.xs),
                        Text(
                          [
                            ?childName,
                            formatDateTime(when.toUtc()),
                          ].join(' · '),
                          style: text.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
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

/// Kinds, phone alerts and quiet hours. Every change is saved at once.
class _PrefsSection extends ConsumerStatefulWidget {
  const _PrefsSection();

  @override
  ConsumerState<_PrefsSection> createState() => _PrefsSectionState();
}

class _PrefsSectionState extends ConsumerState<_PrefsSection> {
  NotificationPrefs? _prefs;
  bool _sameTimes = false;

  Future<void> _save(NotificationPrefs next) async {
    if (!next.validQuietHours) {
      setState(() => _sameTimes = true);
      return;
    }
    final before = _prefs;
    setState(() {
      _prefs = next;
      _sameTimes = false;
    });
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final saved = await ref
          .read(notificationsRepositoryProvider)
          .savePrefs(next);
      if (!mounted) return;
      setState(() => _prefs = saved);
      ref.invalidate(guardianNotificationsProvider);
      messenger?.showSnackBar(SnackBar(content: Text(l10n.parentNotifSaved)));
    } on Object {
      if (mounted) setState(() => _prefs = before);
      messenger?.showSnackBar(SnackBar(content: Text(l10n.parentLoadError)));
    }
  }

  Future<void> _pickTime(bool start) async {
    final p = _prefs!;
    final current = start ? p.quietStart : p.quietEnd;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null) return;
    final t = DayTime(picked.hour, picked.minute);
    await _save(start ? p.copyWith(quietStart: t) : p.copyWith(quietEnd: t));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final loaded = ref.watch(notificationPrefsProvider);
    if (_prefs == null) {
      switch (loaded) {
        case AsyncData(:final value):
          _prefs = value;
        case AsyncError():
          return ParentLoadError(
            onRetry: () => ref.invalidate(notificationPrefsProvider),
          );
        default:
          return const ParentLoading();
      }
    }
    final p = _prefs!;
    Widget toggle(String key, String label, bool value, NotificationPrefs on) =>
        SwitchListTile(
          key: Key(key),
          contentPadding: EdgeInsets.zero,
          title: Text(
            label,
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
          value: value,
          onChanged: (_) => _save(on),
        );
    String time(DayTime t) => MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: t.hour, minute: t.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdultCard(
          key: const Key('notifPrefsKinds'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.parentNotifPrefsTitle,
                style: text.titleMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              toggle(
                'notifPrefHome',
                l10n.parentNotifPrefHome,
                p.homeActivities,
                p.copyWith(homeActivities: !p.homeActivities),
              ),
              toggle(
                'notifPrefPlan',
                l10n.parentNotifPrefPlan,
                p.planChanges,
                p.copyWith(planChanges: !p.planChanges),
              ),
              toggle(
                'notifPrefNotes',
                l10n.parentNotifPrefNotes,
                p.notesShared,
                p.copyWith(notesShared: !p.notesShared),
              ),
              toggle(
                'notifPrefProgress',
                l10n.parentNotifPrefProgress,
                p.progressShared,
                p.copyWith(progressShared: !p.progressShared),
              ),
              toggle(
                'notifPrefCenter',
                l10n.commNotifPref,
                p.centerContact,
                p.copyWith(centerContact: !p.centerContact),
              ),
            ],
          ),
        ),
        AdultCard(
          key: const Key('notifPrefsPush'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.parentNotifPushTitle,
                style: text.titleMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              toggle(
                'notifPrefPush',
                l10n.parentNotifPush,
                p.pushEnabled,
                p.copyWith(pushEnabled: !p.pushEnabled),
              ),
              if (!ref.watch(pushDeliveryProvider).available)
                AdultMessage(
                  key: const Key('notifPushPending'),
                  l10n.parentNotifPushPending,
                ),
              const SizedBox(height: BinaaSpacing.sm),
              Text(
                l10n.parentNotifQuietTitle,
                style: text.titleMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              toggle(
                'notifPrefQuiet',
                l10n.parentNotifQuiet,
                p.quietEnabled,
                p.copyWith(quietEnabled: !p.quietEnabled),
              ),
              if (p.quietEnabled)
                Wrap(
                  spacing: BinaaSpacing.sm,
                  runSpacing: BinaaSpacing.sm,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('notifQuietFrom'),
                      icon: const Icon(Icons.bedtime_outlined),
                      label: Text(
                        l10n.parentNotifQuietFrom(time(p.quietStart)),
                      ),
                      onPressed: () => _pickTime(true),
                    ),
                    OutlinedButton.icon(
                      key: const Key('notifQuietTo'),
                      icon: const Icon(Icons.wb_sunny_outlined),
                      label: Text(l10n.parentNotifQuietTo(time(p.quietEnd))),
                      onPressed: () => _pickTime(false),
                    ),
                  ],
                ),
              if (_sameTimes)
                AdultMessage(
                  key: const Key('notifQuietSame'),
                  l10n.parentNotifQuietSame,
                  error: true,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
