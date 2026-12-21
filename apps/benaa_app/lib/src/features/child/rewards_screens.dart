import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../choice/child_gender.dart';
import '../../common/illustrations.dart';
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
    final tokens = BenaaTokens.of(context);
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
                  fontWeight: BenaaFonts.extraBold,
                  color: tokens.mode == BenaaThemeMode.standard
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
/// child's stars, the stickers that unlock by themselves at a number of
/// stars (a milestone, never a price: no buy button, no balance that goes
/// down), and «صورتي»: the boy or girl picture and the frames reached.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final progress =
        ref.watch(childProgressProvider).value ?? const ChildProgress();
    final avatar = ref.watch(avatarChoiceProvider);
    final girlChoice = ref.watch(childGenderProvider) == ChildGender.girl;
    final character = avatar.character ?? (girlChoice ? 'girl' : 'boy');
    final standard = tokens.mode == BenaaThemeMode.standard;
    return KeyedSubtree(
      key: const Key('rewardsScreen'),
      child: ChildPage(
        title: l10n.navRewards,
        builder: (context, box, f) {
          final pillHeight = math.max(48 * f, BenaaSizes.minTouchTarget);
          final avatarRow = 64 * f;
          final gap = 10 * f;
          final rewards = ChildReward.values;
          final tile = math.max(
            0.0,
            math.min(
              (box.width - gap * (rewards.length - 1)) / rewards.length,
              box.height - pillHeight - avatarRow - 3 * gap,
            ),
          );
          return Column(
            children: [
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
                          fontWeight: BenaaFonts.extraBold,
                          color: standard ? tokens.primaryDark : tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: gap),
              Expanded(
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, r) in rewards.indexed) ...[
                        if (i > 0) SizedBox(width: gap),
                        SizedBox(
                          width: tile,
                          height: tile,
                          child: _RewardTile(
                            reward: r,
                            unlocked: r.unlockedBy(progress),
                            f: f,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(height: gap),
              SizedBox(
                height: avatarRow,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _AvatarRow(
                    progress: progress,
                    avatar: avatar,
                    character: character,
                    f: f,
                    onChanged: (choice) =>
                        ref.read(childPlanProvider.notifier).setAvatar(choice),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.reward,
    required this.unlocked,
    required this.f,
  });

  final ChildReward reward;
  final bool unlocked;
  final double f;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      key: Key('reward_${reward.name}'),
      label: unlocked
          ? l10n.childRewardYours
          : l10n.childRewardOpensAt(reward.stars),
      excludeSemantics: true,
      child: ChildCard(
        f: f,
        child: Column(
          children: [
            Expanded(
              child: LockedPicture(
                key: Key(
                  'reward_${reward.name}_${unlocked ? 'unlocked' : 'locked'}',
                ),
                locked: !unlocked,
                lockSize: 26 * f,
                child: ChildAssetPicture(reward.assetPath),
              ),
            ),
            SizedBox(height: 4 * f),
            // The milestone (reference C08_01): a star and a number; a
            // check once reached. No price, no buy action (D24).
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * f,
                  vertical: 2 * f,
                ),
                decoration: BoxDecoration(
                  color: tokens.star.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16 * f),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      unlocked
                          ? Icons.check_circle_rounded
                          : Icons.star_rounded,
                      size: 20 * f,
                      color: unlocked ? tokens.success : tokens.star,
                    ),
                    SizedBox(width: 4 * f),
                    Text(
                      '${reward.stars}',
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: f * 17,
                        fontWeight: BenaaFonts.extraBold,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «صورتي»: the two characters and the frames reached; a tap picks.
class _AvatarRow extends StatelessWidget {
  const _AvatarRow({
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
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final size = math.max(52 * f, BenaaSizes.minTouchTarget);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.childAvatarTitle,
          style: textTheme.titleLarge?.copyWith(
            fontSize: f * 20,
            fontWeight: BenaaFonts.extraBold,
            color: tokens.mode == BenaaThemeMode.standard
                ? tokens.primaryDark
                : tokens.ink,
          ),
        ),
        SizedBox(width: 12 * f),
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
        SizedBox(width: 12 * f),
        for (final frame in AvatarFrame.values)
          if (frame.unlockedBy(progress))
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4 * f),
              child: _Choice(
                key: Key('avatarFrame_${frame.name}'),
                label: l10n.childAvatarFrame(frame.name),
                selected: avatar.frame == frame,
                size: size * 0.8,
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
    final tokens = BenaaTokens.of(context);
    final target = math.max(size, BenaaSizes.minTouchTarget);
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
Color avatarFrameColor(BenaaTokens tokens, AvatarFrame frame) =>
    switch (frame) {
      AvatarFrame.lilac => Color.lerp(tokens.primary, tokens.surfaceCard, 0.6)!,
      AvatarFrame.orange => BenaaWorldColors.focus.accent,
      AvatarFrame.mint => BenaaWorldColors.feelings.accent,
      AvatarFrame.sky => BenaaWorldColors.sounds.accent,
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
    final tokens = BenaaTokens.of(context);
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
      child: BenaaIllustration(
        character == 'girl'
            ? BenaaIllustrations.girlAvatar
            : BenaaIllustrations.boyAvatar,
        circle: true,
      ),
    );
  }
}
