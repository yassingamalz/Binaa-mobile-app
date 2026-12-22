import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Width / height of the grid the plan spreads a scene on ([scatterPlaces]).
/// The panel itself takes the space it is given: [fitScene] lays the items
/// out again for it. Scenes are composed in code from content items, so no
/// new pictures are needed (catalog §2.3 `scenes[]` later replaces this
/// with drawn scenes and hotspot regions).
const double sceneAspect = 1.6;

/// One item placed in a scene, in picture coordinates: [x], [y] are the
/// centre as a share of the panel's width and height (0–1), [size] the
/// picture's side as a share of the panel's height. Never mirrored in
/// RTL (catalog §2.8).
class ScenePlacement {
  const ScenePlacement({
    required this.placementId,
    required this.itemId,
    required this.x,
    required this.y,
    required this.size,
  });

  /// Option ID of the placement, e.g. `s0_p3`.
  final String placementId;
  final String itemId;
  final double x;
  final double y;
  final double size;

  /// The same place with another item (spot the difference).
  ScenePlacement withItem(String other) => ScenePlacement(
    placementId: placementId,
    itemId: other,
    x: x,
    y: y,
    size: size,
  );

  /// Quarter of the scene the item is in (0 top left, 1 top right,
  /// 2 bottom left, 3 bottom right).
  int get quadrant => (y < 0.5 ? 0 : 2) + (x < 0.5 ? 0 : 1);
}

/// [count] places spread over a scene without overlap: a grid of cells,
/// shuffled, each place jittered inside its cell. Deterministic for a
/// given [random].
List<({double x, double y, double size})> scatterPlaces(
  int count,
  Random random,
) {
  final cols = max(1, sqrt(count * sceneAspect).ceil());
  final rows = max(1, (count / cols).ceil());
  final cells = [for (var i = 0; i < cols * rows; i++) i]..shuffle(random);
  // Cell size in panel heights: a cell is 1/rows high and
  // sceneAspect/cols wide.
  final cellSide = min(1 / rows, sceneAspect / cols);
  final size = cellSide * 0.72;
  final out = <({double x, double y, double size})>[];
  for (var i = 0; i < count; i++) {
    final cell = cells[i];
    final c = cell % cols;
    final r = cell ~/ cols;
    final jx = (random.nextDouble() - 0.5) * 0.22;
    final jy = (random.nextDouble() - 0.5) * 0.22;
    out.add((
      x: ((c + 0.5 + jx) / cols).clamp(0.06, 0.94),
      y: ((r + 0.5 + jy) / rows).clamp(0.08, 0.92),
      size: size,
    ));
  }
  return out;
}

/// A scene laid out for one panel.
class SceneFit {
  const SceneFit({
    required this.places,
    required this.touch,
    required this.rows,
  });

  /// The items shown, with their places in this panel.
  final List<ScenePlacement> places;

  /// Side of every (square) touch area, in dp. Touch areas never overlap.
  final double touch;

  /// Rows of items (one on very low panels).
  final int rows;

  /// Share of its touch area a picture fills: the rest is the gap to the
  /// next picture.
  static const double pictureShare = 0.84;

  ScenePlacement placement(String id) =>
      places.firstWhere((p) => p.placementId == id);
}

/// Lays [placements] out in [panel] (dp): every item gets its own cell of a
/// grid as large as the panel allows, so touch areas never overlap. When
/// they would be smaller than [comfortable], items outside [keep] are left
/// out (phones show fewer things), but at least two of them stay. The
/// order and the small shifts come from the planned places, so the same
/// scene always looks the same.
SceneFit fitScene(
  List<ScenePlacement> placements, {
  required Size panel,
  required Set<String> keep,
  double comfortable = 80,
}) {
  ({int rows, double side}) grid(int n) {
    var best = (rows: n, side: 0.0);
    for (var cols = 1; cols <= n; cols++) {
      final rows = (n / cols).ceil();
      final side = min(panel.width / cols, panel.height / rows);
      if (side > best.side) best = (rows: rows, side: side);
    }
    return best;
  }

  var n = placements.length;
  final least = min(n, keep.length + 2);
  while (n > least && grid(n).side < comfortable) {
    n--;
  }
  final (:rows, side: touch) = grid(n);
  final others = placements.where((p) => !keep.contains(p.placementId));
  final shown = [
    ...placements.where((p) => keep.contains(p.placementId)),
    ...others.take(n - (placements.length - others.length)),
  ]..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
  // A small shift inside the cell, from the planned place.
  double shift(double planned, double room) =>
      ((planned * 97) % 1 - 0.5) * room * 0.8;
  final places = <ScenePlacement>[];
  final cellHeight = panel.height / rows;
  var next = 0;
  for (var r = 0; r < rows; r++) {
    final count = n ~/ rows + (r < n % rows ? 1 : 0);
    final row = shown.skip(next).take(count).toList()
      ..sort((a, b) => a.x.compareTo(b.x));
    next += count;
    final cellWidth = panel.width / count;
    for (var c = 0; c < count; c++) {
      final p = row[c];
      places.add(
        ScenePlacement(
          placementId: p.placementId,
          itemId: p.itemId,
          x:
              ((c + 0.5) * cellWidth + shift(p.x, cellWidth - touch)) /
              panel.width,
          y:
              ((r + 0.5) * cellHeight + shift(p.y, cellHeight - touch)) /
              panel.height,
          size: touch * SceneFit.pictureShare / panel.height,
        ),
      );
    }
  }
  return SceneFit(places: List.unmodifiable(places), touch: touch, rows: rows);
}

/// The place a touch at [at] (dp in the panel) means: the nearest one, or
/// null when the touch is farther than one touch area from all of them.
ScenePlacement? nearestPlace(SceneFit fit, Size panel, Offset at) {
  ScenePlacement? best;
  var distance = double.infinity;
  for (final p in fit.places) {
    final d = (Offset(p.x * panel.width, p.y * panel.height) - at).distance;
    if (d < distance) {
      distance = d;
      best = p;
    }
  }
  return distance <= fit.touch ? best : null;
}

/// True when the play area is so low (a phone in landscape) that anything
/// above the scene would take its height: it goes beside the scene.
bool sceneIsLow(Size area) =>
    area.height < 4 * BinaaSizes.childTouchTarget &&
    area.width > area.height * 2;

/// How a placement looks.
enum SceneMark {
  /// Nothing special.
  normal,

  /// Found or right: green ring with a tick (the tick says it without
  /// colour too).
  found,

  /// Chosen by the last wrong attempt: a calm ring, never red.
  tryAgain,

  /// Hint level 3: a soft ring around the place.
  ring,

  /// Hint level 4: the answer glows.
  modelled,
}

/// A calm panel with the items of [fit]. The panel takes the touches: each
/// goes to the nearest item ([nearestPlace]). Every item is a button for
/// screen readers and for the switch highlight (BK-094), in reading order.
class ScenePanel extends StatelessWidget {
  const ScenePanel({
    super.key,
    required this.props,
    required this.fit,
    required this.size,
    this.markOf,
    this.onTap,
    this.showItem,
    this.spotlightQuadrant,
    this.semanticLabel,
  });

  final PlayAreaProps props;

  /// The items, laid out for [size].
  final SceneFit fit;
  final Size size;

  /// Mark of each placement (normal when null).
  final SceneMark Function(ScenePlacement p)? markOf;

  /// Tap on a placement; null or a null result = not tappable.
  final VoidCallback? Function(ScenePlacement p)? onTap;

  /// False hides the picture of a placement but keeps its place
  /// (spot the difference: a missing item can still be tapped).
  final bool Function(ScenePlacement p)? showItem;

  /// Hint level 2: frame this quarter of the scene.
  final int? spotlightQuadrant;

  /// Screen-reader name of the panel.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final Size(:width, :height) = size;
    final corner = BorderRadius.circular(min(28, height * 0.12));
    final quadrant = spotlightQuadrant;
    // One row of items: the hint frames half of the panel, never half of
    // an item.
    final oneRow = fit.rows == 1;
    return Semantics(
      label: semanticLabel ?? AppLocalizations.of(context).playScenePicture,
      container: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: tokens.surfaceTint,
          borderRadius: corner,
        ),
        // Painted over the panel: the frame takes no room, so places and
        // touches are measured from the panel's own corner.
        foregroundDecoration: BoxDecoration(
          borderRadius: corner,
          border: Border.all(
            color: palette.outline ?? palette.cardBorder,
            width: palette.outline == null ? 1.5 : 2,
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) {
            final p = nearestPlace(fit, size, details.localPosition);
            if (p != null) onTap?.call(p)?.call();
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (quadrant != null)
                Positioned(
                  key: const Key('sceneSpotlight'),
                  left: quadrant.isEven ? 0 : width / 2,
                  top: quadrant < 2 || oneRow ? 0 : height / 2,
                  width: width / 2,
                  height: oneRow ? height : height / 2,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.hintGlow.withValues(alpha: 0.12),
                        borderRadius: corner,
                        border: Border.all(
                          color: palette.hintGlow,
                          width: max(2, height * 0.012),
                        ),
                      ),
                    ),
                  ),
                ),
              for (final p in fit.places) _placed(context, p),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placed(BuildContext context, ScenePlacement p) {
    final hit = fit.touch;
    final tap = onTap?.call(p);
    final mark = markOf?.call(p) ?? SceneMark.normal;
    final visible = showItem?.call(p) ?? true;
    final item = props.content.item(p.itemId);
    final label = props.strings.has(item.labelKey)
        ? props.strings.text(item.labelKey)
        : item.itemId;
    return Positioned(
      // Picture coordinates: left/top, never mirrored (catalog §2.8).
      left: p.x * size.width - hit / 2,
      top: p.y * size.height - hit / 2,
      width: hit,
      height: hit,
      child: ScanTarget(
        onActivate: tap,
        borderRadius: BorderRadius.circular(hit / 2),
        child: Semantics(
          button: tap != null,
          enabled: tap != null,
          label: visible ? label : '',
          onTap: tap,
          excludeSemantics: true,
          child: MetaData(
            key: Key('scenePlace_${p.placementId}'),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (visible)
                  ItemPicture(
                    item: item,
                    size: hit * SceneFit.pictureShare,
                    assetRoot: props.assetRoot,
                  ),
                if (mark != SceneMark.normal) _MarkRing(mark: mark, size: hit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkRing extends StatelessWidget {
  const _MarkRing({required this.mark, required this.size});

  final SceneMark mark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final color = switch (mark) {
      SceneMark.found => palette.correctBorder,
      SceneMark.tryAgain => palette.tryAgainBorder,
      _ => palette.hintGlow,
    };
    final width = switch (mark) {
      SceneMark.ring => max(2.0, size * 0.03),
      _ => max(3.0, size * 0.05),
    };
    final ring = IgnorePointer(
      child: Container(
        key: Key('sceneMark_${mark.name}'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: width),
          color: mark == SceneMark.modelled
              ? palette.hintGlow.withValues(alpha: 0.18)
              : null,
        ),
      ),
    );
    if (mark != SceneMark.found) return ring;
    final badge = max(18.0, size * 0.32);
    return IgnorePointer(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ring,
            PositionedDirectional(
              top: -badge * 0.2,
              end: -badge * 0.2,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: palette.correctBadge,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: palette.correctBadgeIcon,
                  size: badge * 0.7,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mark of a placement for the usual feedback and hint ladder (§2.7):
/// [answer] is the place the child looks for.
SceneMark ladderMark(PlayAreaProps props, ScenePlacement p, String answer) {
  final isAnswer = p.placementId == answer;
  final phase = props.phase;
  if (isAnswer && phase == RunnerPhase.feedbackCorrect) return SceneMark.found;
  if (isAnswer && phase == RunnerPhase.modelling) return SceneMark.modelled;
  if (!isAnswer &&
      phase == RunnerPhase.feedbackTryAgain &&
      p.placementId == props.wrongOptionId) {
    return SceneMark.tryAgain;
  }
  if (isAnswer && props.hintLevel >= 3) return SceneMark.ring;
  return SceneMark.normal;
}

/// True while the child can answer.
bool sceneOpen(PlayAreaProps props) =>
    props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

/// Items of [content] that have all the activity's [ContentRef.itemTags].
List<ContentItem> scenePool(ActivityConfig config, ContentSet content) => [
  for (final item in content.items)
    if (item.matches(config.contentRef.itemTags)) item,
];
