import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// W01 – specialist home (BK-073; FR-MON-01, FR-MON-10, FR-MON-11,
/// FR-PL-05, FR-NT-01): the "ready for review" list (goals with criteria
/// met, new home results since the last review, devices not synced for a
/// long time) and the home figures of each assigned child. "Mark reviewed"
/// takes an optional note; the item then leaves the list. No push or
/// e-mail in the MVP: new results are seen here.
class SpecialistHomeScreen extends StatefulWidget {
  const SpecialistHomeScreen({super.key});

  @override
  State<SpecialistHomeScreen> createState() => _SpecialistHomeScreenState();
}

class _SpecialistHomeScreenState extends State<SpecialistHomeScreen> {
  Future<SpecialistHome>? _home;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _home ??= DashboardScope.of(context).backend.specialistHome();
  }

  void _reload() => setState(() {
    _home = DashboardScope.of(context).backend.specialistHome();
  });

  Future<void> _markReviewed(ReviewItem item) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _ReviewNoteDialog(childName: item.childName),
    );
    if (note == null || !mounted) return;
    final ok = await runAction(
      context,
      () => backend.markReviewed(item.childId, note: note),
      done: l.dashMarkedReviewed,
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = DashboardScope.of(context).session.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l.dashHomeTitle(user?.displayName ?? ''),
          subtitle: l.dashHomeSubtitle,
          actions: [
            IconButton(
              key: const Key('homeRefresh'),
              tooltip: l.dashRefresh,
              icon: const Icon(Icons.refresh),
              onPressed: _reload,
            ),
          ],
        ),
        Expanded(
          child: Loader<SpecialistHome>(
            future: _home,
            onRetry: _reload,
            builder: (context, home) {
              final review = _ReviewList(
                items: home.items,
                onMarkReviewed: _markReviewed,
              );
              final kids = _ChildrenTable(children: home.children);
              return LayoutBuilder(
                builder: (context, constraints) {
                  const padding = EdgeInsets.fromLTRB(
                    BinaaSpacing.lg,
                    0,
                    BinaaSpacing.lg,
                    BinaaSpacing.lg,
                  );
                  if (constraints.maxWidth < 1000) {
                    return ListView(
                      key: const Key('homeView'),
                      padding: padding,
                      children: [
                        review,
                        const SizedBox(height: BinaaSpacing.md),
                        kids,
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    key: const Key('homeView'),
                    padding: padding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: review),
                        const SizedBox(width: BinaaSpacing.md),
                        Expanded(flex: 6, child: kids),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReviewList extends StatelessWidget {
  const _ReviewList({required this.items, required this.onMarkReviewed});

  final List<ReviewItem> items;
  final ValueChanged<ReviewItem> onMarkReviewed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return SectionCard(
      key: const Key('reviewList'),
      title: l.dashReadyForReview,
      icon: Icons.fact_check_outlined,
      trailing: StatusChip(
        '${items.length}',
        tone: items.isEmpty ? ChipTone.neutral : ChipTone.attention,
      ),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.md),
              child: Text(
                l.dashReviewListEmpty,
                key: const Key('reviewListEmpty'),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: tokens.inkMuted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  _ReviewTile(item: item, onMarkReviewed: onMarkReviewed),
              ],
            ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.item, required this.onMarkReviewed});

  final ReviewItem item;
  final ValueChanged<ReviewItem> onMarkReviewed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final (icon, tone, kind, detail) = switch (item.kind) {
      ReviewItemKind.criteriaMet => (
        Icons.flag_circle_outlined,
        ChipTone.positive,
        l.dashItemCriteriaMet,
        l.dashItemCriteriaMetDetail(skillName(l, item.skillId ?? '')),
      ),
      ReviewItemKind.newHomeResults => (
        Icons.home_outlined,
        ChipTone.brand,
        l.dashItemNewResults,
        item.lastSevenDays
            ? l.dashItemNewResults7Days('${item.count}')
            : l.dashItemNewResultsDetail('${item.count}'),
      ),
      ReviewItemKind.unsynced => (
        Icons.sync_problem_outlined,
        ChipTone.attention,
        l.dashItemUnsynced,
        l.dashItemUnsyncedDetail(
          item.since == null
              ? l.dashNever
              : formatDayTime(context, item.since!),
        ),
      ),
    };
    final action = switch (item.kind) {
      ReviewItemKind.criteriaMet => TextButton(
        key: Key('openPlan_${item.key}'),
        onPressed: () => context.go(DashRoutes.plan(item.childId)),
        child: Text(l.dashOpenPlan),
      ),
      ReviewItemKind.newHomeResults => FilledButton.tonal(
        key: Key('markReviewed_${item.childId}'),
        onPressed: () => onMarkReviewed(item),
        child: Text(l.dashMarkReviewed),
      ),
      ReviewItemKind.unsynced => TextButton(
        key: Key('openProfile_${item.key}'),
        onPressed: () => context.go(DashRoutes.child(item.childId)),
        child: Text(l.dashOpenProfile),
      ),
    };
    return Container(
      key: Key('item_${item.key}'),
      margin: const EdgeInsets.only(bottom: BinaaSpacing.sm),
      padding: const EdgeInsets.all(BinaaSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.primary),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: InkWell(
              key: item.kind == ReviewItemKind.newHomeResults
                  ? Key('openResults_${item.childId}')
                  : null,
              // New home results open W07 (BK-072).
              onTap: item.kind == ReviewItemKind.newHomeResults
                  ? () => context.go(DashRoutes.results(item.childId))
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: BinaaSpacing.sm,
                    runSpacing: BinaaSpacing.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.childName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.ink,
                          fontWeight: BinaaFonts.bold,
                        ),
                      ),
                      StatusChip(kind, tone: tone),
                    ],
                  ),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          action,
        ],
      ),
    );
  }
}

class _ChildrenTable extends StatelessWidget {
  const _ChildrenTable({required this.children});

  final List<ChildMonitor> children;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final head = theme.textTheme.labelMedium?.copyWith(color: tokens.inkMuted);
    final now = DashboardScope.of(context).now();
    // Every column keeps some air before the next one (BK-150).
    Widget column(Widget child, {int flex = 2}) => Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: BinaaSpacing.sm),
        child: child,
      ),
    );
    Widget cell(String text, {Key? key}) => Text(
      text,
      key: key,
      style: theme.textTheme.bodyMedium?.copyWith(color: tokens.ink),
    );
    // The day and, under it, the time: a whole date is wider than the
    // column on a laptop.
    Widget moment(DateTime? at) => at == null
        ? cell(l.dashNever)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cell(formatDayShort(context, at, now)),
              Text(
                formatTime(context, at),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ],
          );
    return SectionCard(
      key: const Key('homeChildren'),
      title: l.dashHomeChildren,
      icon: Icons.child_care_outlined,
      child: children.isEmpty
          ? Text(l.dashChildrenEmpty, style: head)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    column(Text(l.dashColChild, style: head), flex: 3),
                    column(Text(l.dashColLastHome, style: head)),
                    column(Text(l.dashLastSyncLabel, style: head)),
                    column(Text(l.dashColThisWeek, style: head)),
                    column(Text(l.dashColReady, style: head)),
                  ],
                ),
                const Divider(),
                for (final c in children)
                  InkWell(
                    key: Key('homeChild_${c.childId}'),
                    onTap: () => context.go(DashRoutes.child(c.childId)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: BinaaSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          column(
                            flex: 3,
                            Row(
                              children: [
                                InitialsAvatar(c.childName, radius: 14),
                                const SizedBox(width: BinaaSpacing.sm),
                                Flexible(
                                  child: Text(
                                    c.childName,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: tokens.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          column(moment(c.lastHomeActivityAt)),
                          column(moment(c.lastSyncAt)),
                          column(
                            cell(
                              weekProgress(
                                l,
                                c.homeDoneThisWeek,
                                c.homePlannedThisWeek,
                              ),
                              key: Key('week_${c.childId}'),
                            ),
                          ),
                          column(
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: StatusChip(
                                '${c.readyItems}',
                                key: Key('ready_${c.childId}'),
                                tone: c.readyItems == 0
                                    ? ChipTone.neutral
                                    : ChipTone.attention,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _ReviewNoteDialog extends StatefulWidget {
  const _ReviewNoteDialog({required this.childName});

  final String childName;

  @override
  State<_ReviewNoteDialog> createState() => _ReviewNoteDialogState();
}

class _ReviewNoteDialogState extends State<_ReviewNoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('reviewNoteDialog'),
      title: Text(l.dashMarkReviewedTitle(widget.childName)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 400, maxWidth: 480),
        child: TextField(
          key: const Key('reviewNote'),
          controller: _note,
          maxLength: 1000,
          maxLines: 4,
          minLines: 2,
          decoration: InputDecoration(labelText: l.dashReviewNoteOptional),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('reviewSave'),
          onPressed: () => Navigator.pop(context, _note.text),
          child: Text(l.dashMarkReviewed),
        ),
      ],
    );
  }
}
