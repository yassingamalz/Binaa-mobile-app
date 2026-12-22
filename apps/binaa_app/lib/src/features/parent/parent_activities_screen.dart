/// P02 – Home activities and weekly plan / أنشطة المنزل والخطة الأسبوعية
/// (BK-076; FR-PA-02, FR-AS-06 parent side, FR-PA-07, FR-PA-09).
///
/// This week's home assignments of the chosen child: how often, how many
/// times done, and "how to help" (what it practises, how you can help, how
/// long, if the child gets upset). Off-screen tasks get "we did it today"
/// / "not today". General "how to help at home" tips per domain follow
/// the list (BK-090, FR-PA-10). "Start child mode" opens C01 for this
/// child. Nothing here changes the plan, the assignments or the
/// difficulty (FR-PA-09).
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../common/secondary_button.dart';
import '../../data/local_results.dart' show clockProvider;
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import 'parent_general_guidance.dart';
import 'parent_models.dart';
import 'parent_providers.dart';
import 'parent_widgets.dart';

class ParentActivitiesScreen extends ConsumerWidget {
  const ParentActivitiesScreen({
    super.key,
    required this.onBack,
    required this.onStartChildMode,
  });

  final VoidCallback onBack;

  /// Child mode for [LinkedChild] (C01 through the boy / girl choice).
  final ValueChanged<LinkedChild> onStartChildMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final child = ref.watch(parentChildProvider);
    if (child == null) {
      return AdultPage(
        title: l10n.parentActivitiesTitle,
        onBack: onBack,
        picture: AdultPicture.boy,
        children: [AdultMessage(l10n.parentNoChildren)],
      );
    }
    final overview = ref.watch(parentOverviewProvider(child.childRef));
    return AdultPage.twoColumns(
      key: const Key('parentActivitiesScreen'),
      title: l10n.parentActivitiesTitle,
      subtitle: '${child.displayName} · ${l10n.parentActivitiesSubtitle}',
      onBack: onBack,
      picture: AdultPicture.boy,
      first: [
        ...switch (overview) {
          AsyncData(:final value) => [
            ParentFreshness(overview: value),
            if (value.assignments.isEmpty)
              AdultMessage(l10n.parentNoActivities)
            else
              for (final a in value.assignments)
                _AssignmentCard(child: child, overview: value, assignment: a),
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
        // General how-to-help tips per domain (BK-090, FR-PA-10).
        if (overview case AsyncData(:final value))
          GeneralGuidanceSection(
            skillIds: [for (final a in value.assignments) a.skillId],
          ),
        AdultMessage(l10n.parentPlanReadOnly),
        if (child.consentGiven != false) ...[
          Text(
            l10n.parentStartChildModeHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: BinaaTokens.of(context).inkMuted),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          GradientButton(
            key: const Key('parentStartChildMode'),
            label: l10n.parentStartChildMode,
            icon: Icons.play_arrow_rounded,
            centerLabel: true,
            onPressed: () => onStartChildMode(child),
          ),
        ] else
          AdultMessage(l10n.parentNeedsConsent(child.displayName)),
      ],
    );
  }
}

class _AssignmentCard extends ConsumerWidget {
  const _AssignmentCard({
    required this.child,
    required this.overview,
    required this.assignment,
  });

  final LinkedChild child;
  final ParentOverview overview;
  final HomeAssignment assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final world = worldOfDomain(assignment.domainCode);
    final frequency = assignment.frequencyPerWeek;
    final offscreen = assignment.kind == AssignmentKind.offscreenTask;
    return AdultCard(
      key: Key('parentAssignment_${assignment.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offscreen || world != null)
            Text(
              [
                if (offscreen) l10n.parentOffscreenTask,
                if (world != null) world.title(l10n),
              ].join(' · '),
              style: text.labelLarge?.copyWith(color: tokens.primaryDark),
            ),
          const SizedBox(height: BinaaSpacing.xs),
          AssignmentTitle(
            assignment: assignment,
            style: text.titleMedium?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          if (frequency != null)
            Text(
              l10n.parentFrequency(frequency),
              style: text.bodyLarge?.copyWith(color: tokens.ink),
            ),
          Text(
            l10n.parentDoneThisWeek(overview.doneDays(assignment.id)),
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          ParentWeekMarks(overview: overview, assignmentId: assignment.id),
          if (offscreen)
            _TaskMarks(
              child: child,
              overview: overview,
              assignment: assignment,
            ),
          if (assignment.guidance case final guidance?)
            _Guidance(assignment: assignment, guidance: guidance),
        ],
      ),
    );
  }
}

/// "How to help" (FR-AS-06), closed at first so the list stays short.
class _Guidance extends StatelessWidget {
  const _Guidance({required this.assignment, required this.guidance});

  final HomeAssignment assignment;
  final ParentGuidance guidance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final code = Localizations.localeOf(context).languageCode;
    Widget part(String title, LocalizedText? body) => body == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: BinaaSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  body.resolve(code),
                  style: text.bodyLarge?.copyWith(color: tokens.ink),
                ),
              ],
            ),
          );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: tokens.surfaceCard),
      child: ExpansionTile(
        key: Key('parentGuidance_${assignment.id}'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        leading: Icon(
          Icons.lightbulb_outline_rounded,
          color: tokens.primaryDark,
        ),
        title: Text(
          l10n.parentHowToHelp,
          style: text.titleMedium?.copyWith(color: tokens.primaryDark),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          part(l10n.parentGuidanceTrains, guidance.whatItTrains),
          part(l10n.parentGuidanceHelp, guidance.howToHelp),
          part(l10n.parentGuidanceDuration, guidance.howLong),
          part(l10n.parentGuidanceFrustrated, guidance.ifFrustrated),
        ],
      ),
    );
  }
}

/// "We did it today" / "Not today" for an off-screen task (FR-PA-07).
class _TaskMarks extends ConsumerStatefulWidget {
  const _TaskMarks({
    required this.child,
    required this.overview,
    required this.assignment,
  });

  final LinkedChild child;
  final ParentOverview overview;
  final HomeAssignment assignment;

  @override
  ConsumerState<_TaskMarks> createState() => _TaskMarksState();
}

class _TaskMarksState extends ConsumerState<_TaskMarks> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _mark(bool done) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(parentRepositoryProvider)
          .reportTask(
            childRef: widget.child.childRef,
            assignmentId: widget.assignment.id,
            day: dateOnly(ref.read(clockProvider)()),
            done: done,
          );
      ref.invalidate(parentOverviewProvider(widget.child.childRef));
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = dateOnly(ref.watch(clockProvider)());
    final o = widget.overview;
    if (today.isBefore(o.from) || today.isAfter(o.to)) {
      return const SizedBox.shrink();
    }
    final marked = o.reportedOn(widget.assignment.id, today);
    return Padding(
      padding: const EdgeInsets.only(top: BinaaSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (marked != null)
            AdultMessage(
              key: Key('parentTaskMarked_${widget.assignment.id}'),
              marked ? l10n.parentTaskDoneMarked : l10n.parentTaskNotDoneMarked,
            ),
          if (_failed) AdultMessage(l10n.parentLoadError, error: true),
          if (_busy)
            const ParentLoading()
          else if (marked == null) ...[
            GradientButton(
              key: Key('parentTaskDone_${widget.assignment.id}'),
              label: l10n.parentTaskDoneToday,
              icon: Icons.check_rounded,
              centerLabel: true,
              onPressed: () => _mark(true),
            ),
            const SizedBox(height: BinaaSpacing.sm),
            SecondaryButton(
              key: Key('parentTaskNotToday_${widget.assignment.id}'),
              label: l10n.parentTaskNotToday,
              centerLabel: true,
              onPressed: () => _mark(false),
            ),
          ],
        ],
      ),
    );
  }
}
