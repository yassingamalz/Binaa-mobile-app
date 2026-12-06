import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import '../demo/demo_child_profile.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Skills world (reference BK-032_05): title, the 9 worlds in a 3 x 3 grid,
/// the child profile chip, the pointing mascot and a tip card.
class SkillsWorldScreen extends StatelessWidget {
  const SkillsWorldScreen({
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
    return LayoutBuilder(
      key: const Key('skillsWorldScreen'),
      builder: (context, constraints) {
        final width = constraints.maxWidth - 2 * padding;
        // Mascot and tip card in the header only when there is room
        // (tablets); phones show the tip under the grid and no mascot.
        final wide = width >= 900;
        final headerHeight = wide ? 104.0 : 72.0;
        final gridHeight =
            constraints.maxHeight - 2 * padding - headerHeight - padding;
        final tileMinHeight = ((gridHeight - 2 * BenaaSpacing.md) / 3).clamp(
          132.0,
          220.0,
        );
        final grid = _WorldGrid(tileMinHeight: tileMinHeight, compact: compact);
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(profile: profile, wide: wide, compact: compact),
              SizedBox(height: padding),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: grid),
                    const SizedBox(width: BenaaSpacing.md),
                    BenaaIllustration(
                      BenaaIllustrations.boyPoint,
                      width: (width * 0.2).clamp(160.0, 260.0),
                      // Drawn pointing to the right, towards the grid in
                      // the RTL layout of the reference; mirrored in LTR.
                      mirrorInLtr: true,
                    ),
                  ],
                )
              else ...[
                grid,
                SizedBox(height: padding),
                const _TipCard(),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.profile,
    required this.wide,
    required this.compact,
  });

  final DemoChildProfile profile;
  final bool wide;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final title = Column(
      crossAxisAlignment: wide
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          l10n.skillsWorldTitle,
          textAlign: wide ? TextAlign.center : TextAlign.start,
          style: (compact ? textTheme.headlineSmall : textTheme.displaySmall)
              ?.copyWith(color: BenaaColors.ink),
        ),
        Text(
          l10n.skillsWorldSubtitle,
          textAlign: wide ? TextAlign.center : TextAlign.start,
          style: compact ? textTheme.bodyMedium : textTheme.titleMedium,
        ),
      ],
    );
    final chip = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? 220 : 300),
      child: _ProfileChip(profile: profile, compact: compact),
    );
    if (!wide) {
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: BenaaSpacing.md),
          Flexible(child: chip),
        ],
      );
    }
    return Row(
      children: [
        const Expanded(flex: 3, child: _TipCard()),
        const SizedBox(width: BenaaSpacing.md),
        Expanded(flex: 4, child: title),
        const SizedBox(width: BenaaSpacing.md),
        Expanded(flex: 3, child: chip),
      ],
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({required this.profile, required this.compact});

  final DemoChildProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('childProfileChip'),
      radius: BenaaRadius.xl,
      padding: const EdgeInsets.all(BenaaSpacing.xs),
      child: Row(
        children: [
          ChildAvatar(size: compact ? 40 : 56),
          const SizedBox(width: BenaaSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: BenaaSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    profile.nameFor(languageCode),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  JourneyStageProgress(
                    profile: profile,
                    style: textTheme.bodySmall?.copyWith(
                      color: BenaaColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('skillsTipCard'),
      padding: const EdgeInsets.symmetric(
        horizontal: BenaaSpacing.md,
        vertical: BenaaSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: BenaaColors.surfaceLilac,
        borderRadius: BorderRadius.circular(BenaaRadius.lg),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: BenaaColors.star,
            size: BenaaSpacing.xl,
          ),
          const SizedBox(width: BenaaSpacing.sm),
          Expanded(
            child: Text(
              l10n.skillsTip,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldGrid extends StatelessWidget {
  const _WorldGrid({required this.tileMinHeight, required this.compact});

  final double tileMinHeight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const columns = 3;
    const gap = BenaaSpacing.md;
    final worlds = SkillWorld.values;
    return Column(
      children: [
        for (var row = 0; row < worlds.length / columns; row++) ...[
          if (row > 0) const SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < columns; col++) ...[
                if (col > 0) const SizedBox(width: gap),
                Expanded(
                  child: _WorldTile(
                    world: worlds[row * columns + col],
                    minHeight: tileMinHeight,
                    compact: compact,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _WorldTile extends StatelessWidget {
  const _WorldTile({
    required this.world,
    required this.minHeight,
    required this.compact,
  });

  final SkillWorld world;
  final double minHeight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(BenaaRadius.lg);
    final iconSize = (minHeight * 0.4).clamp(48.0, 96.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: BenaaShadows.soft,
      ),
      child: Material(
        color: world.colors.background,
        borderRadius: radius,
        child: InkWell(
          key: Key('world_${world.name}'),
          borderRadius: radius,
          onTap: () => showComingSoon(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.all(BenaaSpacing.sm),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BenaaIllustration(world.icon, width: iconSize),
                  const SizedBox(height: BenaaSpacing.xs),
                  Text(
                    world.title(l10n),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style:
                        (compact ? textTheme.titleMedium : textTheme.titleLarge)
                            ?.copyWith(
                              color: BenaaColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          world.description(l10n),
                          textAlign: TextAlign.center,
                          style: compact
                              ? textTheme.bodySmall
                              : textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: BenaaSpacing.xs),
                      // Arrow points forward: left in Arabic, right in
                      // English (chevron_right mirrors in RTL).
                      Container(
                        width: compact ? 28 : 36,
                        height: compact ? 28 : 36,
                        decoration: BoxDecoration(
                          color: world.colors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: BenaaColors.white,
                          size: compact ? 20 : 24,
                        ),
                      ),
                    ],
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
