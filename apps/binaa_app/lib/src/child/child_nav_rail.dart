import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/binaa_logo.dart';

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

  /// Icon of [d]; null = drawn here (gift and rising bars of the
  /// references: Material has no filled gift and only thin bars).
  static IconData? _icon(ChildDestination d) => switch (d) {
    ChildDestination.home => Icons.home_rounded,
    // Shapes of the references (D69): grid for skills, rising bars for
    // progress, gift for rewards.
    ChildDestination.skills => Icons.grid_view_rounded,
    ChildDestination.progress => null,
    ChildDestination.achievements => Icons.emoji_events_rounded,
    ChildDestination.rewards => null,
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
    final tokens = BinaaTokens.of(context);
    final verticalPadding = compact ? BinaaSpacing.xs : BinaaSpacing.sm;
    final radius = Radius.circular(compact ? BinaaRadius.lg : BinaaRadius.xl);
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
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
          const itemGap = 2 * BinaaSpacing.xxs;
          final available = constraints.maxHeight - 2 * verticalPadding;
          final logoHeight = compact ? 56.0 : (width * 0.86).clamp(72.0, 112.0);
          final showLogo =
              !compact &&
              available >=
                  logoHeight + BinaaSpacing.md + count * (64 + itemGap);
          final forItems =
              available - (showLogo ? logoHeight + BinaaSpacing.md : 0);
          final itemHeight = (forItems / count - itemGap).clamp(
            BinaaSizes.minTouchTarget,
            compact ? 64.0 : 100.0,
          );
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: math.max(0, available)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (showLogo) BinaaLogo(height: logoHeight),
                  for (final d in ChildDestination.values)
                    _RailItem(
                      key: Key('nav_${d.name}'),
                      icon: _icon(d),
                      progress: d == ChildDestination.progress,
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
    this.progress = false,
    required this.label,
    required this.selected,
    required this.height,
    required this.compact,
    required this.hint,
    required this.onTap,
  });

  final IconData? icon;

  /// Draw the rising bars (progress) when [icon] is null.
  final bool progress;
  final String label;
  final bool selected;
  final double height;
  final bool compact;

  /// Screen-reader hint (settings: grown-ups only, D11).
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final standard = tokens.mode == BinaaThemeMode.standard;
    final foreground = selected ? tokens.onPrimary : tokens.primary;
    // D69: icons and labels as large as in the references; D61 sizes (393-dp
    // phone, x1.5 on tablets). The label shrinks if the item is too short.
    final f = BinaaFixedSizes.factor(MediaQuery.sizeOf(context));
    final labelFont =
        (compact
            ? BinaaChildTypeScale.railLabelPhone
            : BinaaChildTypeScale.railLabelTablet) *
        f;
    final iconSize = math.min(BinaaChildSizes.railIcon * f, height * 0.55);
    final labelStyle = textTheme.labelLarge?.copyWith(
      fontSize: labelFont,
      color: selected
          ? tokens.onPrimary
          : (standard ? tokens.primaryDark : tokens.ink),
      fontWeight: BinaaFonts.extraBold,
    );
    Widget iconWidget = switch (icon) {
      final IconData data => Icon(data, color: foreground, size: iconSize),
      null when progress => BarsIcon(color: foreground, size: iconSize),
      null => GiftIcon(color: foreground, size: iconSize),
    };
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
      compact ? BinaaRadius.md : BinaaRadius.md + 4,
    );
    return Semantics(
      selected: selected,
      button: true,
      hint: hint,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? BinaaSpacing.xs : BinaaSpacing.sm + 2,
          vertical: BinaaSpacing.xxs,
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
                  padding: EdgeInsets.symmetric(
                    vertical: compact ? BinaaSpacing.xxs : BinaaSpacing.xs,
                    horizontal: BinaaSpacing.xxs,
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

/// Filled gift box (lid, box, ribbon and bow), the rewards icon of the
/// references (D69). Ribbon and lid edge are gaps, as in Material glyphs.
class GiftIcon extends StatelessWidget {
  const GiftIcon({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GiftPainter(color)),
    );
  }
}

class _GiftPainter extends CustomPainter {
  _GiftPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()..color = color;
    final gap = s * 0.05;
    final ribbon = s * 0.12;
    final cx = s / 2;
    Radius r(double v) => Radius.circular(s * v);
    // Bow: two loops above the lid.
    final loop = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075;
    canvas.drawOval(
      Rect.fromLTRB(cx - s * 0.27, s * 0.08, cx - s * 0.02, s * 0.27),
      loop,
    );
    canvas.drawOval(
      Rect.fromLTRB(cx + s * 0.02, s * 0.08, cx + s * 0.27, s * 0.27),
      loop,
    );
    // Lid and box, each in two halves around the ribbon.
    for (final (top, bottom, inset, radius) in [
      (s * 0.27, s * 0.44, s * 0.08, 0.06),
      (s * 0.44 + gap, s * 0.92, s * 0.14, 0.08),
    ]) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          inset,
          top,
          cx - ribbon / 2 - gap,
          bottom,
          topLeft: r(radius),
          bottomLeft: r(radius),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          cx + ribbon / 2 + gap,
          top,
          s - inset,
          bottom,
          topRight: r(radius),
          bottomRight: r(radius),
        ),
        paint,
      );
    }
    // Ribbon down the middle.
    canvas.drawRect(
      Rect.fromLTRB(cx - ribbon / 2, s * 0.25, cx + ribbon / 2, s * 0.92),
      paint,
    );
  }

  @override
  bool shouldRepaint(_GiftPainter old) => old.color != color;
}

/// Three thick rising bars, the progress icon of the references (D69).
class BarsIcon extends StatelessWidget {
  const BarsIcon({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BarsPainter(color)),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()..color = color;
    final width = s * 0.22;
    final gap = s * 0.08;
    final left = (s - 3 * width - 2 * gap) / 2;
    final bottom = s * 0.9;
    // Rising to the right in both languages, as in the Arabic references.
    for (final (i, top) in [s * 0.5, s * 0.3, s * 0.1].indexed) {
      final x = left + i * (width + gap);
      canvas.drawRRect(
        RRect.fromLTRBR(x, top, x + width, bottom, Radius.circular(s * 0.05)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.color != color;
}
