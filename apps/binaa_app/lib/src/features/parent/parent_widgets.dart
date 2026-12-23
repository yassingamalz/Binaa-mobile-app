/// Building blocks of the parent screens P01 – P04 (BK-075 – BK-077):
/// section titles, navigation tiles, the week's day marks, the loading and
/// error states, names of activities and skill worlds, and dates.
///
/// Design-system tokens only; layout follows the text direction. Plain,
/// calm words (low-literacy guardians): no score, no percentage, no
/// comparison (FR-PA-03, D23).
library;

import 'package:binaa_core_models/binaa_core_models.dart' show ContentLocale;
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../child/world_activities.dart' show activityCardTitle;
import '../../play/activity_catalog.dart' show activityProvider;
import '../../choice/child_gender.dart';
import '../child/known_child_gender.dart';
import '../common/adult_widgets.dart';
import 'parent_models.dart';

/// The picture of the pages about one child: a girl for a girl, a boy for a
/// boy (BK-147); the family while the app does not know.
AdultPicture childPictureOf(WidgetRef ref, String? childRef) =>
    switch (childRef == null
    ? null
    : ref.watch(childGenderNowProvider(childRef))) {
      ChildGender.girl => AdultPicture.girl,
      ChildGender.boy => AdultPicture.boy,
      null => AdultPicture.family,
    };

/// A heading inside a parent page.
class ParentSectionTitle extends StatelessWidget {
  const ParentSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(
          top: BinaaSpacing.sm,
          bottom: BinaaSpacing.sm,
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: tokens.ink, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// A big tile that opens a parent screen (P01).
class ParentNavTile extends StatelessWidget {
  const ParentNavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onTap;

  /// Tinted and outlined in the main colour (news).
  final bool highlighted;

  /// The same tile without hint and arrow, for two per line.
  Widget compact() => _CompactNavTile(key: key, tile: this);

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: Material(
        color: highlighted ? tokens.surfaceTint : tokens.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          side: BorderSide(
            color: highlighted ? tokens.primary : tokens.outline,
            width: tokens.outlineWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BinaaSizes.minTouchTarget + BinaaSpacing.md,
            ),
            child: Padding(
              padding: const EdgeInsets.all(BinaaSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: highlighted
                        ? tokens.surfaceCard
                        : tokens.surfaceTint,
                    child: Icon(icon, color: tokens.primaryDark),
                  ),
                  const SizedBox(width: BinaaSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleMedium?.copyWith(
                            color: tokens.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: BinaaSpacing.xs),
                        Text(
                          hint,
                          style: text.bodyMedium?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: tokens.inkMuted,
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

class _CompactNavTile extends StatelessWidget {
  const _CompactNavTile({super.key, required this.tile});

  final ParentNavTile tile;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Material(
      color: tokens.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BinaaRadius.lg),
        side: BorderSide(color: tokens.outline, width: tokens.outlineWidth),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(BinaaRadius.lg),
        onTap: tile.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BinaaSizes.minTouchTarget + BinaaSpacing.md,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BinaaSpacing.md,
              vertical: BinaaSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(tile.icon, color: tokens.primaryDark),
                const SizedBox(width: BinaaSpacing.sm),
                Expanded(
                  child: Text(
                    tile.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: tokens.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seven marks, one per day of the week, of one assignment or (without
/// [assignmentId]) of all of them together: a check for done, an empty ring
/// for not done (shape, not only colour, NFR-A11Y-13). Read out as
/// "Saturday: done".
class ParentWeekMarks extends StatelessWidget {
  const ParentWeekMarks({super.key, required this.overview, this.assignmentId});

  final ParentOverview overview;
  final String? assignmentId;

  bool _done(DateTime day) => switch (assignmentId) {
    final id? => overview.doneOn(id, day),
    null => overview.assignments.any((a) => overview.doneOn(a.id, day)),
  };

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    // Always seven in one line (UX U23): each day takes a seventh of the
    // width; a long name in large text shrinks instead of being cut.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 7 * _dayWidth),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final day in overview.days)
            Expanded(
              child: () {
                final done = _done(day);
                final name = weekdayName(context, day);
                return Semantics(
                  key: Key('parentDay_${assignmentId ?? 'all'}_${day.weekday}'),
                  label: done
                      ? l10n.parentDayDone(name)
                      : l10n.parentDayNotDone(name),
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BinaaSpacing.xxs,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 32),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done ? tokens.success : tokens.surface,
                                border: Border.all(
                                  color: done
                                      ? tokens.success
                                      : tokens.outlineStrong,
                                  width: tokens.outlineWidth,
                                ),
                              ),
                              child: done
                                  ? Icon(
                                      Icons.check_rounded,
                                      size: 20,
                                      color: tokens.onPrimary,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: BinaaSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            weekdayShort(context, day),
                            maxLines: 1,
                            style: text.labelSmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }(),
            ),
        ],
      ),
    );
  }

  /// Widest room of one day (tablets).
  static const double _dayWidth = 56;
}

/// "How to help", closed at first so lists stay short: a heading and a
/// text per part; a part without text is left out.
class HowToHelpTile extends StatelessWidget {
  const HowToHelpTile({super.key, required this.parts});

  final List<(String, String?)> parts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: tokens.surfaceCard),
      child: ExpansionTile(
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
          for (final (title, body) in parts)
            if (body != null)
              Padding(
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
                      body,
                      style: text.bodyLarge?.copyWith(color: tokens.ink),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Loading, error and empty states of a parent page.
class ParentLoading extends StatelessWidget {
  const ParentLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(BinaaSpacing.xl),
    child: Center(child: CircularProgressIndicator()),
  );
}

class ParentLoadError extends StatelessWidget {
  const ParentLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdultMessage(l10n.parentLoadError),
        AdultLink(
          key: const Key('parentRetry'),
          label: l10n.parentRetry,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// "Last updated" and, offline, "showing the copy on this phone".
class ParentFreshness extends StatelessWidget {
  const ParentFreshness({super.key, required this.overview});

  final ParentOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (overview.fromCache)
          AdultMessage(
            key: const Key('parentOfflineCached'),
            l10n.parentOfflineCached,
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
          child: Text(
            l10n.parentUpdatedAt(formatDateTime(overview.fetchedAt)),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tokens.inkMuted),
          ),
        ),
      ],
    );
  }
}

/// The skill world of a taxonomy domain code, or null.
SkillWorld? worldOfDomain(String? domainCode) {
  if (domainCode == null) return null;
  for (final w in SkillWorld.values) {
    if (w.domainCode == domainCode) return w;
  }
  // Taxonomy codes of docs/03 that the worlds group differently.
  return switch (domainCode) {
    'LAN' => SkillWorld.speech,
    'MEM' => SkillWorld.thinking,
    _ => null,
  };
}

/// The name of a home assignment: the game's title, or the off-screen task.
class AssignmentTitle extends ConsumerWidget {
  const AssignmentTitle({super.key, required this.assignment, this.style});

  final HomeAssignment assignment;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final String title;
    final task = assignment.taskText;
    final id = assignment.activityId;
    if (task != null) {
      title = task.resolve(code);
    } else if (id != null) {
      final activity = ref.watch(activityProvider(id)).value;
      title = activity == null
          ? l10n.activityNameDefault
          : activityCardTitle(
              activity,
              code == 'en' ? ContentLocale.en : ContentLocale.ar,
              l10n,
            );
    } else {
      title = l10n.activityNameDefault;
    }
    return Text(title, style: style);
  }
}

const List<String> _weekdayKeys = [
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
  'sun',
];

/// Long weekday name of [day] in the app language.
String weekdayName(BuildContext context, DateTime day) =>
    AppLocalizations.of(context).parentWeekday(_weekdayKeys[day.weekday - 1]);

/// Short weekday label under a day mark.
String weekdayShort(BuildContext context, DateTime day) =>
    AppLocalizations.of(context)
        .parentWeekdayShort(_weekdayKeys[day.weekday - 1]);

/// Day and month, Western digits in both languages (D43): `1/2`.
String formatDayMonth(DateTime d) => '${d.day}/${d.month}';

/// A date with the year: `1/2/2027`.
String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

/// Local date and time of a UTC instant: `1/2/2027 10:30`.
String formatDateTime(DateTime utc) {
  final local = utc.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${formatDate(local)} $hh:$mm';
}
