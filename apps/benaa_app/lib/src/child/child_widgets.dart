import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../common/progress_bar.dart';
import '../demo/demo_child_profile.dart';

/// Rounded card of the child screens. Colours, outline and shadow from
/// [BenaaTokens] (flat in low-stimulation mode, 2 dp black outline in high
/// contrast). [gradient] and [color] only apply in standard mode.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.padding = const EdgeInsets.all(BenaaSpacing.md),
    this.radius = BenaaRadius.lg,
    this.clip = false,
  });

  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Clip the content to the rounded shape (illustrations inside a card).
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final standard = tokens.mode == BenaaThemeMode.standard;
    var decoration = tokens.cardDecoration(radius: radius);
    if (standard) {
      decoration = decoration.copyWith(
        color: color ?? tokens.surfaceCard,
        gradient: gradient,
      );
    }
    return Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: decoration,
      child: child,
    );
  }
}

/// Round child avatar (AR-004 boy_avatar.png) in a lilac ring.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.size});

  /// Outer diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final ring = (size * 0.045).clamp(2.0, 6.0);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        shape: BoxShape.circle,
        border: Border.all(
          color: tokens.mode == BenaaThemeMode.highContrast
              ? tokens.outline
              : tokens.primary.withValues(alpha: 0.28),
          width: tokens.mode == BenaaThemeMode.highContrast
              ? tokens.outlineWidth
              : ring,
        ),
        boxShadow: tokens.cardShadow,
      ),
      child: ClipOval(
        child: ColoredBox(
          color: tokens.surface,
          child: BenaaIllustration(
            BenaaIllustrations.boyAvatar,
            width: size,
            height: size,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            semanticLabel: AppLocalizations.of(context).childAvatarLabel,
          ),
        ),
      ),
    );
  }
}

/// Journey stage text and progress bar (D23: "Level 2 – 65%" renamed as a
/// stage of the app journey; no percentage shown to the child).
class JourneyStageProgress extends StatelessWidget {
  const JourneyStageProgress({
    super.key,
    required this.profile,
    this.style,
    this.barHeight = 10,
    this.gap = BenaaSpacing.xs,
  });

  final DemoChildProfile profile;
  final TextStyle? style;
  final double barHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Shrinks instead of cutting the text (long English wording).
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            l10n.journeyStage(profile.journeyStage),
            key: const Key('journeyStageText'),
            style: style ?? Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
          ),
        ),
        SizedBox(height: gap),
        BenaaProgressBar(
          value: profile.stageProgress,
          height: barHeight,
          semanticsValue: l10n.journeyStageProgress(
            (profile.stageProgress * 100).round(),
          ),
        ),
      ],
    );
  }
}

/// White pill with the journey stage and a big star (child home header,
/// reference BK-032_03: star at the end side).
class JourneyStageChip extends StatelessWidget {
  const JourneyStageChip({super.key, required this.profile, this.scale = 1});

  final DemoChildProfile profile;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('journeyStageChip'),
      radius: 40 * scale,
      padding: EdgeInsetsDirectional.fromSTEB(
        28 * scale,
        12 * scale,
        16 * scale,
        12 * scale,
      ),
      child: Row(
        children: [
          Expanded(
            child: JourneyStageProgress(
              profile: profile,
              barHeight: (12 * scale).clamp(8, 14),
              gap: 8 * scale,
              style: textTheme.titleMedium?.copyWith(
                fontSize: (19 * scale).clamp(BenaaTypeScale.childMinimum, 24),
                fontWeight: BenaaFonts.bold,
                color: tokens.ink,
              ),
            ),
          ),
          SizedBox(width: 14 * scale),
          Icon(
            Icons.star_rounded,
            color: tokens.star,
            size: (60 * scale).clamp(30, 72),
          ),
        ],
      ),
    );
  }
}
