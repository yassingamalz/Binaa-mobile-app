import 'dart:math' as math;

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

/// Vertical navigation rail of the child screens (D68, style B "narrow at
/// the edge", BK-099): a white panel against the start edge of the screen,
/// full height, rounded only on its inner corners; six destinations (icon
/// above label, simple purple icons); the selected item is a filled purple
/// pill with a white icon and label. The logo is shown on tablets only
/// (D68).
///
/// D46: the rail is on the start side (RIGHT in Arabic, left in English).
/// The panel reaches under the start safe-area inset ([startInset]); its
/// items stay inside the safe area.
class ChildNavRail extends StatelessWidget {
  const ChildNavRail({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.width,
    required this.compact,
    this.startInset = 0,
    this.verticalInsets = EdgeInsets.zero,
  });

  final ChildDestination selected;
  final ValueChanged<ChildDestination> onSelected;

  /// Width of the items column (the panel is [startInset] wider).
  final double width;

  /// Phones (short side < 600): smaller items, no logo (D68).
  final bool compact;

  /// Safe-area inset on the start side: the panel covers it, the items
  /// start after it.
  final double startInset;

  /// Safe-area insets at the top and bottom, kept free of items.
  final EdgeInsets verticalInsets;

  static IconData _icon(ChildDestination d) => switch (d) {
    ChildDestination.home => Icons.home_rounded,
    ChildDestination.skills => Icons.sports_esports_rounded,
    ChildDestination.progress => Icons.bar_chart_rounded,
    ChildDestination.achievements => Icons.emoji_events_rounded,
    ChildDestination.rewards => Icons.business_center_rounded,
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
    final verticalPadding = compact ? BenaaSpacing.xs : BenaaSpacing.sm;
    final radius = Radius.circular(compact ? BenaaRadius.lg : BenaaRadius.xl);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
    final outline = BorderSide(
      color: tokens.outline,
      width: tokens.outlineWidth,
    );
    return Container(
      key: const Key('childNavRail'),
      width: width + startInset,
      height: double.infinity,
      padding: EdgeInsetsDirectional.only(
        start: startInset,
        top: verticalInsets.top,
        bottom: verticalInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        // Against the start edge: only the inner corners are rounded (D68).
        borderRadius: BorderRadiusDirectional.only(
          topEnd: radius,
          bottomEnd: radius,
        ).resolve(Directionality.of(context)),
        // Flutter draws rounded borders only when all sides are alike; the
        // side against the screen edge is not visible anyway.
        border: highContrast ? Border.fromBorderSide(outline) : null,
        boxShadow: tokens.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // BK-095: the six items always fit (no scrolling, nothing cut).
          // D68: the logo shows on tablets only, when there is room for it
          // and items of at least 64 dp; items share the rest, between 48
          // and 88 dp.
          const count = 6;
          const itemGap = 2 * BenaaSpacing.xxs;
          final available = constraints.maxHeight - 2 * verticalPadding;
          final logoHeight = compact ? 56.0 : (width * 0.86).clamp(72.0, 112.0);
          final showLogo =
              !compact &&
              available >=
                  logoHeight + BenaaSpacing.md + count * (64 + itemGap);
          final forItems =
              available - (showLogo ? logoHeight + BenaaSpacing.md : 0);
          final itemHeight = (forItems / count - itemGap).clamp(
            BenaaSizes.minTouchTarget,
            compact ? 64.0 : 88.0,
          );
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: math.max(0, available)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (showLogo) BenaaLogo(height: logoHeight),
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
    final standard = tokens.mode == BenaaThemeMode.standard;
    final foreground = selected ? tokens.onPrimary : tokens.primary;
    final labelStyle = textTheme.labelLarge?.copyWith(
      fontSize: compact
          ? BenaaTypeScale.childMinimum
          : BenaaTypeScale.titleMedium + BenaaSpacing.xxs,
      color: selected
          ? tokens.onPrimary
          : (standard ? tokens.primaryDark : tokens.ink),
      fontWeight: BenaaFonts.bold,
    );
    Widget iconWidget = Icon(
      icon,
      color: foreground,
      size: compact ? 24 : (height * 0.48).clamp(28.0, 44.0),
    );
    if (standard && !selected) {
      // Filled glyph with a soft top-light shading, as in the references.
      iconWidget = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(tokens.primary, tokens.surfaceCard, 0.32)!,
            tokens.primaryDark,
          ],
        ).createShader(bounds),
        child: iconWidget,
      );
    }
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
                      iconWidget,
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
