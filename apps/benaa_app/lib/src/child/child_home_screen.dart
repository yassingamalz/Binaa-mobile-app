import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../demo/demo_child_profile.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Child home (reference BK-032_03): greeting, journey stage, today's
/// training, journey statistics (no streak, D23) and the 9 skill worlds.
class ChildHomeScreen extends StatelessWidget {
  const ChildHomeScreen({
    super.key,
    required this.compact,
    this.profile = demoChildProfile,
  });

  /// Phone layout (short side < 600).
  final bool compact;
  final DemoChildProfile profile;

  @override
  Widget build(BuildContext context) {
    final padding = compact ? BenaaSpacing.md : BenaaSpacing.lg;
    final gap = compact ? BenaaSpacing.md : BenaaSpacing.lg;
    return LayoutBuilder(
      key: const Key('childHomeScreen'),
      builder: (context, constraints) {
        final width = constraints.maxWidth - 2 * padding;
        final sideBySide = width >= 560;
        final journey = _JourneyCard(profile: profile, compact: compact);
        final training = _TrainingCard(profile: profile, compact: compact);
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(profile: profile, compact: compact),
              SizedBox(height: gap),
              if (sideBySide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 4, child: journey),
                      SizedBox(width: gap),
                      Expanded(flex: 6, child: training),
                    ],
                  ),
                )
              else ...[
                training,
                SizedBox(height: gap),
                journey,
              ],
              SizedBox(height: gap),
              _SkillsSection(width: width, compact: compact),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.compact});

  final DemoChildProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        ChildAvatar(size: compact ? 48 : 72),
        const SizedBox(width: BenaaSpacing.md),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.childGreeting(profile.gender),
                      style:
                          (compact
                                  ? textTheme.headlineSmall
                                  : textTheme.headlineMedium)
                              ?.copyWith(color: BenaaColors.ink),
                    ),
                  ),
                  const SizedBox(width: BenaaSpacing.sm),
                  Icon(
                    Icons.waving_hand_rounded,
                    color: BenaaColors.star,
                    size: compact ? 24 : 32,
                  ),
                ],
              ),
              Text(
                l10n.childGreetingSubtitle(profile.gender),
                style: compact ? textTheme.bodyMedium : textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        const SizedBox(width: BenaaSpacing.md),
        Flexible(
          flex: 2,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: JourneyStageChip(profile: profile),
          ),
        ),
      ],
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.profile, required this.compact});

  final DemoChildProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('todayTrainingCard'),
      gradient: LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [BenaaColors.white, BenaaWorldColors.sounds.background],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.event_available_rounded,
                      color: BenaaColors.secondary,
                    ),
                    const SizedBox(width: BenaaSpacing.sm),
                    Flexible(
                      child: Text(
                        l10n.todayTrainingTitle,
                        style: textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BenaaSpacing.xs),
                Text(
                  l10n.todayTrainingBody(profile.todayActivityCount),
                  style: compact ? textTheme.bodyMedium : textTheme.bodyLarge,
                ),
                const SizedBox(height: BenaaSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GradientButton(
                    key: const Key('startTrainingButton'),
                    label: l10n.startNow,
                    icon: Icons.play_arrow_rounded,
                    height: compact
                        ? BenaaSizes.minTouchTarget
                        : BenaaSizes.buttonHeight,
                    onPressed: () => showComingSoon(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: BenaaSpacing.md),
          BenaaIllustration(
            BenaaIllustrations.boyCheer,
            width: compact ? 96 : 150,
          ),
        ],
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.profile, required this.compact});

  final DemoChildProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('myJourneyCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: BenaaColors.tertiary),
              const SizedBox(width: BenaaSpacing.sm),
              Flexible(
                child: Text(l10n.myJourneyTitle, style: textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: BenaaSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  icon: Icons.check_circle_rounded,
                  color: BenaaColors.success,
                  value: profile.activitiesCompleted,
                  label: l10n.statActivities(profile.activitiesCompleted),
                ),
              ),
              const SizedBox(width: BenaaSpacing.sm),
              Expanded(
                child: _Stat(
                  icon: Icons.star_rounded,
                  color: BenaaColors.star,
                  value: profile.stars,
                  label: l10n.statStars(profile.stars),
                ),
              ),
              const SizedBox(width: BenaaSpacing.sm),
              Expanded(
                child: _Stat(
                  icon: Icons.military_tech_rounded,
                  color: BenaaColors.tertiary,
                  value: profile.badges,
                  label: l10n.statBadges(profile.badges),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: BenaaSpacing.sm,
          horizontal: BenaaSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: BenaaColors.surfaceLavender,
          borderRadius: BorderRadius.circular(BenaaRadius.md),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            Text(
              formatChildNumber(value),
              style: textTheme.titleLarge?.copyWith(color: BenaaColors.ink),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: BenaaColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillsSection extends StatelessWidget {
  const _SkillsSection({required this.width, required this.compact});

  final double width;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    const gap = BenaaSpacing.md;
    final columns = width >= 560 ? 5 : 3;
    final tileWidth = (width - (columns - 1) * gap) / columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.sports_esports_rounded,
              color: BenaaColors.primary,
            ),
            const SizedBox(width: BenaaSpacing.sm),
            Flexible(
              child: Text(l10n.skillsWorldTitle, style: textTheme.titleLarge),
            ),
          ],
        ),
        Text(l10n.homeSkillsSubtitle, style: textTheme.bodyMedium),
        const SizedBox(height: BenaaSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final world in SkillWorld.values)
              SizedBox(
                width: tileWidth,
                child: _HomeWorldTile(world: world, compact: compact),
              ),
          ],
        ),
      ],
    );
  }
}

class _HomeWorldTile extends StatelessWidget {
  const _HomeWorldTile({required this.world, required this.compact});

  final SkillWorld world;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(BenaaRadius.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: BenaaShadows.soft,
      ),
      child: Material(
        color: world.colors.background,
        borderRadius: radius,
        child: InkWell(
          key: Key('homeWorld_${world.name}'),
          borderRadius: radius,
          onTap: () => showComingSoon(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BenaaSizes.childTouchTarget * 1.5,
            ),
            child: Padding(
              padding: const EdgeInsets.all(BenaaSpacing.sm),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BenaaIllustration(world.icon, width: compact ? 48 : 80),
                  const SizedBox(height: BenaaSpacing.xs),
                  Text(
                    world.title(l10n),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style:
                        (compact
                                ? Theme.of(context).textTheme.titleSmall
                                : Theme.of(context).textTheme.titleMedium)
                            ?.copyWith(fontWeight: FontWeight.w700),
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
