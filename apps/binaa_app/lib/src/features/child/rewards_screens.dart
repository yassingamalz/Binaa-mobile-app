import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../choice/child_gender.dart';
import '../../common/illustrations.dart';
import '../../common/secondary_button.dart';
import 'child_data.dart';
import 'child_page.dart';
import 'child_progress.dart';

/// C07 – Achievements (BK-067, reference C07_01; FR-CM-14): the eight
/// badges in two rows; reached ones in colour, the others calm grey with a
/// small lock. Badges are for effort and milestones only, no day-in-a-row
/// badge, no percentage (D23).
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress =
        ref.watch(childProgressProvider).value ?? const ChildProgress();
    final earned = progress.badges;
    final g = childGenderArg(ref);
    return KeyedSubtree(
      key: const Key('achievementsScreen'),
      child: ChildPage(
        title: l10n.navAchievements,
        builder: (context, box, f) {
          const columns = 4;
          final gap = 12 * f;
          final side = math.max(
            0.0,
            math.min(
              (box.width - gap * (columns - 1)) / columns,
              (box.height - gap) / 2,
            ),
          );
          final badges = ChildBadge.values;
          Widget row(Iterable<ChildBadge> items) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, b) in items.indexed) ...[
                if (i > 0) SizedBox(width: gap),
                SizedBox.square(
                  dimension: side,
                  child: _BadgeTile(
                    badge: b,
                    earned: earned.contains(b),
                    f: f,
                    label: l10n.childBadgeName(b.name),
                    state: earned.contains(b)
                        ? l10n.childBadgeGot(g)
                        : l10n.childBadgeNotYet(g),
                  ),
                ),
              ],
            ],
          );
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                row(badges.take(columns)),
                SizedBox(height: gap),
                row(badges.skip(columns)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    required this.badge,
    required this.earned,
    required this.f,
    required this.label,
    required this.state,
  });

  final ChildBadge badge;
  final bool earned;
  final double f;
  final String label;
  final String state;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      key: Key('badge_${badge.name}'),
      label: '$label, $state',
      excludeSemantics: true,
      child: ChildCard(
        f: f,
        child: Column(
          children: [
            Expanded(
              child: LockedPicture(
                key: Key('badge_${badge.name}_${earned ? 'earned' : 'locked'}'),
                locked: !earned,
                lockSize: 30 * f,
                child: ChildAssetPicture(badge.assetPath),
              ),
            ),
            SizedBox(height: 4 * f),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: textTheme.titleMedium?.copyWith(
                  fontSize: f * 18,
                  fontWeight: BinaaFonts.extraBold,
                  color: tokens.mode == BinaaThemeMode.standard
                      ? tokens.primaryDark
                      : tokens.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// C08 – Rewards and avatar (BK-067, reference C08_01; FR-CM-15, D24): the
/// stickers that unlock by themselves at a number of stars (a milestone,
/// never a price: no buy button, no balance that goes down) as two rows of
/// large tiles, the next one marked with a bar that fills with the child's
/// stars (U19), and beside them the stars and «صورتي»: the boy or girl
/// picture and the frames reached.
///
/// The stickers come in pages of six (BK-133): the page of the next one
/// opens first, two arrows turn the pages. «حديقتي» opens the garden where
/// the child arranges them.
class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key, this.onOpenGarden});

  /// Opens the sticker garden; null hides its button.
  final VoidCallback? onOpenGarden;

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  /// Share of the width of the column with the stars and the avatar.
  static const double _sideShare = 0.3;

  /// The page the child turned to; null = the page of the next sticker.
  int? _page;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final progress =
        ref.watch(childProgressProvider).value ?? const ChildProgress();
    final avatar = ref.watch(avatarChoiceProvider);
    final girlChoice = ref.watch(childGenderProvider) == ChildGender.girl;
    final character = avatar.character ?? (girlChoice ? 'girl' : 'boy');
    final standard = tokens.mode == BinaaThemeMode.standard;
    return KeyedSubtree(
      key: const Key('rewardsScreen'),
      child: ChildPage(
        title: progress.nextReward == null
            ? l10n.childRewardsAllYours
            : l10n.navRewards,
        titleEndShare: _sideShare,
        action: widget.onOpenGarden == null
            ? null
            : (context, box, f) => Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: SizedBox(
                  width: math.min(190 * f, box.width * _sideShare),
                  child: SecondaryButton(
                    key: const Key('openStickers'),
                    label: l10n.stickersTitle,
                    icon: Icons.local_florist_rounded,
                    mirrorIconInRtl: false,
                    height: math.max(58 * f, BinaaSizes.childTouchTarget),
                    horizontalPadding: 8 * f,
                    centerLabel: true,
                    textStyle: textTheme.titleLarge?.copyWith(
                      fontSize: f * 18,
                      fontWeight: BinaaFonts.extraBold,
                    ),
                    iconSize: 26 * f,
                    onPressed: widget.onOpenGarden!,
                  ),
                ),
              ),
        // The tiles take the character's place: the child's own picture is
        // in the side column.
        showCharacter: false,
        builder: (context, box, f) {
          const columns = 3;
          final pillHeight = math.max(48 * f, BinaaSizes.minTouchTarget);
          final gap = 12 * f;
          const perPage = 2 * columns;
          final next = progress.nextReward;
          final pages = (ChildReward.values.length / perPage).ceil();
          final page =
              _page ?? (next == null ? pages - 1 : next.index ~/ perPage);
          final rewards = ChildReward.values.skip(page * perPage).take(perPage);
          final arrow = 48 * f;
          final arrows = math.max(arrow, BinaaSizes.childTouchTarget);
          final side = math.min(190 * f, box.width * _sideShare);
          final height = math.max(0.0, (box.height - gap) / 2);
          final width = math.max(
            0.0,
            math.min(
              (box.width - side - arrows - gap * (columns + 2)) / columns,
              height * 1.25,
            ),
          );
          Widget row(Iterable<ChildReward> items) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, r) in items.indexed) ...[
                if (i > 0) SizedBox(width: gap),
                SizedBox(
                  width: width,
                  height: math.min(height, width * 1.15),
                  child: _RewardTile(
                    reward: r,
                    unlocked: r.unlockedBy(progress),
                    fill: r == next ? progress.towardsNextReward : null,
                    // A narrow tile keeps its room for the bar.
                    starWithBar: width > 115 * f,
                    f: f,
                  ),
                ),
              ],
            ],
          );
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  row(rewards.take(columns)),
                  SizedBox(height: gap),
                  row(rewards.skip(columns)),
                ],
              ),
              SizedBox(width: gap),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RoundChildButton(
                    key: const Key('rewardsPrevious'),
                    icon: Icons.keyboard_arrow_up_rounded,
                    label: l10n.childRewardsPrevious,
                    size: arrow,
                    onTap: page == 0
                        ? null
                        : () => setState(() => _page = page - 1),
                  ),
                  SizedBox(height: gap),
                  // The page, as dots: nothing to read.
                  ExcludeSemantics(
                    child: Column(
                      children: [
                        for (var i = 0; i < pages; i++)
                          Container(
                            key: Key('rewardsDot_$i${i == page ? '_on' : ''}'),
                            width: 10 * f,
                            height: 10 * f,
                            margin: EdgeInsets.symmetric(vertical: 3 * f),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == page
                                  ? tokens.primary
                                  : tokens.primary.withValues(alpha: 0.25),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: gap),
                  RoundChildButton(
                    key: const Key('rewardsNext'),
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: l10n.childRewardsNext,
                    size: arrow,
                    onTap: page == pages - 1
                        ? null
                        : () => setState(() => _page = page + 1),
                  ),
                ],
              ),
              SizedBox(width: gap),
              SizedBox(
                width: side,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Air under the garden button (BK-149, C92).
                    if (widget.onOpenGarden != null) SizedBox(height: gap),
                    // Personal stars (FR-CM-13); Western digits (D43).
                    Semantics(
                      label: l10n.homeStarsLabel(progress.stars),
                      excludeSemantics: true,
                      child: Container(
                        key: const Key('rewardsStars'),
                        height: pillHeight,
                        padding: EdgeInsets.symmetric(horizontal: 22 * f),
                        decoration: BoxDecoration(
                          color: tokens.surfaceCard,
                          borderRadius: BorderRadius.circular(pillHeight / 2),
                          border: Border.all(
                            color: standard ? tokens.primary : tokens.outline,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: tokens.star,
                              size: 34 * f,
                            ),
                            SizedBox(width: 8 * f),
                            Text(
                              '${progress.stars}',
                              style: textTheme.headlineSmall?.copyWith(
                                fontSize: f * 26,
                                fontWeight: BinaaFonts.extraBold,
                                color: standard
                                    ? tokens.primaryDark
                                    : tokens.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: gap),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _AvatarPicker(
                          progress: progress,
                          avatar: avatar,
                          character: character,
                          f: f,
                          onChanged: (choice) => ref
                              .read(childPlanProvider.notifier)
                              .setAvatar(choice),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One reward: its picture, large and in its own colours (paler while it
/// is still ahead, no lock over it), and its milestone. The next reward
/// has a frame and a bar that fills with stars.
class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.reward,
    required this.unlocked,
    required this.f,
    this.fill,
    this.starWithBar = true,
  });

  final ChildReward reward;
  final bool unlocked;
  final double f;

  /// Share 0–1 of the way to this reward when it is the next one.
  final double? fill;

  /// Shows the star between the bar and the number of the next reward.
  final bool starWithBar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final next = fill != null;
    final milestone = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!next || starWithBar) ...[
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.star_rounded,
            size: 22 * f,
            color: unlocked ? tokens.success : tokens.star,
          ),
          SizedBox(width: 4 * f),
        ],
        // The milestone (reference C08_01). No price, no buy action (D24).
        Text(
          '${reward.stars}',
          style: textTheme.titleMedium?.copyWith(
            fontSize: f * 17,
            fontWeight: BinaaFonts.extraBold,
            color: tokens.ink,
          ),
        ),
      ],
    );
    return Semantics(
      key: Key('reward_${reward.name}'),
      label:
          '${l10n.stickerName(reward.name)}, '
          '${unlocked ? l10n.childRewardYours : l10n.childRewardOpensAt(reward.stars)}',
      excludeSemantics: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ChildCard(
            f: f,
            child: Column(
              children: [
                Expanded(
                  child: Opacity(
                    key: Key(
                      'reward_${reward.name}_'
                      '${unlocked ? 'unlocked' : 'locked'}',
                    ),
                    opacity: unlocked || next ? 1 : 0.5,
                    child: ChildAssetPicture(reward.assetPath),
                  ),
                ),
                SizedBox(height: 6 * f),
                SizedBox(
                  height: 26 * f,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (fill case final value?) ...[
                        Expanded(
                          child: StarBar(
                            key: const Key('nextRewardBar'),
                            value: value,
                            height: 18 * f,
                          ),
                        ),
                        SizedBox(width: 6 * f),
                      ],
                      Flexible(
                        flex: next ? 0 : 1,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: milestone,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (next)
            IgnorePointer(
              child: DecoratedBox(
                key: const Key('nextRewardFrame'),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24 * f),
                  border: Border.all(color: tokens.star, width: 4 * f),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A bar that fills with the child's stars from the start side.
class StarBar extends StatelessWidget {
  const StarBar({super.key, required this.value, required this.height});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final radius = BorderRadius.circular(height / 2);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: tokens.star.withValues(alpha: 0.18),
        borderRadius: radius,
        border: tokens.mode == BinaaThemeMode.highContrast
            ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
            : null,
      ),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: value.clamp(0.0, 1.0),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tokens.star, borderRadius: radius),
        ),
      ),
    );
  }
}

/// «صورتي»: the two characters and the frames reached; a tap picks.
class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.progress,
    required this.avatar,
    required this.character,
    required this.f,
    required this.onChanged,
  });

  final ChildProgress progress;
  final AvatarChoice avatar;
  final String character;
  final double f;
  final ValueChanged<AvatarChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final size = math.max(72 * f, BinaaSizes.minTouchTarget);
    final frames = [
      for (final frame in AvatarFrame.values)
        if (frame.unlockedBy(progress)) frame,
    ];
    Widget frameRow(Iterable<AvatarFrame> items) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final frame in items)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6 * f),
            child: _Choice(
              key: Key('avatarFrame_${frame.name}'),
              label: l10n.childAvatarFrame(frame.name),
              selected: avatar.frame == frame,
              size: 46 * f,
              onTap: () => onChanged(avatar.copyWith(frame: frame)),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: avatarFrameColor(tokens, frame),
                ),
              ),
            ),
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.childAvatarTitle,
          style: textTheme.titleLarge?.copyWith(
            fontSize: f * 20,
            fontWeight: BinaaFonts.extraBold,
            color: tokens.mode == BinaaThemeMode.standard
                ? tokens.primaryDark
                : tokens.ink,
          ),
        ),
        SizedBox(height: 4 * f),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in const ['boy', 'girl'])
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4 * f),
                child: _Choice(
                  key: Key('avatarCharacter_$c'),
                  label: l10n.childAvatarCharacter(c),
                  selected: character == c,
                  size: size,
                  onTap: () => onChanged(avatar.copyWith(character: c)),
                  child: AvatarCircle(
                    character: c,
                    frame: avatar.frame,
                    size: size,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 6 * f),
        frameRow(frames.take(3)),
        if (frames.length > 3) frameRow(frames.skip(3)),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.size,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final double size;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final target = math.max(size, BinaaSizes.minTouchTarget);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: target,
          child: Center(
            child: Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? tokens.primary
                      : tokens.primary.withValues(alpha: 0),
                  width: 3,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Colour of an avatar frame (token colours only).
Color avatarFrameColor(BinaaTokens tokens, AvatarFrame frame) =>
    switch (frame) {
      AvatarFrame.lilac => Color.lerp(tokens.primary, tokens.surfaceCard, 0.6)!,
      AvatarFrame.orange => BinaaWorldColors.focus.accent,
      AvatarFrame.mint => BinaaWorldColors.feelings.accent,
      AvatarFrame.sky => BinaaWorldColors.sounds.accent,
    };

/// The avatar picture of [character] inside its [frame] ring.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.character,
    required this.frame,
    required this.size,
  });

  final String character;
  final AvatarFrame frame;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(tokens.primary, tokens.surfaceCard, 0.86),
        border: Border.all(
          color: avatarFrameColor(tokens, frame),
          width: math.max(2, size * 0.06),
        ),
      ),
      child: BinaaIllustration(
        character == 'girl'
            ? BinaaIllustrations.girlAvatar
            : BinaaIllustrations.boyAvatar,
        circle: true,
      ),
    );
  }
}
