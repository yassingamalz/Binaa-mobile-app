import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/fading_edges.dart';
import '../../child/world_activities.dart';
import '../../child/world_activities_screen.dart' show ActivityCardPicture;
import '../../choice/child_gender.dart';
import '../../common/gradient_button.dart';
import 'child_data.dart';
import 'child_page.dart';

/// C03 – Today's activities (BK-063, reference C03_01; FR-CM-02,
/// FR-CM-18): the activities of the plan due today, in the specialist's
/// order, as big cards with a picture of the game, its name and «العب».
/// A finished one shows the green check instead of the button. When all
/// are done the list ends with «خلّصت!» and a way home; nothing starts by
/// itself (NFR-SAFE-04). No time, no streak, no score (D23). Works from
/// the cached plan without a connection; no sync text for the child.
class TodayActivitiesScreen extends ConsumerWidget {
  const TodayActivitiesScreen({
    super.key,
    required this.onOpen,
    required this.onHome,
  });

  /// Opens the activity details C04 of an item.
  final ValueChanged<TodayItem> onOpen;

  /// Back to C01.
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayActivitiesProvider);
    final done = ref.watch(playedTodayProvider).value ?? const <String>{};
    return KeyedSubtree(
      key: const Key('todayActivitiesScreen'),
      child: ChildPage(
        title: l10n.todayTrainingTitle,
        pose: ChildPose.point,
        builder: (context, box, f) => switch (today) {
          AsyncData(:final value) when value.isEmpty => _DoneOrEmpty(
            empty: true,
            f: f,
            onHome: onHome,
          ),
          AsyncData(:final value)
              when value.every((i) => done.contains(i.activityId)) =>
            _DoneOrEmpty(empty: false, f: f, onHome: onHome),
          AsyncData(:final value) => _Cards(
            items: value,
            done: done,
            box: box,
            f: f,
            onOpen: onOpen,
          ),
          AsyncError() => _DoneOrEmpty(empty: true, f: f, onHome: onHome),
          _ => Center(
            child: CircularProgressIndicator(
              key: const Key('todayLoading'),
              color: BinaaTokens.of(context).primary,
            ),
          ),
        },
      ),
    );
  }
}

class _Cards extends ConsumerWidget {
  const _Cards({
    required this.items,
    required this.done,
    required this.box,
    required this.f,
    required this.onOpen,
  });

  final List<TodayItem> items;
  final Set<String> done;
  final Size box;
  final double f;
  final ValueChanged<TodayItem> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gap = 14 * f;
    Widget card(TodayItem item, Size size) => SizedBox.fromSize(
      size: size,
      child: _TodayCard(
        item: item,
        done: done.contains(item.activityId),
        f: f,
        onOpen: () => onOpen(item),
      ),
    );
    // Up to three cards stand side by side, as in the reference.
    final three = math.max(0.0, math.min(220 * f, (box.width - gap * 2) / 3));
    final rowHeight = (box.height - gap) / 2;
    if (items.length > 3 && items.length <= 6 && rowHeight >= 170 * f) {
      // Tablets: the whole session in two rows, nothing to scroll.
      final size = Size(three, math.min(rowHeight, three * 1.05));
      return Center(
        child: Wrap(
          key: const Key('todayCards'),
          alignment: WrapAlignment.center,
          spacing: gap,
          runSpacing: gap,
          children: [for (final i in items) card(i, size)],
        ),
      );
    }
    // Phones: more cards scroll sideways; the next one shows its edge, so
    // the child sees that there is more.
    final width = items.length <= 3
        ? three
        : math.max(0.0, math.min(220 * f, (box.width - gap * 3) / 3.35));
    final height = math.max(
      0.0,
      math.min(box.height, width * (items.length > 3 ? 1.5 : 1.25)),
    );
    return Center(
      child: SizedBox(
        height: height,
        child: FadingEdges(
          child: ListView.separated(
            key: const Key('todayCards'),
            scrollDirection: Axis.horizontal,
            shrinkWrap: true,
            itemCount: items.length,
            separatorBuilder: (_, _) => SizedBox(width: gap),
            itemBuilder: (context, i) => card(items[i], Size(width, height)),
          ),
        ),
      ),
    );
  }
}

class _TodayCard extends ConsumerWidget {
  const _TodayCard({
    required this.item,
    required this.done,
    required this.f,
    required this.onOpen,
  });

  final TodayItem item;
  final bool done;
  final double f;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? ContentLocale.en
        : ContentLocale.ar;
    final addressee = ref.watch(childGenderProvider) == ChildGender.girl
        ? Addressee.girl
        : Addressee.boy;
    final title = activityCardTitle(
      item.activity,
      locale,
      l10n,
      addressee: addressee,
    );
    final id = item.activityId;
    final buttonHeight = math.max(46 * f, BinaaSizes.minTouchTarget);
    return Semantics(
      key: Key('todayCard_$id'),
      container: true,
      label: done ? '$title, ${l10n.skillWorldPlayedToday}' : title,
      child: ChildCard(
        f: f,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.all(6 * f),
                  child: ActivityCardPicture(activity: item.activity),
                ),
              ),
            ),
            SizedBox(
              height: 52 * f,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ExcludeSemantics(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: f * 21,
                      fontWeight: BinaaFonts.extraBold,
                      color: tokens.mode == BinaaThemeMode.standard
                          ? tokens.primaryDark
                          : tokens.ink,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 6 * f),
            if (done)
              // Played today (reference C03_01): a soft green bar with a
              // check; the card stays tappable to play again.
              GestureDetector(
                key: Key('todayDone_$id'),
                onTap: onOpen,
                child: Container(
                  height: buttonHeight,
                  decoration: BoxDecoration(
                    color: tokens.success.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(buttonHeight / 2),
                  ),
                  child: Center(
                    child: Container(
                      width: buttonHeight * 0.72,
                      height: buttonHeight * 0.72,
                      decoration: BoxDecoration(
                        color: tokens.success,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: tokens.onPrimary,
                        size: buttonHeight * 0.5,
                      ),
                    ),
                  ),
                ),
              )
            else
              GradientButton(
                key: Key('todayPlay_$id'),
                label: l10n.skillWorldPlay,
                centerLabel: true,
                height: buttonHeight,
                horizontalPadding: BinaaSpacing.sm * f,
                textStyle: textTheme.titleLarge?.copyWith(fontSize: f * 21),
                onPressed: onOpen,
              ),
          ],
        ),
      ),
    );
  }
}

/// End of the list: «خلّصت!» (all done) or the calm "nothing today", and
/// one button home. No new activity is offered (NFR-SAFE-04).
class _DoneOrEmpty extends ConsumerWidget {
  const _DoneOrEmpty({
    required this.empty,
    required this.f,
    required this.onHome,
  });

  final bool empty;
  final double f;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final g = childGenderArg(ref);
    return Center(
      child: ChildCard(
        f: f,
        padding: 24 * f,
        child: Column(
          key: Key(empty ? 'todayEmpty' : 'todayAllDone'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              empty ? Icons.wb_sunny_rounded : Icons.star_rounded,
              size: 64 * f,
              color: tokens.star,
            ),
            SizedBox(height: 8 * f),
            Text(
              empty ? l10n.childTodayEmpty(g) : l10n.childTodayDoneTitle(g),
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                fontSize: f * 26,
                fontWeight: BinaaFonts.extraBold,
                color: tokens.mode == BinaaThemeMode.standard
                    ? tokens.primaryDark
                    : tokens.ink,
              ),
            ),
            if (!empty) ...[
              SizedBox(height: 4 * f),
              Text(
                l10n.childTodayDoneBody(g),
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: f * 18,
                  color: tokens.ink,
                ),
              ),
            ],
            SizedBox(height: 16 * f),
            SizedBox(
              width: 200 * f,
              child: GradientButton(
                key: const Key('todayGoHome'),
                label: l10n.childTodayGoHome,
                icon: Icons.home_rounded,
                centerLabel: true,
                height: math.max(48 * f, BinaaSizes.minTouchTarget),
                textStyle: textTheme.titleLarge?.copyWith(fontSize: f * 20),
                onPressed: onHome,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
