import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/benaa_logo.dart';

/// Destinations of the child navigation rail.
enum ChildDestination {
  home,
  skills,
  progress,
  achievements,
  rewards,
  settings,
}

/// Vertical navigation rail of the child screens. Placed first in a [Row],
/// so it sits on the start side: right in Arabic, left in English.
class ChildNavRail extends StatelessWidget {
  const ChildNavRail({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.compact,
  });

  final ChildDestination selected;
  final ValueChanged<ChildDestination> onSelected;

  /// Phones (short side < 600): narrower rail.
  final bool compact;

  static IconData _icon(ChildDestination d) => switch (d) {
    ChildDestination.home => Icons.home_rounded,
    ChildDestination.skills => Icons.sports_esports_rounded,
    ChildDestination.progress => Icons.bar_chart_rounded,
    ChildDestination.achievements => Icons.emoji_events_rounded,
    ChildDestination.rewards => Icons.redeem_rounded,
    ChildDestination.settings => Icons.settings_rounded,
  };

  static String _label(AppLocalizations l10n, ChildDestination d) =>
      switch (d) {
        ChildDestination.home => l10n.navHome,
        ChildDestination.skills => l10n.navSkills,
        ChildDestination.progress => l10n.navProgress,
        ChildDestination.achievements => l10n.navAchievements,
        ChildDestination.rewards => l10n.navRewards,
        ChildDestination.settings => l10n.navSettings,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final width = compact ? BenaaSizes.railWidthCompact : BenaaSizes.railWidth;
    return Container(
      key: const Key('childNavRail'),
      width: width,
      decoration: const BoxDecoration(
        color: BenaaColors.white,
        borderRadius: BorderRadiusDirectional.horizontal(
          end: Radius.circular(BenaaRadius.lg),
        ),
        boxShadow: BenaaShadows.soft,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showLogo = constraints.maxHeight >= 520;
          final itemHeight = compact ? BenaaSizes.minTouchTarget : 72.0;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: BenaaSpacing.sm),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 2 * BenaaSpacing.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (showLogo) BenaaLogo(size: width - 2 * BenaaSpacing.md),
                  for (final d in ChildDestination.values)
                    _RailItem(
                      key: Key('nav_${d.name}'),
                      icon: _icon(d),
                      label: _label(l10n, d),
                      selected: d == selected,
                      minHeight: itemHeight,
                      compact: compact,
                      adultOnly: d == ChildDestination.settings,
                      adultOnlyLabel: l10n.adultOnlyLabel,
                      onTap: () => onSelected(d),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.minHeight,
    required this.compact,
    required this.adultOnly,
    required this.adultOnlyLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final double minHeight;
  final bool compact;
  final bool adultOnly;
  final String adultOnlyLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? BenaaColors.white : BenaaColors.primaryDark;
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = (compact ? textTheme.labelSmall : textTheme.labelMedium)
        ?.copyWith(
          color: selected ? BenaaColors.white : BenaaColors.ink,
          fontWeight: FontWeight.w700,
        );
    Widget iconWidget = Icon(icon, color: foreground, size: compact ? 22 : 28);
    if (adultOnly) {
      // Small lock: settings are behind the adult gate (D11).
      iconWidget = Stack(
        clipBehavior: Clip.none,
        children: [
          iconWidget,
          PositionedDirectional(
            end: -6,
            bottom: -4,
            child: Icon(
              Icons.lock_rounded,
              size: 14,
              color: selected ? BenaaColors.white : BenaaColors.tertiary,
            ),
          ),
        ],
      );
    }
    return Semantics(
      selected: selected,
      button: true,
      hint: adultOnly ? adultOnlyLabel : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BenaaSpacing.sm,
          vertical: BenaaSpacing.xxs,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              gradient: selected ? BenaaGradients.primaryButton : null,
              borderRadius: BorderRadius.circular(BenaaRadius.md),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(BenaaRadius.md),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: minHeight,
                  minWidth: double.infinity,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: compact ? BenaaSpacing.xxs : BenaaSpacing.xs,
                    horizontal: BenaaSpacing.xxs,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      iconWidget,
                      if (!compact) const SizedBox(height: BenaaSpacing.xxs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, style: labelStyle, maxLines: 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
