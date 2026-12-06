import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import '../common/painted_decor.dart';
import '../demo/demo_child_profile.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Skills world (reference BK-032_05): profile chip and settings button,
/// centred title, tip card, the pointing mascot and the 9 worlds in a 3 x 3
/// grid.
///
/// D46: everything follows the text direction. In Arabic the profile chip
/// and the mascot are on the RIGHT (next to the rail), the mascot points
/// left at the grid (image flipped) and the tiles start from the right;
/// English is the mirror (= the reference geometry). Sizes follow the
/// reference (1076 x 672 dp content area on an 11" iPad in landscape) x
/// [_Metrics.scale]. Phones (content narrower than 900 dp) drop the mascot,
/// show the tip under the grid and scroll.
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
        if (!m.wide) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(m.padSide, m.padTop, m.padSide, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                SizedBox(height: m.gapHeaderGrid),
                _WorldGrid(m: m, tileHeight: m.phoneTileHeight),
                const SizedBox(height: BenaaSpacing.md),
                _TipCard(m: m),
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
              child: _MascotSparks(
                child: BenaaIllustration(
                  key: const Key('skillsMascot'),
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
                      child: _WorldGrid(m: m),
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
    final s = math
        .min(size.width / _refWidth, size.height / _refHeight)
        .clamp(0.5, 1.3);
    final extra = math.max(0.0, size.height - _refHeight * s);
    return _Metrics._(size, s, extra, size.width >= 900);
  }

  _Metrics._(this.size, this.scale, this.extra, this.wide);

  static const double _refWidth = 1076;
  static const double _refHeight = 672;

  final Size size;
  final double scale;
  final double extra;

  /// Tablet composition with mascot and tip card in the header.
  final bool wide;

  double get padSide => 26 * scale;
  double get padTop => 16 * scale + extra * 0.04;
  double get padBottom => 34 * scale + extra * 0.04;
  double get gapHeaderGrid => 16 * scale + extra * 0.06;

  /// Start edge of the grid (room for the mascot on tablets; reference:
  /// 22 % of the content width, a little more here because the mascot's
  /// arm is stretched).
  double get gridStart => wide ? size.width * 0.25 : padSide;

  /// Mascot size (reference BK-032_05): the figure fills the space between
  /// the rail and the grid; its backpack may be cut a little by the rail
  /// edge; the fingertip just touches the first tile. About 58 % of the
  /// screen height on an 11" iPad.
  double get mascotSize =>
      math.min((gridStart + 16 * scale) / 0.56, size.height * 0.62);

  double get tileGap => 14 * scale;
  double get phoneTileHeight => math.max(158 * scale, 132);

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
        Text(
          l10n.skillsWorldTitle,
          textAlign: TextAlign.center,
          style: textTheme.displaySmall?.copyWith(
            fontSize: m.font(46, 22),
            fontWeight: BenaaFonts.bold,
            color: tokens.ink,
            height: 1.2,
          ),
        ),
        Text(
          l10n.skillsWorldSubtitle,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            fontSize: m.font(22, 13),
            fontWeight: BenaaFonts.semiBold,
            color: tokens.ink,
          ),
        ),
      ],
    );
    final gear = _SettingsButton(
      size: math.max(60 * s, BenaaSizes.minTouchTarget),
      onPressed: onSettings,
    );
    final chip = _ProfileChip(profile: profile, m: m);
    if (!m.wide) {
      return Row(
        children: [
          chip,
          SizedBox(width: 8 * s),
          gear,
          SizedBox(width: 12 * s),
          Expanded(child: title),
        ],
      );
    }
    // D46: chip next to the rail (start side), tip card at the end.
    return Row(
      children: [
        SizedBox(width: 12 * s),
        chip,
        SizedBox(width: 18 * s),
        gear,
        SizedBox(width: 16 * s),
        Expanded(child: title),
        SizedBox(width: 16 * s),
        SizedBox(
          width: 240 * s,
          child: _TipCard(m: m),
        ),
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
    final avatar = math.max(92 * s, 60.0);
    final width = math.max(300 * s, 190.0);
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
      padding: EdgeInsetsDirectional.fromSTEB(14 * s, 12 * s, 18 * s, 12 * s),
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
                height: 1.35,
              ),
            ),
          ),
          SizedBox(width: 10 * s),
          Icon(
            Icons.lightbulb_rounded,
            color: tokens.star,
            size: m.font(46, 28),
          ),
        ],
      ),
    );
  }
}

class _WorldGrid extends StatelessWidget {
  const _WorldGrid({required this.m, this.tileHeight});

  final _Metrics m;

  /// Fixed tile height (phones, scrolling); null fills the height.
  final double? tileHeight;

  @override
  Widget build(BuildContext context) {
    const columns = 3;
    final gap = m.tileGap;
    final worlds = SkillWorld.values;
    Widget row(int r) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) SizedBox(width: gap),
          Expanded(
            child: _WorldTile(world: worlds[r * columns + c], m: m),
          ),
        ],
      ],
    );
    final rows = worlds.length ~/ columns;
    // D46: reading order from the start side (top right in Arabic).
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) SizedBox(height: gap),
          if (tileHeight != null)
            SizedBox(height: tileHeight, child: row(r))
          else
            Expanded(child: row(r)),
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
    final textTheme = Theme.of(context).textTheme;
    final s = m.scale;
    final radius = BorderRadius.circular(28 * s);
    final arrow = math.max(38 * s, 28.0);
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: colors.background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: standard
              ? BorderSide(color: tokens.surfaceCard, width: 3 * s)
              : BorderSide(color: tokens.outline, width: tokens.outlineWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('world_${world.name}'),
          onTap: () => showComingSoon(context),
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
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(10 * s, 10 * s, 10 * s, 12 * s),
                  child: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 2 * s),
                          child: WorldRays(
                            color: colors.accent,
                            child: Transform.scale(
                              scale: 1.1,
                              child: BenaaIllustration(
                                world.icon,
                                key: Key('worldIcon_${world.name}'),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 4 * s),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          world.title(l10n),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: titleStyle,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: 6 * s,
                          end: arrow + 6 * s,
                        ),
                        child: SizedBox(
                          height: math.max(
                            (descriptionStyle?.fontSize ?? 14) * 2.5,
                            arrow,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) => FittedBox(
                              fit: BoxFit.scaleDown,
                              child: SizedBox(
                                width: constraints.maxWidth,
                                child: Text(
                                  world.description(l10n),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: descriptionStyle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Arrow at the bottom end corner, pointing to the end side
                // (left in Arabic, D46).
                PositionedDirectional(
                  end: 12 * s,
                  bottom: 12 * s,
                  child: Container(
                    width: arrow,
                    height: arrow,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.onPrimary,
                      size: arrow * 0.72,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Yellow "attention" strokes above the mascot's head (reference
/// BK-032_05). Standard mode only; mirrored with the mascot in RTL.
class _MascotSparks extends StatelessWidget {
  const _MascotSparks({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    if (tokens.mode != BenaaThemeMode.standard) return child;
    return CustomPaint(
      foregroundPainter: _SparksPainter(
        color: tokens.star,
        mirror: Directionality.of(context) == TextDirection.rtl,
      ),
      child: child,
    );
  }
}

class _SparksPainter extends CustomPainter {
  _SparksPainter({required this.color, required this.mirror});

  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()
      ..color = color
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    // Drawn for the image pointing right (head at x 0.24 – 0.63).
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
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(_SparksPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.mirror != mirror;
}
