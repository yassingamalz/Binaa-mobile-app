import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../common/illustrations.dart';
import 'child_nav_rail.dart';
import 'child_shell.dart';
import 'skill_world.dart';
import 'world_activities.dart';

/// Skills world C02 (BK-099, reference BK-099_02): title between two
/// golden rays, a line under it, and the 9 skill worlds as tiles, each a
/// pastel square with its AR-005 icon and its name.
///
/// U14: the worlds with games for this child come first, as large tiles;
/// the others stand below in a small, pale row called "later" (no lock,
/// nothing greyed out). They still open, to a calm empty page.
///
/// The names are the world names of the skill taxonomy (ARB), not the
/// labels of the reference picture.
///
/// D61: text and the title have fixed sizes (393-dp phone, ×1.5 on
/// tablets); the tiles take the room left, up to 136 dp × f wide.
///
/// BK-064: a tile opens its world (the child's assigned activities of
/// that domain) through [onOpenWorld].
class SkillsWorldScreen extends ConsumerWidget {
  const SkillsWorldScreen({super.key, required this.compact, this.onOpenWorld});

  /// Phone layout (short side < 600).
  final bool compact;

  /// Opens a world (BK-064). When null, a tile opens the coming-soon page
  /// (BK-101).
  final ValueChanged<SkillWorld>? onOpenWorld;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentChildProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final f = BinaaFixedSizes.factor(MediaQuery.sizeOf(context));
    final highContrast = tokens.mode == BinaaThemeMode.highContrast;
    final titleColor = highContrast ? tokens.ink : tokens.primaryDark;

    return LayoutBuilder(
      key: const Key('skillsWorldScreen'),
      builder: (context, constraints) {
        final padSide = BinaaChildSizes.pageSide(compact: compact);
        final padVertical = BinaaChildSizes.pageVertical(compact: compact);
        final titleFont = BinaaChildTypeScale.pageTitle * f;
        final subtitleFont = BinaaChildTypeScale.subtitle * f;
        // Height of the two header lines, with a little margin for the
        // font's line metrics.
        // System text size (at most 1.15, D58) included.
        final scaler = MediaQuery.textScalerOf(context);
        final headerHeight =
            scaler.scale(titleFont) * 1.4 + scaler.scale(subtitleFont) * 1.6;
        final gapHeader = 14 * f;
        final gap = BinaaChildSizes.tileGap * f;

        // Tiles: as large as the room allows; a tile is 1.15 times as tall
        // as it is wide.
        const aspect = 1.15;
        final width = constraints.maxWidth - 2 * padSide;
        final height =
            constraints.maxHeight - 2 * padVertical - headerHeight - gapHeader;

        // Largest tile for [count] tiles in rows of [perRow].
        double tileFor(int count, int perRow, double room, double largest) {
          if (count == 0) return 0;
          final rows = (count / perRow).ceil();
          final columns = math.min(count, perRow);
          return math.max(
            0,
            [
              largest,
              (width - (columns - 1) * gap) / columns,
              (room - (rows - 1) * gap) / rows / aspect,
            ].reduce(math.min),
          );
        }

        List<Widget> rows(
          List<SkillWorld> items,
          int perRow,
          double tile, {
          bool later = false,
        }) => [
          for (var start = 0; start < items.length; start += perRow) ...[
            if (start > 0) SizedBox(height: gap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, w)
                    in items.skip(start).take(perRow).indexed) ...[
                  if (i > 0) SizedBox(width: gap),
                  SizedBox(
                    width: tile,
                    height: tile * aspect,
                    child: _WorldTile(
                      world: w,
                      f: f,
                      later: later,
                      onOpen: onOpenWorld,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ];

        // Unknown for a moment on the first visit: the room stays empty,
        // so no tile changes its place under the child's finger. If the
        // games cannot be read, all worlds look alike.
        final worlds = ref.watch(worldsWithGamesProvider);
        final withGames =
            worlds.value ??
            (worlds.hasError ? SkillWorld.values.toSet() : null);
        final ready = [
          for (final w in SkillWorld.values)
            if (withGames?.contains(w) ?? false) w,
        ];
        final later = [
          if (withGames != null)
            for (final w in SkillWorld.values)
              if (!ready.contains(w)) w,
        ];
        final laterFont = BinaaChildTypeScale.tileLabel * f;
        final laterLabel = scaler.scale(laterFont) * 1.5;
        final laterPerRow = ready.isEmpty ? 5 : later.length;
        final laterTile = ready.isEmpty
            ? tileFor(
                later.length,
                5,
                height - laterLabel,
                BinaaChildSizes.tileMaxWidth * f,
              )
            : tileFor(
                later.length,
                later.length,
                height * 0.4,
                BinaaChildSizes.tileLaterWidth * f,
              );
        final laterHeight = later.isEmpty
            ? 0.0
            : laterTile * aspect + laterLabel + gap;
        final readyTile = tileFor(
          ready.length,
          5,
          height - laterHeight,
          BinaaChildSizes.tileMaxWidth * f * (ready.length <= 4 ? 1.3 : 1),
        );

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: padSide,
            vertical: padVertical,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TitleRays(
                        size: BinaaChildSizes.titleRays * f,
                        color: tokens.star,
                        start: true,
                      ),
                      SizedBox(width: BinaaChildSizes.titleRaysGap * f),
                      Text(
                        l10n.skillsWorldTitle,
                        key: const Key('skillsWorldTitle'),
                        maxLines: 1,
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: titleFont,
                          fontWeight: BinaaFonts.extraBold,
                          color: titleColor,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(width: BinaaChildSizes.titleRaysGap * f),
                      TitleRays(
                        size: BinaaChildSizes.titleRays * f,
                        color: tokens.star,
                        start: false,
                      ),
                    ],
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.skillsWorldDiscover(profile.gender),
                    maxLines: 1,
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: subtitleFont,
                      color: tokens.ink,
                      height: 1.5,
                    ),
                  ),
                ),
                SizedBox(height: gapHeader),
                if (withGames == null) SizedBox(height: height),
                ...rows(ready, 5, readyTile),
                if (later.isNotEmpty) ...[
                  if (ready.isNotEmpty) SizedBox(height: gap),
                  SizedBox(
                    height: laterLabel,
                    child: Text(
                      l10n.skillsWorldLater,
                      key: const Key('skillsWorldLater'),
                      maxLines: 1,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: laterFont,
                        color: tokens.ink,
                        height: 1.3,
                      ),
                    ),
                  ),
                  ...rows(later, laterPerRow, laterTile, later: true),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WorldTile extends StatelessWidget {
  const _WorldTile({
    required this.world,
    required this.f,
    this.later = false,
    this.onOpen,
  });

  final SkillWorld world;
  final double f;

  /// No games yet (U14): paler and flat, without shadow.
  final bool later;
  final ValueChanged<SkillWorld>? onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final colors = world.colors;
    final full = switch (tokens.mode) {
      BinaaThemeMode.standard => colors.background,
      BinaaThemeMode.lowStimulation => colors.calmBackground,
      BinaaThemeMode.highContrast => tokens.surfaceCard,
    };
    final background = later
        ? Color.lerp(full, tokens.surfaceCard, 0.6)!
        : full;
    final standard = tokens.mode == BinaaThemeMode.standard;
    final radius = BorderRadius.circular(BinaaChildSizes.tileRadius * f);
    final labelFont = BinaaChildTypeScale.tileLabel * f * (later ? 0.8 : 1);
    return Semantics(
      button: true,
      label: world.title(l10n),
      hint: later ? l10n.skillsWorldLater : world.description(l10n),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: later ? null : tokens.cardShadow,
        ),
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: standard
                ? BorderSide(color: tokens.surfaceCard, width: 3 * f)
                : BorderSide(color: tokens.outline, width: tokens.outlineWidth),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('world_${world.name}'),
            onTap: () {
              final open = onOpen;
              if (open != null) {
                open(world);
              } else {
                ChildShell.openComingSoon(
                  context,
                  highlight: ChildDestination.skills,
                );
              }
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(6 * f, 4 * f, 6 * f, 6 * f),
              child: Column(
                children: [
                  Expanded(
                    child: Opacity(
                      opacity: later ? 0.7 : 1,
                      child: BinaaIllustration(
                        world.icon,
                        key: Key('worldIcon_${world.name}'),
                      ),
                    ),
                  ),
                  // Two lines of room: long names wrap; with large system
                  // text a name that needs more shrinks to fit (never cut).
                  SizedBox(
                    height:
                        MediaQuery.textScalerOf(context).scale(labelFont) *
                        1.15 *
                        2,
                    child: LayoutBuilder(
                      builder: (context, box) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          // A single long word shrinks, it never breaks.
                          width: world.title(l10n).contains(' ')
                              ? box.maxWidth
                              : null,
                          child: Text(
                            world.title(l10n),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontSize: labelFont,
                                  fontWeight: BinaaFonts.extraBold,
                                  color: standard
                                      ? tokens.primaryDark
                                      : tokens.ink,
                                  height: 1.15,
                                ),
                          ),
                        ),
                      ),
                    ),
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

/// Three short golden rays beside the title (reference BK-099_02), pointing
/// away from it; [start] = on the start side of the title.
class TitleRays extends StatelessWidget {
  const TitleRays({
    super.key,
    required this.size,
    required this.color,
    required this.start,
  });

  final double size;
  final Color color;
  final bool start;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Rays on the left of the title point left.
    final left = start != rtl;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size * 0.8, size),
        painter: _RaysPainter(color: color, pointLeft: left),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter({required this.color, required this.pointLeft});

  final Color color;
  final bool pointLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height * 0.13
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    double x(double v) => pointLeft ? w - v : v;
    // Near end (by the title) and far end of each ray.
    canvas
      ..drawLine(
        Offset(x(w * 0.15), h * 0.3),
        Offset(x(w * 0.8), h * 0.08),
        paint,
      )
      ..drawLine(
        Offset(x(w * 0.15), h * 0.5),
        Offset(x(w * 0.92), h * 0.5),
        paint,
      )
      ..drawLine(
        Offset(x(w * 0.15), h * 0.7),
        Offset(x(w * 0.8), h * 0.92),
        paint,
      );
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.color != color || old.pointLeft != pointLeft;
}
