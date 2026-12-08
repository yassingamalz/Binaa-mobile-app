import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../common/painted_decor.dart';
import '../demo/demo_child_profile.dart';
import 'child_nav_rail.dart';
import 'child_shell.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Skills world (reference BK-032_05): profile chip and settings button,
/// title, tip card, the pointing mascot and the 9 worlds in a 3 x 3 grid.
///
/// D46: everything follows the text direction. In Arabic the profile chip
/// and the mascot are on the RIGHT (next to the rail), the mascot points
/// left at the grid (image flipped) and the tiles start from the right;
/// English is the mirror (= the reference geometry). Sizes follow the
/// reference (1076 x 672 dp content area on an 11" iPad in landscape) x
/// [_Metrics.scale].
///
/// BK-095: the title block is centred over the grid; the screen fits
/// without scrolling on every device. Phones (content narrower than
/// 900 dp) drop the mascot, keep the tip card in the header and use
/// compact tiles (icon, title, arrow; the description is read by screen
/// readers).
class SkillsWorldScreen extends StatelessWidget {
  /// Horizontal position of the fingertip in boy_point.png (share of the
  /// width, pointing right).
  static const double _fingerX = 0.84;

  const SkillsWorldScreen({
    super.key,
    required this.compact,
    required this.onSettings,
    this.profile = demoChildProfile,
  });

  /// Phone layout (short side < 600).
  final bool compact;

  /// Opens the settings (adult gate, D11).
  final VoidCallback onSettings;
  final DemoChildProfile profile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      key: const Key('skillsWorldScreen'),
      builder: (context, constraints) {
        final m = _Metrics(constraints.biggest);
        final header = _Header(profile: profile, m: m, onSettings: onSettings);
        final grid = _WorldGrid(m: m);
        if (!m.wide) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              m.padSide,
              m.padTop,
              m.padSide,
              m.padBottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                SizedBox(height: m.gapHeaderGrid),
                Expanded(child: grid),
              ],
            ),
          );
        }
        final boy = m.mascotSize;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return Stack(
          children: [
            // Mascot on the start side, its fingertip at the grid's start
            // edge, pointing at the middle row; the shell's front wave
            // covers its feet. The image points right: flipped in RTL.
            PositionedDirectional(
              start: m.gridStart + 16 * m.scale - _fingerX * boy,
              top: constraints.maxHeight + 0.07 * boy - boy,
              child: _MascotWithSparks(
                size: boy,
                flipped: rtl,
                child: BenaaIllustration(
                  key: const Key('deco_bg_skillsMascot'),
                  BenaaIllustrations.boyPoint,
                  width: boy,
                  height: boy,
                  flipX: rtl,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                m.padSide,
                m.padTop,
                m.padSide,
                m.padBottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  SizedBox(height: m.gapHeaderGrid),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: m.gridStart - m.padSide,
                      ),
                      child: grid,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Sizes of the skills world derived from the reference (1076 x 672 dp).
class _Metrics {
  factory _Metrics(Size size) {
    final wide = size.width >= 900;
    final s = wide
        ? math
              .min(size.width / _refWidth, size.height / _refHeight)
              .clamp(0.5, 1.3)
        : 0.6;
    final extra = wide ? math.max(0.0, size.height - _refHeight * s) : 0.0;
    return _Metrics._(size, s, extra, wide);
  }

  _Metrics._(this.size, this.scale, this.extra, this.wide);

  static const double _refWidth = 1076;
  static const double _refHeight = 672;

  final Size size;
  final double scale;
  final double extra;

  /// Tablet composition with the mascot.
  final bool wide;

  double get padSide => wide ? BenaaSpacing.lg * scale : BenaaSpacing.sm + 4;
  double get padTop => wide ? 16 * scale + extra * 0.04 : BenaaSpacing.sm;
  double get padBottom => wide ? 30 * scale + extra * 0.05 : BenaaSpacing.sm;
  double get gapHeaderGrid =>
      wide ? BenaaSpacing.md * scale + extra * 0.06 : BenaaSpacing.sm;

  /// Start edge of the grid (room for the mascot on tablets; reference:
  /// 22 % of the content width, a little more here because the mascot's
  /// arm is stretched).
  double get gridStart => wide ? size.width * 0.25 : padSide;

  /// Horizontal centre of the grid (the title block is centred on it).
  double get gridCentre => (gridStart + size.width - padSide) / 2;

  /// Mascot size (reference BK-032_05): the figure fills the space between
  /// the rail and the grid; the fingertip just touches the first tile.
  double get mascotSize =>
      math.min((gridStart + 16 * scale) / 0.56, size.height * 0.62);

  double get tileGap => wide ? 14 * scale : BenaaSpacing.sm;

  double get chipWidth => wide ? 250 * scale : 176;
  double get chipAvatar => wide ? 88 * scale : 56;
  double get gearSize =>
      math.max(wide ? 56 * scale : 0, BenaaSizes.minTouchTarget);
  double get tipWidth => wide ? 230 * scale : 168;

  double font(double reference, [double min = BenaaTypeScale.childMinimum]) =>
      math.max(reference * scale, min);
}

class _Header extends StatelessWidget {
  const _Header({
    required this.profile,
    required this.m,
    required this.onSettings,
  });

  final DemoChildProfile profile;
  final _Metrics m;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final title = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l10n.skillsWorldTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: textTheme.displaySmall?.copyWith(
              fontSize: m.font(46, 22),
              fontWeight: BenaaFonts.bold,
              color: tokens.ink,
              height: 1.2,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) => Text(
            l10n.skillsWorldSubtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            // Smaller rather than cut with a large system font (BK-105).
            style: styleFittingLines(
              context,
              l10n.skillsWorldSubtitle,
              textTheme.titleMedium?.copyWith(
                fontSize: m.font(22, 13),
                fontWeight: BenaaFonts.semiBold,
                color: tokens.ink,
                height: 1.3,
              ),
              constraints.maxWidth,
              maxLines: 2,
            ),
          ),
        ),
      ],
    );
    final gear = _SettingsButton(size: m.gearSize, onPressed: onSettings);
    final chip = _ProfileChip(profile: profile, m: m);
    final tip = SizedBox(
      width: m.tipWidth,
      child: _TipCard(m: m),
    );
    final lead = m.wide ? 4 * s : 0.0;
    final chipGap = m.wide ? 12 * s : BenaaSpacing.sm;
    final minGap = m.wide ? BenaaSpacing.md * s : BenaaSpacing.sm + 4;
    // Gaps around the title so that its centre is the grid's centre
    // (positions measured from the header's start edge).
    final startPartEnd = lead + m.chipWidth + chipGap + m.gearSize;
    final tipStart = m.size.width - 2 * m.padSide - m.tipWidth;
    final shift = 2 * (m.gridCentre - m.padSide) - startPartEnd - tipStart;
    final gapBefore = minGap + math.max(0.0, shift);
    final gapAfter = minGap + math.max(0.0, -shift);
    return Row(
      children: [
        SizedBox(width: lead),
        chip,
        SizedBox(width: chipGap),
        gear,
        SizedBox(width: gapBefore),
        Expanded(child: title),
        SizedBox(width: gapAfter),
        tip,
      ],
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.size, required this.onPressed});

  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.navSettings,
      hint: l10n.adultOnlyLabel,
      excludeSemantics: true,
      child: Material(
        key: const Key('skillsSettingsButton'),
        color: tokens.surfaceCard.withValues(alpha: 0.85),
        shape: CircleBorder(
          side: BorderSide(
            color: tokens.mode == BenaaThemeMode.highContrast
                ? tokens.outline
                : tokens.primary.withValues(alpha: 0.18),
            width: tokens.mode == BenaaThemeMode.highContrast
                ? tokens.outlineWidth
                : 2,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              Icons.settings_rounded,
              color: tokens.primary,
              size: size * 0.55,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({required this.profile, required this.m});

  final DemoChildProfile profile;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final avatar = m.chipAvatar;
    final width = m.chipWidth;
    return SizedBox(
      key: const Key('childProfileChip'),
      width: width,
      height: avatar,
      child: Stack(
        children: [
          PositionedDirectional(
            start: avatar * 0.4,
            end: 0,
            top: avatar * 0.1,
            bottom: avatar * 0.1,
            child: SoftCard(
              radius: avatar,
              padding: EdgeInsetsDirectional.fromSTEB(
                avatar * 0.72,
                4 * s,
                22 * s,
                4 * s,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          profile.nameFor(languageCode),
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: m.font(21, 13),
                            fontWeight: BenaaFonts.bold,
                            color: tokens.ink,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        JourneyStageProgress(
                          profile: profile,
                          barHeight: (11 * s).clamp(6, 12),
                          gap: 3 * s,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: m.font(14, 11),
                            color: tokens.ink,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: ChildAvatar(size: avatar),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final s = m.scale;
    return Container(
      key: const Key('skillsTipCard'),
      padding: EdgeInsetsDirectional.fromSTEB(
        m.wide ? 16 * s : BenaaSpacing.sm + 2,
        m.wide ? 12 * s : BenaaSpacing.sm,
        m.wide ? 14 * s : BenaaSpacing.sm,
        m.wide ? 12 * s : BenaaSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: BorderRadius.circular(22 * s),
        border: tokens.mode == BenaaThemeMode.highContrast
            ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
            : Border.all(color: tokens.surfaceCard, width: 2),
      ),
      // D46: the bulb sits at the end side (left in Arabic), mirroring the
      // reference.
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.skillsTip,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: m.font(16),
                color: tokens.ink,
                height: 1.3,
              ),
            ),
          ),
          SizedBox(width: 10 * s),
          Icon(
            Icons.lightbulb_rounded,
            color: tokens.star,
            size: m.font(44, 26),
          ),
        ],
      ),
    );
  }
}

class _WorldGrid extends StatelessWidget {
  const _WorldGrid({required this.m});

  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    const columns = 3;
    final gap = m.tileGap;
    final worlds = SkillWorld.values;
    final rows = worlds.length ~/ columns;
    // D46: reading order from the start side (top right in Arabic).
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(
                    child: _WorldTile(world: worlds[r * columns + c], m: m),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WorldTile extends StatelessWidget {
  const _WorldTile({required this.world, required this.m});

  final SkillWorld world;
  final _Metrics m;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final colors = world.colors.adaptTo(tokens);
    final standard = tokens.mode == BenaaThemeMode.standard;
    final s = m.scale;
    final radius = BorderRadius.circular(m.wide ? 28 * s : BenaaRadius.md);
    final arrow = m.wide ? math.max(38 * s, 28.0) : 28.0;
    final arrowInset = m.wide ? 12 * s : BenaaSpacing.sm;
    final arrowWidget = Container(
      width: arrow,
      height: arrow,
      decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
      // Points to the end side (left in Arabic, D46).
      child: Icon(
        Icons.chevron_right_rounded,
        color: tokens.onPrimary,
        size: arrow * 0.72,
      ),
    );
    final icon = WorldRays(
      key: Key('deco_rays_${world.name}'),
      color: colors.accent,
      child: BenaaIllustration(world.icon, key: Key('worldIcon_${world.name}')),
    );
    return Semantics(
      hint: m.wide ? null : world.description(l10n),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: tokens.cardShadow,
        ),
        child: Material(
          color: colors.background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: standard
                ? BorderSide(
                    color: tokens.surfaceCard,
                    width: m.wide ? 3 * s : 2,
                  )
                : BorderSide(color: tokens.outline, width: tokens.outlineWidth),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('world_${world.name}'),
            onTap: () => ChildShell.openComingSoon(
              context,
              highlight: ChildDestination.skills,
            ),
            child: Ink(
              decoration: standard
                  ? BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          tokens.surfaceCard.withValues(alpha: 0.4),
                          tokens.surfaceCard.withValues(alpha: 0),
                        ],
                      ),
                    )
                  : null,
              child: m.wide
                  ? _wideContent(context, icon, arrowWidget, arrow, arrowInset)
                  : _compactContent(context, icon, arrowWidget),
            ),
          ),
        ),
      ),
    );
  }

  /// Tablets: icon with rays, centred title and description; the arrow in
  /// the bottom end corner. The description keeps the same margin on both
  /// sides, so it stays centred under the title.
  Widget _wideContent(
    BuildContext context,
    Widget icon,
    Widget arrowWidget,
    double arrow,
    double arrowInset,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final titleStyle = textTheme.titleLarge?.copyWith(
      fontSize: m.font(25, 15),
      fontWeight: BenaaFonts.bold,
      color: tokens.ink,
      height: 1.2,
    );
    final descriptionStyle = textTheme.bodyMedium?.copyWith(
      fontSize: m.font(15),
      color: tokens.ink,
      height: 1.2,
    );
    final side = arrow + arrowInset + BenaaSpacing.xs;
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(10 * s, 10 * s, 10 * s, arrowInset),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(aspectRatio: 1.25, child: icon),
                ),
              ),
              SizedBox(height: BenaaSpacing.xs * s),
              // Same inner margin as the description side, so long
              // titles never run to the tile edge.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8 * s),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    world.title(l10n),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: titleStyle,
                  ),
                ),
              ),
              SizedBox(height: BenaaSpacing.xxs * s),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: side - 10 * s),
                child: SizedBox(
                  height: math.max(
                    (descriptionStyle?.fontSize ?? 14) * 2.5,
                    arrow,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: Text(
                            world.description(l10n),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            // Smaller rather than cut (BK-105).
                            style: styleFittingLines(
                              context,
                              world.description(l10n),
                              descriptionStyle,
                              constraints.maxWidth,
                              maxLines: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          end: arrowInset,
          bottom: arrowInset,
          child: arrowWidget,
        ),
      ],
    );
  }

  /// Phones: icon at the start, title, arrow at the end.
  Widget _compactContent(
    BuildContext context,
    Widget icon,
    Widget arrowWidget,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final title = world.title(l10n);
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: BenaaTypeScale.titleSmall + 1,
      fontWeight: BenaaFonts.bold,
      color: tokens.ink,
      height: 1.15,
    );
    return Padding(
      padding: const EdgeInsets.all(BenaaSpacing.xs + 2),
      child: Row(
        children: [
          AspectRatio(aspectRatio: 1, child: icon),
          const SizedBox(width: BenaaSpacing.xs),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Text(
                    title,
                    // Three short lines rather than a dropped word (long
                    // Arabic names on narrow tiles; BK-096 maxLines check).
                    maxLines: 3,
                    style: styleFittingWords(
                      context,
                      title,
                      style,
                      constraints.maxWidth,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: BenaaSpacing.xs),
          arrowWidget,
        ],
      ),
    );
  }
}

/// The mascot with yellow "attention" strokes above its head (reference
/// BK-032_05). The strokes are painted in their own box (key
/// `deco_sparks`) above the image; standard mode only; mirrored with the
/// mascot in RTL.
class _MascotWithSparks extends StatelessWidget {
  const _MascotWithSparks({
    required this.size,
    required this.flipped,
    required this.child,
  });

  final double size;
  final bool flipped;
  final Widget child;

  /// Box of the strokes as shares of the mascot size, for the image
  /// pointing right (head at x 0.24 – 0.63).
  static const Rect _box = Rect.fromLTRB(0.52, -0.075, 0.735, 0.08);

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    if (tokens.mode != BenaaThemeMode.standard) return child;
    final left = flipped ? 1 - _box.right : _box.left;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: left * size,
          top: _box.top * size,
          width: _box.width * size,
          height: _box.height * size,
          child: CustomPaint(
            key: const Key('deco_sparks'),
            painter: _SparksPainter(
              color: tokens.star,
              mirror: flipped,
              mascot: size,
            ),
          ),
        ),
      ],
    );
  }
}

class _SparksPainter extends CustomPainter {
  _SparksPainter({
    required this.color,
    required this.mirror,
    required this.mascot,
  });

  final Color color;
  final bool mirror;

  /// Size of the mascot image (the strokes are drawn in its coordinates).
  final double mascot;

  @override
  void paint(Canvas canvas, Size size) {
    final w = mascot;
    final paint = Paint()
      ..color = color
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    // Mascot coordinates -> this box.
    final origin = Offset(
      (mirror
              ? 1 - _MascotWithSparks._box.right
              : _MascotWithSparks._box.left) *
          w,
      _MascotWithSparks._box.top * w,
    );
    final center = Offset(w * 0.6, w * 0.13);
    for (final degrees in [-112.0, -78.0, -44.0]) {
      final a = degrees * math.pi / 180;
      final dir = Offset(math.cos(a), math.sin(a));
      var p1 = center + dir * (w * 0.1);
      var p2 = center + dir * (w * (degrees == -78.0 ? 0.19 : 0.16));
      if (mirror) {
        p1 = Offset(w - p1.dx, p1.dy);
        p2 = Offset(w - p2.dx, p2.dy);
      }
      canvas.drawLine(p1 - origin, p2 - origin, paint);
    }
  }

  @override
  bool shouldRepaint(_SparksPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror ||
      oldDelegate.mascot != mascot;
}
