import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../router.dart';
import '../scope.dart';
import '../tools/offscreen_catalog.dart' show bundledContent;
import '../widgets/common.dart';
import '../widgets/labels.dart';
import '../widgets/preview_player.dart';

/// W10 – content review and publish (BK-062; FR-AD-04, FR-LIB-07,
/// FR-LIB-08, docs/18 §2 – §4). Lists activity versions by status. A
/// specialist reviews (preview, checklist A – H, approve or request
/// changes with a comment); an admin publishes an approved version or
/// retires a published one. Versions with TTS audio or incomplete asset
/// notes show their blockers and cannot be approved or published. The
/// clinical sign-off stays a draft until D6 **[Assumption – pending D6]**.
class ContentReviewScreen extends StatefulWidget {
  const ContentReviewScreen({super.key});

  @override
  State<ContentReviewScreen> createState() => _ContentReviewScreenState();
}

class _ContentReviewScreenState extends State<ContentReviewScreen> {
  Future<List<ContentVersion>>? _versions;
  ReviewStatus? _status;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _versions ??= DashboardScope.of(context).backend.contentVersions();
  }

  void _reload() => setState(() {
    _versions = DashboardScope.of(context).backend.contentVersions();
  });

  Future<void> _open(ContentVersion v) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _ReviewDialog(version: v),
    );
    if (changed ?? false) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l.dashContentTitle,
          subtitle: l.dashContentSubtitle,
          actions: [
            // Activity builder (BK-092): its drafts come back here.
            FilledButton.tonalIcon(
              key: const Key('openBuilder'),
              icon: const Icon(Icons.construction_outlined),
              label: Text(l.dashBuilderTitle),
              onPressed: () => context.go(DashRoutes.builder),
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
              ChoiceChip(
                key: const Key('statusAll'),
                label: Text(l.dashAll),
                selected: _status == null,
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final s in ReviewStatus.values)
                ChoiceChip(
                  key: Key('status_${s.wire}'),
                  label: Text(reviewStatusLabel(l, s)),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
        ),
        Expanded(
          child: Loader<List<ContentVersion>>(
            future: _versions,
            onRetry: _reload,
            builder: (context, all) {
              final shown = [
                for (final v in all)
                  if (_status == null || v.status == _status) v,
              ];
              if (shown.isEmpty) {
                return EmptyState(
                  icon: Icons.inventory_2_outlined,
                  message: l.dashNoMatch,
                );
              }
              return ListView.separated(
                key: const Key('contentList'),
                padding: const EdgeInsets.fromLTRB(
                  BinaaSpacing.lg,
                  0,
                  BinaaSpacing.lg,
                  BinaaSpacing.lg,
                ),
                itemCount: shown.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: BinaaSpacing.sm),
                itemBuilder: (context, i) =>
                    _VersionRow(version: shown[i], onOpen: _open),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.version, required this.onOpen});

  final ContentVersion version;
  final ValueChanged<ContentVersion> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final a = version.activity;
    return Material(
      color: tokens.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.md)),
        side: BorderSide(color: tokens.outline),
      ),
      child: InkWell(
        key: Key('content_${a.key}'),
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.md)),
        onTap: () => onOpen(version),
        child: Padding(
          padding: const EdgeInsets.all(BinaaSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activityTitle(context, a.title, a.activityId),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: tokens.ink,
                        fontWeight: BinaaFonts.bold,
                      ),
                    ),
                    const SizedBox(height: BinaaSpacing.xxs),
                    Wrap(
                      spacing: BinaaSpacing.xs,
                      runSpacing: BinaaSpacing.xxs,
                      children: [
                        CodeChip(
                          '${a.activityId} v${a.version}',
                          tone: ChipTone.neutral,
                        ),
                        CodeChip(a.primarySkill),
                        for (final b in version.blockers)
                          StatusChip(
                            blockerLabel(l, b),
                            key: Key('blocker_${a.key}_${b.name}'),
                            tone: ChipTone.negative,
                            icon: Icons.block,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              StatusChip(
                reviewStatusLabel(l, version.status),
                key: Key('contentStatus_${a.key}'),
                tone: reviewStatusTone(version.status),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.version});

  final ContentVersion version;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final Map<ChecklistSection, ChecklistResult> _checklist = {};
  final _comment = TextEditingController();
  late Future<List<ContentReviewEntry>> _history;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = widget.version.activity;
    _history = DashboardScope.of(context).backend
        .contentHistory(a.activityId, a.version);
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _move(ReviewStatus to) async {
    final l = AppLocalizations.of(context);
    final backend = DashboardScope.of(context).backend;
    final a = widget.version.activity;
    if (to == ReviewStatus.published || to == ReviewStatus.retired) {
      final yes = await confirm(
        context,
        title: to == ReviewStatus.published ? l.dashPublish : l.dashRetire,
        body: to == ReviewStatus.published
            ? l.dashPublishBody
            : l.dashRetireBody,
        action: to == ReviewStatus.published ? l.dashPublish : l.dashRetire,
        destructive: to == ReviewStatus.retired,
      );
      if (!yes || !mounted) return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => backend.reviewContent(
        a.activityId,
        a.version,
        to,
        comment: _comment.text,
        checklist: _checklist,
      ),
      done: l.dashSaved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final user = DashboardScope.of(context).session.user;
    final v = widget.version;
    final a = v.activity;
    final title = activityTitle(context, a.title, a.activityId);
    final status = v.status;
    final blocked = v.blockers.isNotEmpty;
    final reviewer = user?.isSpecialist ?? false;
    final admin = user?.isAdmin ?? false;
    // The builder of an activity never approves it (docs/18 §2).
    final ownBuild = v.authorId != null && v.authorId == user?.userId;
    final canReview = reviewer && status == ReviewStatus.inReview && !ownBuild;
    final sections = [
      for (final s in ChecklistSection.values)
        if (s != ChecklistSection.h || a.aiGenerated) s,
    ];
    final checklistDone = sections.every(
      (s) => _checklist[s] != null && _checklist[s] != ChecklistResult.fail,
    );
    return AlertDialog(
      key: const Key('reviewDialog'),
      title: Text(l.dashReviewOf(title, '${a.version}')),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: BinaaSpacing.xs,
                runSpacing: BinaaSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(
                    reviewStatusLabel(l, status),
                    tone: reviewStatusTone(status),
                  ),
                  if (a.aiGenerated)
                    StatusChip(l.dashAiGenerated, icon: Icons.auto_awesome),
                  if (v.builderFiles != null)
                    StatusChip(
                      l.dashBuilderMade,
                      key: const Key('reviewBuilderChip'),
                      icon: Icons.construction_outlined,
                    ),
                  if (ownBuild && status == ReviewStatus.inReview)
                    StatusChip(
                      l.dashBuilderOwnNoApprove,
                      key: const Key('reviewOwnBuild'),
                      tone: ChipTone.attention,
                      icon: Icons.person_outline,
                    ),
                  if (v.approvedByName != null && v.approvedAt != null)
                    Text(
                      l.dashApprovedBy(
                        v.approvedByName!,
                        formatDay(context, v.approvedAt!),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  OutlinedButton.icon(
                    key: const Key('reviewPreview'),
                    icon: const Icon(Icons.play_circle_outline),
                    label: Text(l.dashPreview),
                    onPressed: () => showPreview(
                      context,
                      activityId: a.activityId,
                      title: title,
                      read: switch (v.builderFiles) {
                        final files? => (
                          p,
                        ) async => files[p] ?? await bundledContent(p),
                        null => null,
                      },
                    ),
                  ),
                ],
              ),
              if (blocked)
                Padding(
                  padding: const EdgeInsets.only(top: BinaaSpacing.sm),
                  child: Column(
                    key: const Key('blockers'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final b in v.blockers)
                        Text(
                          '• ${blockerLabel(l, b)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.error,
                          ),
                        ),
                    ],
                  ),
                ),
              if (canReview) ...[
                const SizedBox(height: BinaaSpacing.md),
                Text(l.dashChecklist, style: theme.textTheme.titleSmall),
                for (final s in sections)
                  Row(
                    key: Key('check_${s.name}'),
                    children: [
                      Expanded(child: Text(checklistLabel(l, s))),
                      SegmentedButton<ChecklistResult>(
                        emptySelectionAllowed: true,
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: ChecklistResult.pass,
                            label: Text(l.dashCheckPass),
                          ),
                          ButtonSegment(
                            value: ChecklistResult.fail,
                            label: Text(l.dashCheckFail),
                          ),
                          ButtonSegment(
                            value: ChecklistResult.notApplicable,
                            label: Text(l.dashCheckNa),
                          ),
                        ],
                        selected: {?_checklist[s]},
                        onSelectionChanged: (sel) => setState(() {
                          if (sel.isEmpty) {
                            _checklist.remove(s);
                          } else {
                            _checklist[s] = sel.first;
                          }
                        }),
                      ),
                    ],
                  ),
              ],
              if (canReview ||
                  (reviewer && status == ReviewStatus.approved)) ...[
                const SizedBox(height: BinaaSpacing.sm),
                TextField(
                  key: const Key('reviewComment'),
                  controller: _comment,
                  maxLength: 2000,
                  maxLines: 3,
                  minLines: 1,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.dashReviewComment),
                ),
              ],
              const SizedBox(height: BinaaSpacing.sm),
              Text(l.dashHistory, style: theme.textTheme.titleSmall),
              FutureBuilder<List<ContentReviewEntry>>(
                future: _history,
                builder: (context, snap) {
                  final rows = snap.data ?? const <ContentReviewEntry>[];
                  if (rows.isEmpty) {
                    return Text(
                      l.dashHistoryEmpty,
                      style: theme.textTheme.bodySmall,
                    );
                  }
                  return Column(
                    key: const Key('contentHistory'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final h in rows)
                        Text(
                          '${reviewStatusLabel(l, h.from)} → ${reviewStatusLabel(l, h.to)} · ${l.dashEntryBy(h.actorName, formatDayTime(context, h.at))}${h.comment == null || h.comment!.isEmpty ? '' : ' · ${h.comment}'}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashClose),
        ),
        if (reviewer &&
            (status == ReviewStatus.inReview ||
                status == ReviewStatus.approved))
          OutlinedButton(
            key: const Key('requestChanges'),
            onPressed: _busy || _comment.text.trim().isEmpty
                ? null
                : () => _move(ReviewStatus.changesRequested),
            child: Text(l.dashRequestChanges),
          ),
        if (canReview)
          FilledButton(
            key: const Key('approve'),
            onPressed: _busy || blocked || !checklistDone
                ? null
                : () => _move(ReviewStatus.approved),
            child: Text(l.dashApprove),
          ),
        if (admin && status == ReviewStatus.approved)
          FilledButton(
            key: const Key('publish'),
            onPressed: _busy || blocked
                ? null
                : () => _move(ReviewStatus.published),
            child: Text(l.dashPublish),
          ),
        if (admin && status == ReviewStatus.published)
          OutlinedButton(
            key: const Key('retire'),
            onPressed: _busy ? null : () => _move(ReviewStatus.retired),
            child: Text(l.dashRetire),
          ),
      ],
    );
  }
}
