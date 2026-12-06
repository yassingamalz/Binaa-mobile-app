import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/feedback.dart';
import '../common/illustrations.dart';
import '../demo/demo_child_profile.dart';
import 'child_widgets.dart';
import 'skill_world.dart';

/// Skills world (reference BK-032_05): profile chip and settings button,
/// centred title, tip card, the pointing mascot on the left and the 9
/// worlds in a 3 x 3 grid.
///
/// D34: mascot on the LEFT and tiles in reference order from the LEFT in
/// both languages. Sizes follow the reference (1076 x 672 dp content area
/// on an 11" iPad in landscape) x [_Metrics.scale]. Phones (content narrower
/// than 900 dp) drop the mascot, show the tip under the grid and scroll.
class SkillsWorldScreen extends StatelessWidget {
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
        return Stack(
          children: [
            // Mascot on the LEFT in both languages (D34), pointing at the
            // grid; the bottom-left wave of the shell covers its feet.
            Positioned(
              left: m.gridLeft + 6 * m.scale - 0.845 * boy,
              bottom: -0.03 * boy,
              child: BenaaIllustration(
                key: const Key('skillsMascot'),
                BenaaIllustrations.boyPoint,
                width: boy,
                height: boy,
              ),
            ),
            Padding(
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
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: m.gridLeft - m.padSide),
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

  double get padSide => 22 * scale;
  double get padTop => 18 * scale + extra * 0.05;
  double get padBottom => 30 * scale + extra * 0.05;
  double get gapHeaderGrid => 18 * scale + extra * 0.08;

  /// Left edge of the grid (room for the mascot on tablets).
  double get gridLeft => wide ? size.width * 0.255 : padSide;

  double get mascotSize => (gridLeft - 6 * scale) / 0.605;

  double get tileGap => 18 * scale;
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
          Expanded(child: title),
          SizedBox(width: 12 * s),
          gear,
          SizedBox(width: 8 * s),
          chip,
        ],
      );
    }
    return Row(
      children: [
        SizedBox(
          width: 232 * s,
          child: _TipCard(m: m),
        ),
        SizedBox(width: 16 * s),
        Expanded(child: title),
        SizedBox(width: 16 * s),
        gear,
        SizedBox(width: 14 * s),
        chip,
        SizedBox(width: 20 * s),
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
            start: 0,
            end: avatar * 0.4,
            top: avatar * 0.1,
            bottom: avatar * 0.1,
            child: SoftCard(
              radius: avatar,
              padding: EdgeInsetsDirectional.fromSTEB(
                18 * s,
                4 * s,
                avatar * 0.7,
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
            end: 0,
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
      child: Row(
        children: [
          Icon(
            Icons.lightbulb_rounded,
            color: tokens.star,
            size: m.font(46, 28),
          ),
          SizedBox(width: 10 * s),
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
    final textDirection = Directionality.of(context);
    Widget row(int r) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) SizedBox(width: gap),
          Expanded(
            child: Directionality(
              textDirection: textDirection,
              child: _WorldTile(world: worlds[r * columns + c], m: m),
            ),
          ),
        ],
      ],
    );
    final rows = worlds.length ~/ columns;
    // D34: reference order, starting from the LEFT in both languages.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) SizedBox(height: gap),
            if (tileHeight != null)
              SizedBox(height: tileHeight, child: row(r))
            else
              Expanded(child: row(r)),
          ],
        ],
      ),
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
                        tokens.surfaceCard.withValues(alpha: 0.5),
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
                        child: Transform.scale(
                          scale: 1.12,
                          child: BenaaIllustration(
                            world.icon,
                            key: Key('worldIcon_${world.name}'),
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
                // Arrow at the bottom end corner (left in Arabic). It
                // points right in both languages, as in the reference.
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
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: tokens.onPrimary,
                        size: arrow * 0.72,
                      ),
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
