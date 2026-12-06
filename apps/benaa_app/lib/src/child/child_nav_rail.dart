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

/// Vertical navigation rail of the child screens (references BK-032_03 and
/// _05): white panel with rounded corners on the content side, the logo on
/// top and six destinations.
///
/// D34: the rail is on the LEFT in both languages, as in the references;
/// [ChildShell] places it. Labels still use the app language.
class ChildNavRail extends StatelessWidget {
  const ChildNavRail({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.width,
    required this.compact,
    this.padding = EdgeInsets.zero,
  });

  final ChildDestination selected;
  final ValueChanged<ChildDestination> onSelected;

  /// Width of the panel (without [padding]).
  final double width;

  /// Phones (short side < 600): smaller items, no logo when short.
  final bool compact;

  /// Safe-area padding applied inside the panel (status bar, notch).
  final EdgeInsets padding;

  static IconData _icon(ChildDestination d) => switch (d) {
    ChildDestination.home => Icons.home_rounded,
    ChildDestination.skills => Icons.sports_esports_rounded,
    ChildDestination.progress => Icons.bar_chart_rounded,
    ChildDestination.achievements => Icons.emoji_events_rounded,
    ChildDestination.rewards => Icons.work_rounded,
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
    final tokens = BenaaTokens.of(context);
    const radius = Radius.circular(BenaaRadius.xl);
    return Container(
      key: const Key('childNavRail'),
      width: width + padding.left,
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        // Rounded on the content side (the rail is always on the left).
        borderRadius: const BorderRadius.only(
          topRight: radius,
          bottomRight: radius,
        ),
        border: tokens.mode == BenaaThemeMode.highContrast
            ? Border(
                right: BorderSide(
                  color: tokens.outline,
                  width: tokens.outlineWidth,
                ),
              )
            : null,
        boxShadow: tokens.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemHeight = compact ? 56.0 : 88.0;
          final logoHeight = compact ? 64.0 : (width * 0.86).clamp(72, 112);
          final needed =
              ChildDestination.values.length * (itemHeight + BenaaSpacing.xs) +
              logoHeight +
              BenaaSpacing.lg;
          final showLogo = constraints.maxHeight >= needed;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: BenaaSpacing.sm),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 2 * BenaaSpacing.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (showLogo) BenaaLogo(height: logoHeight.toDouble()),
                  for (final d in ChildDestination.values)
                    _RailItem(
                      key: Key('nav_${d.name}'),
                      icon: _icon(d),
                      label: _label(l10n, d),
                      selected: d == selected,
                      height: itemHeight,
                      compact: compact,
                      hint: d == ChildDestination.settings
                          ? l10n.adultOnlyLabel
                          : null,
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
    required this.height,
    required this.compact,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final double height;
  final bool compact;

  /// Screen-reader hint (settings: grown-ups only, D11).
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final foreground = selected ? tokens.onPrimary : tokens.primary;
    final labelStyle = textTheme.labelLarge?.copyWith(
      fontSize: compact ? BenaaTypeScale.childMinimum : 17,
      color: selected ? tokens.onPrimary : tokens.ink,
      fontWeight: BenaaFonts.bold,
    );
    final radius = BorderRadius.circular(
      compact ? BenaaRadius.md : BenaaRadius.md + 4,
    );
    return Semantics(
      selected: selected,
      button: true,
      hint: hint,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? BenaaSpacing.xs : BenaaSpacing.sm + 2,
          vertical: BenaaSpacing.xxs,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: selected
                ? tokens.primaryButtonDecoration(radius: radius.topLeft.x)
                : BoxDecoration(borderRadius: radius),
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: BenaaSpacing.xs,
                    horizontal: BenaaSpacing.xxs,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: foreground, size: compact ? 24 : 40),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, style: labelStyle, maxLines: 1),
                        ),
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
