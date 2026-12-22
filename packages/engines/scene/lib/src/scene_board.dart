import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Width / height of every scene panel. Scenes are composed in code from
/// content items, so no new pictures are needed (catalog §2.3 `scenes[]`
/// later replaces this with drawn scenes and hotspot regions).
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

/// A calm panel with the placed items. Each item is a button (≥ 48 dp hit
/// area) reachable by the switch highlight (BK-094) in reading order.
class ScenePanel extends StatelessWidget {
  const ScenePanel({
    super.key,
    required this.props,
    required this.placements,
    required this.width,
    this.markOf,
    this.onTap,
    this.showItem,
    this.spotlightQuadrant,
    this.semanticLabel,
  });

  final PlayAreaProps props;
  final List<ScenePlacement> placements;

  /// Width of the panel; the height follows [sceneAspect].
  final double width;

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
    final height = width / sceneAspect;
    final quadrant = spotlightQuadrant;
    return Semantics(
      label: semanticLabel ?? AppLocalizations.of(context).playScenePicture,
      container: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: tokens.surfaceTint,
          borderRadius: BorderRadius.circular(height * 0.06),
          border: Border.all(
            color: palette.outline ?? palette.cardBorder,
            width: palette.outline == null ? 1.5 : 2,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (quadrant != null)
              Positioned(
                key: const Key('sceneSpotlight'),
                left: quadrant.isEven ? 0 : width / 2,
                top: quadrant < 2 ? 0 : height / 2,
                width: width / 2,
                height: height / 2,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.hintGlow.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(height * 0.06),
                      border: Border.all(
                        color: palette.hintGlow,
                        width: max(2, height * 0.012),
                      ),
                    ),
                  ),
                ),
              ),
            for (final p in placements) _placed(context, p, height),
          ],
        ),
      ),
    );
  }

  Widget _placed(BuildContext context, ScenePlacement p, double height) {
    final pic = p.size * height;
    final hit = max(48.0, pic);
    final tap = onTap?.call(p);
    final mark = markOf?.call(p) ?? SceneMark.normal;
    final visible = showItem?.call(p) ?? true;
    final item = props.content.item(p.itemId);
    final label = props.strings.has(item.labelKey)
        ? props.strings.text(item.labelKey)
        : item.itemId;
    return Positioned(
      // Picture coordinates: left/top, never mirrored (catalog §2.8).
      left: (p.x * width - hit / 2).clamp(0, max(0.0, width - hit)),
      top: (p.y * height - hit / 2).clamp(0, max(0.0, height - hit)),
      width: hit,
      height: hit,
      child: ScanTarget(
        onActivate: tap,
        borderRadius: BorderRadius.circular(hit / 2),
        child: Semantics(
          button: tap != null,
          enabled: tap != null,
          label: visible ? label : '',
          excludeSemantics: true,
          child: GestureDetector(
            key: Key('scenePlace_${p.placementId}'),
            behavior: HitTestBehavior.opaque,
            onTap: tap,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (visible)
                  ItemPicture(
                    item: item,
                    size: pic,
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
