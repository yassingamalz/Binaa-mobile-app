import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../common/progress_bar.dart';
import '../demo/demo_child_profile.dart';

/// White rounded card with the soft shadow token.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.color = BenaaColors.white,
    this.gradient,
    this.padding = const EdgeInsets.all(BenaaSpacing.md),
    this.radius = BenaaRadius.lg,
  });

  final Widget child;
  final Color color;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: BenaaColors.outlineSoft),
        boxShadow: BenaaShadows.soft,
      ),
      child: child,
    );
  }
}

/// Round child avatar (AR-004 boy_avatar.png placeholder).
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BenaaSpacing.xs),
      decoration: const BoxDecoration(
        color: BenaaColors.surfaceLilac,
        shape: BoxShape.circle,
      ),
      child: BenaaIllustration(
        BenaaIllustrations.boyAvatar,
        width: size,
        height: size,
        circle: true,
        semanticLabel: AppLocalizations.of(context).childAvatarLabel,
      ),
    );
  }
}

/// Journey stage text and progress bar (D23: "Level 2 – 65%" renamed as a
/// stage of the app journey; no percentage shown to the child).
class JourneyStageProgress extends StatelessWidget {
  const JourneyStageProgress({super.key, required this.profile, this.style});

  final DemoChildProfile profile;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.journeyStage(profile.journeyStage),
          key: const Key('journeyStageText'),
          style: style ?? Theme.of(context).textTheme.titleSmall,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: BenaaSpacing.xs),
        BenaaProgressBar(
          value: profile.stageProgress,
          semanticsValue: l10n.journeyStageProgress(
            (profile.stageProgress * 100).round(),
          ),
        ),
      ],
    );
  }
}

/// Pill with a star and the journey stage (child home header).
class JourneyStageChip extends StatelessWidget {
  const JourneyStageChip({super.key, required this.profile});

  final DemoChildProfile profile;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      key: const Key('journeyStageChip'),
      radius: BenaaRadius.xl,
      padding: const EdgeInsets.symmetric(
        horizontal: BenaaSpacing.md,
        vertical: BenaaSpacing.sm,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.star_rounded,
            color: BenaaColors.star,
            size: BenaaSpacing.xl + BenaaSpacing.xs,
          ),
          const SizedBox(width: BenaaSpacing.sm),
          Expanded(child: JourneyStageProgress(profile: profile)),
        ],
      ),
    );
  }
}
