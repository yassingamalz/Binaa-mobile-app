/// P01: today with the child (BK-128; FR-PA-02): the home activities of
/// the plan that are still open, each with the one thing to do now. A game
/// opens child mode; an activity away from the screen gets "we did it".
/// Only done and not done, as the parent already sees in P02 (D26): no
/// answers, no times, no free play.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../common/secondary_button.dart';
import '../../data/local_results.dart' show clockProvider;
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import 'parent_activities_screen.dart' show TaskMarks;
import 'parent_feedback.dart';
import 'parent_ideas.dart' show WorldBadge;
import 'parent_models.dart';
import 'parent_providers.dart';
import 'parent_widgets.dart';

/// The assignments of [overview] to do on [today]: not done (or answered
/// "not today") today and still short of the times planned for the week.
List<HomeAssignment> openToday(ParentOverview overview, DateTime today) => [
  for (final a in overview.assignments)
    if (!overview.doneOn(a.id, today) &&
        overview.reportedOn(a.id, today) == null &&
        timesLeft(overview, a) > 0)
      a,
];

/// Times [a] is still planned this week.
int timesLeft(ParentOverview overview, HomeAssignment a) =>
    (a.frequencyPerWeek ?? 1) - overview.doneDays(a.id);

class ParentTodayCard extends ConsumerWidget {
  const ParentTodayCard({super.key, required this.child, required this.onPlay});

  final LinkedChild child;

  /// Opens this game for this child; null without consent.
  final ValueChanged<HomeAssignment>? onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(parentOverviewProvider(child.childRef)).value;
    if (overview == null || overview.assignments.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final today = dateOnly(ref.watch(clockProvider)());
    final open = openToday(overview, today);
    return AdultCard(
      key: const Key('parentToday'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.parentTodayTitle(child.displayName),
            style: text.titleLarge?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (open.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.sm),
              child: Row(
                key: const Key('parentTodayDone'),
                children: [
                  Icon(Icons.check_circle_rounded, color: tokens.success),
                  const SizedBox(width: BinaaSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.parentTodayDone,
                      style: text.bodyLarge?.copyWith(color: tokens.ink),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final a in open)
              _TodayRow(
                child: child,
                overview: overview,
                assignment: a,
                onPlay: onPlay,
              ),
          // BK-136 (D82): how the activities done today went, if the parent
          // wants to say it.
          for (final a in overview.assignments)
            if (canSayHowItWent(child, overview, a, today)) ...[
              const SizedBox(height: BinaaSpacing.md),
              Divider(height: 1, color: tokens.outline),
              const SizedBox(height: BinaaSpacing.md),
              AssignmentTitle(
                assignment: a,
                style: text.titleMedium?.copyWith(color: tokens.ink),
              ),
              HowItWent(child: child, overview: overview, assignment: a),
            ],
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({
    required this.child,
    required this.overview,
    required this.assignment,
    required this.onPlay,
  });

  final LinkedChild child;
  final ParentOverview overview;
  final HomeAssignment assignment;
  final ValueChanged<HomeAssignment>? onPlay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final world = worldOfDomain(assignment.domainCode);
    final game = assignment.kind == AssignmentKind.activity;
    return Padding(
      key: Key('parentToday_${assignment.id}'),
      padding: const EdgeInsets.only(top: BinaaSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (world != null) ...[
                WorldBadge(world: world),
                const SizedBox(width: BinaaSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AssignmentTitle(
                      assignment: assignment,
                      style: text.titleMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.parentTodayTimesLeft(
                        timesLeft(overview, assignment),
                      ),
                      style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (game && onPlay != null)
            Padding(
              padding: const EdgeInsets.only(top: BinaaSpacing.sm),
              child: SecondaryButton(
                key: Key('parentTodayPlay_${assignment.id}'),
                label: l10n.parentTodayPlay,
                centerLabel: true,
                onPressed: () => onPlay!(assignment),
              ),
            )
          else if (!game)
            TaskMarks(child: child, overview: overview, assignment: assignment),
        ],
      ),
    );
  }
}

/// The week at a glance: the days with at least one home activity done and
/// the skill worlds practised. Days are only marked, never counted as a
/// row of days (D23).
class ParentWeekGlance extends StatelessWidget {
  const ParentWeekGlance({super.key, required this.overview});

  final ParentOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final worlds = <SkillWorld>{
      for (final a in overview.assignments)
        if (overview.doneDays(a.id) > 0) ?worldOfDomain(a.domainCode),
    };
    final heading = text.titleSmall?.copyWith(
      color: tokens.ink,
      fontWeight: FontWeight.w700,
    );
    return Column(
      key: const Key('parentWeekGlance'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.parentWeekDays, style: heading),
        const SizedBox(height: BinaaSpacing.sm),
        ParentWeekMarks(overview: overview),
        if (worlds.isNotEmpty) ...[
          const SizedBox(height: BinaaSpacing.md),
          Text(l10n.parentWeekWorlds, style: heading),
          const SizedBox(height: BinaaSpacing.sm),
          Wrap(
            spacing: BinaaSpacing.md,
            runSpacing: BinaaSpacing.sm,
            children: [
              for (final w in worlds)
                Row(
                  key: Key('parentWeekWorld_${w.name}'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WorldBadge(world: w, size: 40),
                    const SizedBox(width: BinaaSpacing.sm),
                    Flexible(
                      child: Text(
                        w.title(l10n),
                        style: text.bodyLarge?.copyWith(color: tokens.ink),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}
