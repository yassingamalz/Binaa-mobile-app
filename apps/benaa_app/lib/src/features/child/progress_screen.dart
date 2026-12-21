import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/skill_world.dart';
import '../../choice/child_gender.dart';
import '../../common/illustrations.dart';
import 'child_data.dart';
import 'child_page.dart';
import 'child_progress.dart';

/// C09 – My progress (BK-067, reference C09_01; FR-CM-16): a journey in
/// pictures. The nine worlds stand on a path; worlds the child played in
/// are in colour with a star, the next ones are calm grey, and the child
/// stands where the journey goes on. No number, percentage, score or
/// comparison (D19, D23).
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress =
        ref.watch(childProgressProvider).value ?? const ChildProgress();
    final girl = ref.watch(childGenderProvider) == ChildGender.girl;
    final g = childGenderArg(ref);
    // Visited worlds first (in world order), then the others.
    final visited = progress.worldsVisited;
    final stations = [
      ...visited,
      for (final w in SkillWorld.values)
        if (!visited.contains(w)) w,
    ];
    return KeyedSubtree(
      key: const Key('progressScreen'),
      child: ChildPage(
        title: l10n.navProgress,
        showCharacter: false,
        builder: (context, box, f) {
          final n = stations.length;
          final step = box.width / n;
          final station = math.min(step * 0.92, box.height * 0.3);
          final here = visited.length; // the child stands on this station
          final rtl = Directionality.of(context) == TextDirection.rtl;
          // The path climbs from the start side (bottom) to the end side.
          Offset centre(int i) {
            final t = n == 1 ? 0.0 : i / (n - 1);
            final x = step * (i + 0.5);
            final y =
                box.height * (0.82 - 0.42 * t) +
                math.sin(t * math.pi * 2) * box.height * 0.05;
            return Offset(rtl ? box.width - x : x, y);
          }

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter(
                    points: [for (var i = 0; i < n; i++) centre(i)],
                    color: BenaaTokens.of(context).primary.withValues(
                      alpha: 0.25,
                    ),
                    width: 6 * f,
                  ),
                ),
              ),
              for (final (i, w) in stations.indexed)
                Positioned(
                  left: centre(i).dx - station / 2,
                  top: centre(i).dy - station / 2,
                  width: station,
                  height: station,
                  child: _Station(
                    world: w,
                    played: i < here,
                    size: station,
                    label: i < here
                        ? l10n.childProgressPlayed(g, w.title(l10n))
                        : l10n.childProgressNotYet(g, w.title(l10n)),
                  ),
                ),
              if (here < n)
                Positioned(
                  left: centre(here).dx - station * 0.75,
                  top: centre(here).dy - station * 2.1,
                  width: station * 1.5,
                  height: station * 1.7,
                  child: Semantics(
                    label: l10n.childProgressYouAreHere(g),
                    child: BenaaIllustration(
                      girl
                          ? BenaaIllustrations.girlCheer
                          : BenaaIllustrations.boyCheer,
                      key: const Key('progressCharacter'),
                      mirrorInLtr: true,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({
    required this.world,
    required this.played,
    required this.size,
    required this.label,
  });

  final SkillWorld world;
  final bool played;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final colors = world.colors;
    return Semantics(
      key: Key('station_${world.name}_${played ? 'played' : 'next'}'),
      label: label,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The platform (reference C09_01).
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: size * 0.42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: played
                    ? (tokens.mode == BenaaThemeMode.standard
                          ? colors.accent
                          : colors.calmAccent)
                    : tokens.surfaceCard,
                borderRadius: BorderRadius.all(
                  Radius.elliptical(size / 2, size * 0.21),
                ),
                border: Border.all(color: tokens.outline, width: 1),
              ),
            ),
          ),
          Positioned(
            left: size * 0.12,
            right: size * 0.12,
            top: 0,
            bottom: size * 0.2,
            child: LockedPicture(
              locked: !played,
              lockSize: 0,
              child: BenaaIllustration(world.icon),
            ),
          ),
          if (played)
            Positioned(
              left: 0,
              right: 0,
              bottom: -size * 0.12,
              child: Icon(
                Icons.star_rounded,
                size: size * 0.3,
                color: tokens.star,
              ),
            ),
        ],
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.points, required this.color, required this.width});

  final List<Offset> points;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      path.quadraticBezierTo(a.dx, a.dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.points != points || old.color != color || old.width != width;
}
