import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_board.dart';

/// One scene of "Find hidden objects": the placed items and the targets
/// to find, in strip order.
class HiddenObjectsScene {
  HiddenObjectsScene({
    required this.sceneIndex,
    required List<ScenePlacement> placements,
    required List<String> targetPlacementIds,
  }) : placements = List.unmodifiable(placements),
       targetPlacementIds = List.unmodifiable(targetPlacementIds);

  final int sceneIndex;
  final List<ScenePlacement> placements;

  /// Places of the targets, in the order of the strip (start edge first).
  final List<String> targetPlacementIds;

  ScenePlacement placement(String id) =>
      placements.firstWhere((p) => p.placementId == id);
}

/// One trial = finding one target of a scene (strip order).
class HiddenObjectsTrial extends Trial {
  const HiddenObjectsTrial({required this.scene, required this.targetIndex});

  final HiddenObjectsScene scene;
  final int targetIndex;

  String get targetPlacementId => scene.targetPlacementIds[targetIndex];

  @override
  String get itemId => scene.placement(targetPlacementId).itemId;
}

/// ENG.HIDDEN_OBJECTS (catalog §4.2 #8, family F4 Scene, BK-085): a scene;
/// the child finds the targets shown in the strip, one after the other.
class HiddenObjectsPreset extends EnginePreset<HiddenObjectsTrial> {
  const HiddenObjectsPreset();

  static final EngineId id = EngineId('ENG.HIDDEN_OBJECTS');

  /// A tap on another item (catalog §4.2 #8: logged; only a soft cue).
  static const String missTap = 'miss_tap';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F4_SCENE';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('ATT.VSR'),
    SkillId('VIS.FGR'),
    SkillId('ATT.SEL'),
  };

  /// `engineParams`: targets per scene and other items in the scene.
  static ({int targetCount, int distractorCount}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    return (
      targetCount: r.integer('targetCount', min: 1, max: 5),
      distractorCount: r.integer('distractorCount', min: 2, max: 16),
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = scenePool(config, content);
    if (pool.length < p.targetCount + 1) {
      throw ActivityDataException(
        'engineParams.targetCount',
        'needs ${p.targetCount + 1} different items (targets and at least '
            'one other), the content has ${pool.length}',
      );
    }
    if (config.questionCount % p.targetCount != 0) {
      throw ActivityDataException(
        'questionCount',
        'one trial is one target: expected a multiple of targetCount '
            '(${p.targetCount})',
      );
    }
  }

  @override
  List<HiddenObjectsTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = scenePool(config, content);
    final trials = <HiddenObjectsTrial>[];
    final scenes = config.questionCount ~/ p.targetCount;
    for (var s = 0; s < scenes; s++) {
      final shuffled = pool.toList()..shuffle(random);
      final targets = shuffled.take(p.targetCount).toList();
      final others = shuffled.skip(p.targetCount).toList();
      // Other items: different from the targets; repeated only when the
      // content has too few.
      final distractors = [
        for (var i = 0; i < p.distractorCount; i++) others[i % others.length],
      ];
      final items = [...targets, ...distractors];
      final places = scatterPlaces(items.length, random);
      final placements = [
        for (var i = 0; i < items.length; i++)
          ScenePlacement(
            placementId: 's${s}_p$i',
            itemId: items[i].itemId,
            x: places[i].x,
            y: places[i].y,
            size: places[i].size,
          ),
      ];
      final scene = HiddenObjectsScene(
        sceneIndex: s,
        placements: placements,
        targetPlacementIds: [
          for (var i = 0; i < targets.length; i++) placements[i].placementId,
        ],
      );
      for (var k = 0; k < p.targetCount; k++) {
        trials.add(HiddenObjectsTrial(scene: scene, targetIndex: k));
      }
    }
    return trials;
  }

  @override
  TrialResponse evaluate(HiddenObjectsTrial trial, String optionId) =>
      optionId == trial.targetPlacementId
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect(missTap);

  @override
  String answerOf(HiddenObjectsTrial trial) => trial.targetPlacementId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      HiddenObjectsPlayArea(props: props);
}

/// The target strip (from the start edge) above the scene, or as a column
/// at its start edge when the area is low (a phone in landscape). Found targets
/// keep a tick in the strip and in the scene and can no longer be
/// tapped; the current target is framed in the strip.
class HiddenObjectsPlayArea extends StatelessWidget {
  const HiddenObjectsPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Height of the strip as a share of the play area.
  static const double stripShare = 0.22;

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as HiddenObjectsTrial;
    final scene = trial.scene;
    final open = sceneOpen(props);
    final found = {
      for (var i = 0; i < trial.targetIndex; i++) scene.targetPlacementIds[i],
      if (props.phase == RunnerPhase.feedbackCorrect) trial.targetPlacementId,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final low = sceneIsLow(area);
        final targets = scene.targetPlacementIds.length;
        // Beside the scene, three or more tiles stand in two columns, so
        // they stay large on a small phone (BK-149, C85).
        final columns = low && targets > 2 ? 2 : 1;
        final lines = (targets / columns).ceil();
        final gapShare = _Strip.gapShare * (columns - 1);
        final strip = low
            ? min(
                area.height / (lines + (lines - 1) * _Strip.gapShare),
                BinaaSizes.childTouchTarget,
              )
            : min(area.height * stripShare, props.targetSize * 0.6);
        final gap = max(8.0, strip * 0.2);
        final panel = low
            ? Size(
                max(0, area.width - strip * (columns + gapShare) - gap - 0.1),
                area.height,
              )
            : Size(area.width, max(0, area.height - strip - gap));
        final fit = fitScene(
          scene.placements,
          panel: panel,
          keep: scene.targetPlacementIds.toSet(),
        );
        final children = [
          _Strip(
            props: props,
            height: strip,
            found: found,
            axis: low ? Axis.vertical : Axis.horizontal,
            columns: columns,
          ),
          SizedBox(width: gap, height: gap),
          ScenePanel(
            key: const Key('hiddenScene'),
            props: props,
            fit: fit,
            size: panel,
            markOf: (p) => found.contains(p.placementId)
                ? SceneMark.found
                : ladderMark(props, p, trial.targetPlacementId),
            onTap: (p) => open && !found.contains(p.placementId)
                ? () => props.onChoose(p.placementId)
                : null,
            spotlightQuadrant: props.hintLevel >= 2 && open
                ? fit.placement(trial.targetPlacementId).quadrant
                : null,
          ),
        ];
        return low ? Row(children: children) : Column(children: children);
      },
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.props,
    required this.height,
    required this.found,
    required this.axis,
    required this.columns,
  });

  final PlayAreaProps props;

  /// Side of one target tile.
  final double height;
  final Set<String> found;
  final Axis axis;

  /// Tiles side by side in a vertical strip.
  final int columns;

  /// Gap between tiles, as a share of a tile.
  static const double gapShare = 0.2;

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as HiddenObjectsTrial;
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final l10n = AppLocalizations.of(context);
    final ids = trial.scene.targetPlacementIds;
    return SizedBox(
      width: axis == Axis.vertical
          ? height * (columns + (columns - 1) * gapShare) + 0.01
          : null,
      child: Wrap(
        key: const Key('hiddenStrip'),
        spacing: height * gapShare,
        runSpacing: height * gapShare,
        children: [
          for (var i = 0; i < ids.length; i++)
            Builder(
              builder: (context) {
                final p = trial.scene.placement(ids[i]);
                final item = props.content.item(p.itemId);
                final current = i == trial.targetIndex;
                final done = found.contains(ids[i]);
                final name = props.strings.has(item.labelKey)
                    ? props.strings.text(item.labelKey)
                    : item.itemId;
                return Semantics(
                  label: l10n.playFindItem(name),
                  selected: current,
                  excludeSemantics: true,
                  child: Container(
                    key: Key('hiddenTarget_$i'),
                    width: height,
                    height: height,
                    padding: EdgeInsets.all(height * 0.12),
                    decoration: BoxDecoration(
                      color: done ? palette.correctFill : palette.cardFill,
                      borderRadius: BorderRadius.circular(height * 0.18),
                      border: Border.all(
                        color: done
                            ? palette.correctBorder
                            : current
                            ? tokens.primary
                            : palette.outline ?? palette.cardBorder,
                        width: current || done
                            ? max(2.5, height * 0.05)
                            : max(1.5, height * 0.015),
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Center(
                          child: ItemPicture(
                            item: item,
                            size: height * 0.76,
                            assetRoot: props.assetRoot,
                          ),
                        ),
                        if (done)
                          PositionedDirectional(
                            top: -height * 0.12,
                            end: -height * 0.12,
                            child: Icon(
                              Icons.check_circle_rounded,
                              key: Key('hiddenFound_$i'),
                              color: palette.correctBadge,
                              size: height * 0.34,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
