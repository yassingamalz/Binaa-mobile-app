/// P03 – Progress / التقدم and P04 – Recommendations and notes /
/// التوصيات والملاحظات (BK-077; FR-PA-03, FR-PA-04, FR-PA-08, D26 option C).
///
/// P03: done / not done per home activity this week (automatic after sync)
/// and, only after the specialist released them, per-skill summaries and
/// goal progress in the specialist's parent-facing words. P04: released
/// recommendations and session notes. Never raw trial data, accuracy,
/// percentages, staff-only suggestions, private observations or free
/// practice (NFR-PRIV-13): the data does not contain them. A short
/// non-diagnostic notice is always shown (FR-RA-09).
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local_results.dart' show clockProvider;
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import 'parent_models.dart';
import 'parent_providers.dart';
import 'parent_widgets.dart';

/// P03.
class ParentProgressScreen extends ConsumerWidget {
  const ParentProgressScreen({super.key, required this.onBack, this.onExport});

  final VoidCallback onBack;

  /// Summary to keep or share (BK-088, FR-RP-03); no button when null.
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final child = ref.watch(parentChildProvider);
    final overview = child == null
        ? null
        : ref.watch(parentOverviewProvider(child.childRef));
    return AdultPage.twoColumns(
      key: const Key('parentProgressScreen'),
      title: l10n.parentProgressTitle,
      subtitle: child?.displayName,
      onBack: onBack,
      picture: childPictureOf(ref, child?.childRef),
      first: [
        if (child == null)
          AdultMessage(l10n.parentNoChildren)
        else
          ...switch (overview!) {
            AsyncData(:final value) => [
              ParentFreshness(overview: value),
              _WeekBrowser(child: child),
            ],
            AsyncError() => [
              ParentLoadError(
                onRetry: () =>
                    ref.invalidate(parentOverviewProvider(child.childRef)),
              ),
            ],
            _ => [const ParentLoading()],
          },
      ],
      second: [
        if (overview case AsyncData(:final value)) ...[
          ParentSectionTitle(l10n.parentSharedTitle),
          if (value.progressReleases.isEmpty)
            AdultMessage(
              key: const Key('parentSharedEmpty'),
              l10n.parentSharedEmpty,
            )
          else
            for (final r in value.progressReleases) ReleaseCard(item: r),
          const _NotDiagnosis(),
          if (onExport case final export? when value.releases.isNotEmpty)
            AdultLink(
              key: const Key('parentExportOpen'),
              label: l10n.parentExportAction,
              onPressed: export,
            ),
        ],
      ],
    );
  }
}

/// Done and not done per home activity, week by week (BK-128): this week
/// first, back up to [parentWeeksBack] weeks. Marks only: no totals over
/// weeks, no comparison between them.
class _WeekBrowser extends ConsumerStatefulWidget {
  const _WeekBrowser({required this.child});

  final LinkedChild child;

  @override
  ConsumerState<_WeekBrowser> createState() => _WeekBrowserState();
}

class _WeekBrowserState extends ConsumerState<_WeekBrowser> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final week = (childRef: widget.child.childRef, weeksBack: _back);
    final now = ref.watch(clockProvider)();
    final from = weekStart(DateTime(now.year, now.month, now.day - 7 * _back));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('parentWeekPrevious'),
              tooltip: l10n.parentWeekPrevious,
              onPressed: _back < parentWeeksBack
                  ? () => setState(() => _back++)
                  : null,
              icon: const Icon(Icons.arrow_back_rounded),
              color: tokens.primaryDark,
            ),
            Expanded(
              child: Column(
                children: [
                  if (_back == 0)
                    Text(
                      l10n.parentProgressWeek,
                      textAlign: TextAlign.center,
                      style: text.titleLarge?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  Text(
                    l10n.parentWeekRange(
                      formatDayMonth(from),
                      formatDayMonth(weekEnd(from)),
                    ),
                    key: const Key('parentWeekShown'),
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: tokens.inkMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('parentWeekNext'),
              tooltip: l10n.parentWeekNext,
              onPressed: _back > 0 ? () => setState(() => _back--) : null,
              icon: const Icon(Icons.arrow_forward_rounded),
              color: tokens.primaryDark,
            ),
          ],
        ),
        const SizedBox(height: BinaaSpacing.sm),
        ...switch (ref.watch(parentWeekProvider(week))) {
          AsyncData(:final value) when value.assignments.isEmpty => [
            AdultMessage(l10n.parentNoActivities),
          ],
          AsyncData(:final value) => [
            for (final a in value.assignments)
              AdultCard(
                key: Key('parentProgressWeek_${a.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AssignmentTitle(
                      assignment: a,
                      style: text.titleMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // "This week" words only for this week.
                    if (_back == 0)
                      Text(
                        l10n.parentDoneThisWeek(value.doneDays(a.id)),
                        style: text.bodyLarge?.copyWith(color: tokens.ink),
                      ),
                    const SizedBox(height: BinaaSpacing.sm),
                    ParentWeekMarks(overview: value, assignmentId: a.id),
                  ],
                ),
              ),
          ],
          AsyncError() => [
            ParentLoadError(
              onRetry: () => ref.invalidate(parentWeekProvider(week)),
            ),
          ],
          _ => [const ParentLoading()],
        },
      ],
    );
  }
}

/// P04.
class ParentNotesScreen extends ConsumerWidget {
  const ParentNotesScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final child = ref.watch(parentChildProvider);
    return AdultPage(
      key: const Key('parentNotesScreen'),
      title: l10n.parentNotesTitle,
      subtitle: child?.displayName,
      onBack: onBack,
      picture: childPictureOf(ref, child?.childRef),
      children: [
        if (child == null)
          AdultMessage(l10n.parentNoChildren)
        else
          ...switch (ref.watch(parentOverviewProvider(child.childRef))) {
            AsyncData(:final value) => [
              ParentFreshness(overview: value),
              if (value.noteReleases.isEmpty)
                AdultMessage(
                  key: const Key('parentNotesEmpty'),
                  l10n.parentNotesEmpty,
                )
              else
                for (final r in value.noteReleases) ReleaseCard(item: r),
              const _NotDiagnosis(),
            ],
            AsyncError() => [
              ParentLoadError(
                onRetry: () =>
                    ref.invalidate(parentOverviewProvider(child.childRef)),
              ),
            ],
            _ => [const ParentLoading()],
          },
      ],
    );
  }
}

/// One released item: kind, skill world, the specialist's words, period
/// and date of release.
class ReleaseCard extends StatelessWidget {
  const ReleaseCard({super.key, required this.item});

  final ReleasedItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final code = Localizations.localeOf(context).languageCode;
    final world = worldOfDomain(item.domainCode);
    final kind = switch (item.kind) {
      ReleaseKind.skillSummary => l10n.parentKindSkill,
      ReleaseKind.goalProgress => l10n.parentKindGoal,
      ReleaseKind.recommendation => l10n.parentKindRecommendation,
      ReleaseKind.observation => l10n.parentKindObservation,
    };
    final icon = switch (item.kind) {
      ReleaseKind.skillSummary => Icons.insights_rounded,
      ReleaseKind.goalProgress => Icons.flag_outlined,
      ReleaseKind.recommendation => Icons.lightbulb_outline_rounded,
      ReleaseKind.observation => Icons.chat_bubble_outline_rounded,
    };
    final from = item.periodFrom;
    final to = item.periodTo;
    return AdultCard(
      key: Key('parentRelease_${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: tokens.primaryDark, size: BinaaSizes.icon),
              const SizedBox(width: BinaaSpacing.sm),
              Expanded(
                child: Text(
                  [kind, if (world != null) world.title(l10n)].join(' · '),
                  style: text.labelLarge?.copyWith(color: tokens.primaryDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: BinaaSpacing.sm),
          Text(
            item.text.resolve(code),
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          if (from != null && to != null)
            Text(
              l10n.parentPeriod(formatDate(from), formatDate(to)),
              style: text.bodySmall?.copyWith(color: tokens.inkMuted),
            ),
          Text(
            l10n.parentSharedOn(formatDate(item.releasedAt.toLocal())),
            style: text.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _NotDiagnosis extends StatelessWidget {
  const _NotDiagnosis();

  @override
  Widget build(BuildContext context) => AdultMessage(
    key: const Key('parentNotDiagnosis'),
    AppLocalizations.of(context).parentNotDiagnosis,
  );
}
