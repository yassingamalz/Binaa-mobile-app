/// P01 – Parent home / الرئيسية (BK-075; FR-PA-01, FR-SY-04, D8, D53).
///
/// What parents came for first (UX U15): news from the center, the child
/// switcher (siblings), "start playing" and the ways into P02 – P06, A06
/// and A08, all on the first screen of a phone. Then what is open today,
/// a short summary of this week in plain words (activities done, times
/// planned; no score), the idea of the day (BK-128),
/// "last updated" and the device's sync status (BK-051) in one line. Wide
/// tablets show the menu beside the rest.
/// Portrait on phones (the adult page holds it), both orientations on
/// tablets.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../data/sync_status_card.dart';
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import '../notifications/notifications_providers.dart';
import '../notifications/notifications_screen.dart' show notificationText;
import 'parent_ideas.dart' show IdeaOfTheDayCard;
import 'parent_models.dart';
import 'parent_providers.dart';
import 'parent_reminder.dart';
import 'parent_today.dart';
import 'parent_widgets.dart';

class ParentHomeScreen extends ConsumerWidget {
  const ParentHomeScreen({
    super.key,
    required this.onBack,
    required this.onStartChildMode,
    required this.onPlay,
    required this.onOpenActivities,
    required this.onOpenProgress,
    required this.onOpenNotes,
    this.onOpenIdeas,
    required this.onOpenSettings,
    this.onOpenCommunication,
    this.onOpenNotifications,
    this.onOpenChildComfort,
    required this.onConsent,
  });

  final VoidCallback onBack;

  /// Child mode for [LinkedChild] (C01 through the boy / girl choice).
  final ValueChanged<LinkedChild> onStartChildMode;

  /// The game of an assignment, for this child (BK-147).
  final void Function(LinkedChild child, HomeAssignment assignment) onPlay;
  final VoidCallback onOpenActivities;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenNotes;

  /// P07 ideas to play together (BK-128); no tile when null.
  final VoidCallback? onOpenIdeas;
  final VoidCallback onOpenSettings;

  /// P06 communication with the center (BK-030); no tile when null.
  final VoidCallback? onOpenCommunication;

  /// A08 notifications (BK-087); no tile when null.
  final VoidCallback? onOpenNotifications;

  /// P05 – comfort settings of the selected child (BK-066).
  final VoidCallback? onOpenChildComfort;

  /// The consent A05 for a child without consent.
  final ValueChanged<LinkedChild> onConsent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final children = ref.watch(parentChildrenProvider);
    final child = ref.watch(parentChildProvider);
    // BK-136: a reminder that is on is set again when the area opens.
    ref.listen(parentReminderProvider, (_, _) {});
    final wide = AdultPage.isWide(context);
    final menu = _Menu([
      if (child != null) ...[
        ParentNavTile(
          key: const Key('parentNavActivities'),
          icon: Icons.home_rounded,
          title: l10n.parentActivitiesTile,
          hint: l10n.parentActivitiesTileHint,
          onTap: onOpenActivities,
        ),
        ParentNavTile(
          key: const Key('parentNavProgress'),
          icon: Icons.insights_rounded,
          title: l10n.parentProgressTile,
          hint: l10n.parentProgressTileHint,
          onTap: onOpenProgress,
        ),
        ParentNavTile(
          key: const Key('parentNavNotes'),
          icon: Icons.chat_bubble_outline_rounded,
          title: l10n.parentNotesTile,
          hint: l10n.parentNotesTileHint,
          onTap: onOpenNotes,
        ),
      ],
      if (onOpenIdeas case final open?)
        ParentNavTile(
          key: const Key('parentNavIdeas'),
          icon: Icons.toys_outlined,
          title: l10n.parentIdeasTile,
          hint: l10n.parentIdeasTileHint,
          onTap: open,
        ),
      if (onOpenNotifications case final open?)
        ParentNavTile(
          key: const Key('parentNavNotifications'),
          icon: Icons.notifications_none_rounded,
          title: l10n.parentNotifTile,
          hint: l10n.parentNotifTileHint,
          onTap: open,
        ),
      if (child != null)
        if (onOpenChildComfort case final open?)
          ParentNavTile(
            key: const Key('parentNavChildComfort'),
            icon: Icons.tune_rounded,
            title: l10n.childComfortOpen,
            hint: l10n.childComfortTitle,
            onTap: open,
          ),
      if (onOpenCommunication case final open?)
        ParentNavTile(
          key: const Key('parentNavCommunication'),
          icon: Icons.forum_outlined,
          title: l10n.parentCommunicationTile,
          hint: l10n.parentCommunicationTileHint,
          onTap: open,
        ),
      ParentNavTile(
        key: const Key('parentNavSettings'),
        icon: Icons.settings_rounded,
        title: l10n.parentSettingsTile,
        hint: l10n.parentSettingsTileHint,
        onTap: onOpenSettings,
      ),
    ]);
    return AdultPage.twoColumns(
      key: const Key('parentHomeScreen'),
      title: l10n.parentHomeTitle,
      onBack: onBack,
      picture: AdultPicture.family,
      first: [
        if (onOpenNotifications case final open?) _NewsBanner(onOpen: open),
        if (child == null)
          AdultMessage(l10n.parentNoChildren)
        else ...[
          if (children.length > 1)
            _ChildSwitcher(children: children, selected: child),
          if (child.consentGiven == false)
            AdultCard(
              key: const Key('parentConsentCard'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdultMessage(l10n.parentNeedsConsent(child.displayName)),
                  GradientButton(
                    key: const Key('parentGiveConsent'),
                    label: l10n.parentGiveConsent,
                    centerLabel: true,
                    onPressed: () => onConsent(child),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
              child: GradientButton(
                key: const Key('parentStartPlaying'),
                label: l10n.parentStartPlaying,
                icon: Icons.play_arrow_rounded,
                centerLabel: true,
                onPressed: () => onStartChildMode(child),
              ),
            ),
        ],
        if (!wide) menu,
        if (child != null) ...[
          ParentTodayCard(
            child: child,
            onPlay: child.consentGiven == false
                ? null
                : (assignment) => onPlay(child, assignment),
          ),
          _WeekSummary(child: child),
          if (onOpenIdeas case final open?) IdeaOfTheDayCard(onOpenAll: open),
          const SyncStatusCard(quiet: true),
        ],
      ],
      second: [if (wide) menu],
    );
  }
}

/// New notifications (A08) on top of P01: how many and the newest one, so
/// that nobody misses a message of the specialist. Nothing when all is
/// read, loading or not available.
class _NewsBanner extends ConsumerWidget {
  const _NewsBanner({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = [
      ...?ref.watch(guardianNotificationsProvider).value?.where((n) => !n.read),
    ];
    if (unread.isEmpty) return const SizedBox.shrink();
    final newest = unread.reduce(
      (a, b) => b.createdAt.isAfter(a.createdAt) ? b : a,
    );
    final l10n = AppLocalizations.of(context);
    return ParentNavTile(
      key: const Key('parentNews'),
      icon: Icons.notifications_active_rounded,
      title: l10n.parentNotifUnread(unread.length),
      hint: notificationText(l10n, newest.kind),
      highlighted: true,
      onTap: onOpen,
    );
  }
}

/// The ways into the other pages: two small tiles per line, so that a phone
/// shows all of them at once; full tiles with a hint beside the content on
/// wide screens and when the text is large.
class _Menu extends StatelessWidget {
  const _Menu(this.tiles);

  final List<ParentNavTile> tiles;

  /// Two tiles per line fit up to this text size.
  static const double _compactUpToScale = 1.2;

  @override
  Widget build(BuildContext context) {
    if (AdultPage.isWide(context) ||
        MediaQuery.textScalerOf(context).scale(1) > _compactUpToScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: tiles,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i += 2)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : BinaaSpacing.sm),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tiles[i].compact()),
                    if (i + 1 < tiles.length) ...[
                      const SizedBox(width: BinaaSpacing.sm),
                      Expanded(child: tiles[i + 1].compact()),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Siblings as chips; the chosen one is marked by a check, not only by
/// colour.
class _ChildSwitcher extends ConsumerWidget {
  const _ChildSwitcher({required this.children, required this.selected});

  final List<LinkedChild> children;
  final LinkedChild selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return Semantics(
      label: l10n.parentChildSwitcherLabel,
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: BinaaSpacing.sm,
          runSpacing: BinaaSpacing.sm,
          children: [
            for (final c in children)
              ChoiceChip(
                key: Key('parentChild_${c.childRef}'),
                label: Text(c.displayName),
                selected: c.childRef == selected.childRef,
                showCheckmark: true,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                labelStyle: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: tokens.ink),
                selectedColor: tokens.surfaceTint,
                backgroundColor: tokens.surfaceCard,
                side: BorderSide(
                  color: c.childRef == selected.childRef
                      ? tokens.primary
                      : tokens.outline,
                  width: tokens.outlineWidth,
                ),
                onSelected: (_) => ref
                    .read(selectedParentChildRefProvider.notifier)
                    .select(c.childRef),
              ),
          ],
        ),
      ),
    );
  }
}

/// This week in a few calm words.
class _WeekSummary extends ConsumerWidget {
  const _WeekSummary({required this.child});

  final LinkedChild child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final overview = ref.watch(parentOverviewProvider(child.childRef));
    return AdultCard(
      key: const Key('parentWeekSummary'),
      child: switch (overview) {
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              child.displayName,
              style: text.headlineSmall?.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              l10n.parentWeekRange(
                formatDayMonth(value.from),
                formatDayMonth(value.to),
              ),
              style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: BinaaSpacing.md),
            _SummaryLine(
              icon: Icons.check_circle_outline_rounded,
              text: l10n.parentWeekSummary(value.doneThisWeek),
            ),
            _SummaryLine(
              icon: Icons.event_note_rounded,
              text: l10n.parentWeekPlanned(value.plannedThisWeek),
            ),
            _SummaryLine(
              icon: Icons.favorite_border_rounded,
              text: l10n.parentWeekEncourage,
            ),
            const SizedBox(height: BinaaSpacing.sm),
            ParentWeekGlance(overview: value),
            const SizedBox(height: BinaaSpacing.md),
            ParentFreshness(overview: value),
          ],
        ),
        AsyncError() => ParentLoadError(
          onRetry: () => ref.invalidate(parentOverviewProvider(child.childRef)),
        ),
        _ => const ParentLoading(),
      },
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.primaryDark, size: BinaaSizes.icon),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}
