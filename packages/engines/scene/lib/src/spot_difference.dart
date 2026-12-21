import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_board.dart';

/// Kinds of difference between the two pictures.
enum DifferenceKind {
  /// Another item in the same place.
  swap,

  /// The item is not there.
  missing,

  /// The same shape in another colour (items that differ only in their
  /// `color` tag).
  recolor,
}

/// One pair of pictures and its differences. The board is shared by the
/// trials played on it and remembers which differences were found; only
/// [SpotDifferencePreset.evaluate] writes it (once per attempt).
class DifferenceBoard {
  DifferenceBoard({
    required this.boardIndex,
    required List<ScenePlacement> original,
    required Map<String, String?> changes,
    required Map<String, DifferenceKind> kinds,
  }) : original = List.unmodifiable(original),
       changes = Map.unmodifiable(changes),
       kinds = Map.unmodifiable(kinds);

  final int boardIndex;

  /// The original picture (start edge or top).
  final List<ScenePlacement> original;

  /// Place → item in the changed picture (null = missing). Differences are
  /// in place order.
  final Map<String, String?> changes;
  final Map<String, DifferenceKind> kinds;

  final List<String> _found = [];

  /// Places of the differences found so far, in the order found.
  List<String> get found => List.unmodifiable(_found);

  bool isDifference(String placementId) => changes.containsKey(placementId);

  bool isFound(String placementId) => _found.contains(placementId);

  /// Differences not found yet, in place order.
  List<String> get unfound => [
    for (final id in changes.keys)
      if (!_found.contains(id)) id,
  ];

  /// Records a found difference (preset only).
  void markFound(String placementId) {
    if (!_found.contains(placementId)) _found.add(placementId);
  }

  ScenePlacement placement(String id) =>
      original.firstWhere((p) => p.placementId == id);

  /// The changed picture: the same places, with the changes applied.
  List<ScenePlacement> get changed => [
    for (final p in original)
      changes.containsKey(p.placementId) && changes[p.placementId] != null
          ? p.withItem(changes[p.placementId]!)
          : p,
  ];
}

/// One trial = finding one difference, any order: trial k ends when the
/// k-th difference is found.
class SpotDifferenceTrial extends Trial {
  const SpotDifferenceTrial({required this.board, required this.index});

  final DifferenceBoard board;
  final int index;

  /// The difference found in this trial; before it is found, the one the
  /// hints point at.
  String get placementId {
    final found = board.found;
    return index < found.length ? found[index] : board.unfound.first;
  }

  @override
  String get itemId => board.placement(placementId).itemId;
}

/// ENG.SPOT_DIFFERENCE (catalog §4.2 #23, family F4 Scene, BK-085): two
/// pictures composed of the same items; the child taps the differences.
class SpotDifferencePreset extends EnginePreset<SpotDifferenceTrial> {
  const SpotDifferencePreset();

  static final EngineId id = EngineId('ENG.SPOT_DIFFERENCE');

  /// A tap on something that is the same in both pictures (count only).
  static const String missTap = 'miss_tap';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F4_SCENE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.DSC'), SkillId('ATT.VIS')};

  /// `engineParams`: items per picture, differences per pair and the
  /// kinds of difference allowed (default all).
  static ({int itemCount, int differenceCount, List<DifferenceKind> kinds})
  params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final itemCount = r.integer('itemCount', min: 4, max: 12);
    final differenceCount = r.integer('differenceCount', min: 1, max: 5);
    if (differenceCount >= itemCount) {
      throw r.error('differenceCount', 'must be smaller than itemCount');
    }
    final kinds = <DifferenceKind>[];
    if (r.has('changes')) {
      final raw = r.list('changes', minLength: 1);
      for (var i = 0; i < raw.length; i++) {
        final kind = DifferenceKind.values.where((k) => k.name == raw[i]);
        if (kind.isEmpty) {
          throw ActivityDataException(
            '${r.path('changes')}[$i]',
            'expected swap, missing or recolor',
          );
        }
        if (kinds.contains(kind.single)) {
          throw ActivityDataException(
            '${r.path('changes')}[$i]',
            'duplicate change',
          );
        }
        kinds.add(kind.single);
      }
    } else {
      kinds.addAll(DifferenceKind.values);
    }
    return (
      itemCount: itemCount,
      differenceCount: differenceCount,
      kinds: List.unmodifiable(kinds),
    );
  }

  /// An item that differs from [item] only in its `color` tag.
  static ContentItem? recolorOf(ContentItem item, List<ContentItem> pool) {
    if (!item.tags.containsKey('color')) return null;
    for (final other in pool) {
      if (other.itemId == item.itemId) continue;
      final keys = {...item.tags.keys, ...other.tags.keys};
      if (other.tags['color'] != item.tags['color'] &&
          keys.every((k) => k == 'color' || item.tags[k] == other.tags[k])) {
        return other;
      }
    }
    return null;
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = scenePool(config, content);
    final needed =
        p.itemCount + (p.kinds.contains(DifferenceKind.swap) ? 1 : 0);
    if (pool.length < needed) {
      throw ActivityDataException(
        'engineParams.itemCount',
        'needs $needed different items, the content has ${pool.length}',
      );
    }
    if (p.kinds.length == 1 &&
        p.kinds.single == DifferenceKind.recolor &&
        pool.where((i) => recolorOf(i, pool) != null).length <
            p.differenceCount) {
      throw ActivityDataException(
        'engineParams.changes',
        'recolor needs items that differ only in their "color" tag',
      );
    }
    if (config.questionCount % p.differenceCount != 0) {
      throw ActivityDataException(
        'questionCount',
        'one trial is one difference: expected a multiple of '
            'differenceCount (${p.differenceCount})',
      );
    }
  }

  @override
  List<SpotDifferenceTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = scenePool(config, content);
    final trials = <SpotDifferenceTrial>[];
    final boards = config.questionCount ~/ p.differenceCount;
    for (var b = 0; b < boards; b++) {
      final shuffled = pool.toList()..shuffle(random);
      if (p.kinds.length == 1 && p.kinds.single == DifferenceKind.recolor) {
        // Only recolouring: items that can change colour come first.
        final can = shuffled.where((i) => recolorOf(i, pool) != null);
        final cannot = shuffled.where((i) => recolorOf(i, pool) == null);
        final ordered = [
          ...can.take(p.differenceCount),
          ...[...can.skip(p.differenceCount), ...cannot]..shuffle(random),
        ];
        shuffled
          ..clear()
          ..addAll(ordered);
      }
      final items = shuffled.take(p.itemCount).toList();
      final spare = shuffled.skip(p.itemCount).toList();
      final places = scatterPlaces(items.length, random);
      final original = [
        for (var i = 0; i < items.length; i++)
          ScenePlacement(
            placementId: 'b${b}_p$i',
            itemId: items[i].itemId,
            x: places[i].x,
            y: places[i].y,
            size: places[i].size,
          ),
      ];
      final order = [for (var i = 0; i < items.length; i++) i]..shuffle(random);
      final changes = <String, String?>{};
      final kinds = <String, DifferenceKind>{};
      for (final i in order) {
        if (changes.length == p.differenceCount) break;
        final item = items[i];
        final options = <(DifferenceKind, String?)>[
          if (p.kinds.contains(DifferenceKind.missing))
            (DifferenceKind.missing, null),
          if (p.kinds.contains(DifferenceKind.swap) && spare.isNotEmpty)
            (DifferenceKind.swap, spare[random.nextInt(spare.length)].itemId),
          if (p.kinds.contains(DifferenceKind.recolor))
            if (recolorOf(item, pool) case final other?)
              (DifferenceKind.recolor, other.itemId),
        ];
        if (options.isEmpty) continue;
        final pick = options[random.nextInt(options.length)];
        changes[original[i].placementId] = pick.$2;
        kinds[original[i].placementId] = pick.$1;
        if (pick.$1 == DifferenceKind.swap) {
          spare.remove(content.item(pick.$2!));
        }
      }
      // Differences in place order (stable hints).
      final sorted = Map.fromEntries(
        original
            .where((pl) => changes.containsKey(pl.placementId))
            .map((pl) => MapEntry(pl.placementId, changes[pl.placementId])),
      );
      final board = DifferenceBoard(
        boardIndex: b,
        original: original,
        changes: sorted,
        kinds: kinds,
      );
      for (var k = 0; k < sorted.length; k++) {
        trials.add(SpotDifferenceTrial(board: board, index: k));
      }
    }
    return trials;
  }

  @override
  TrialResponse evaluate(SpotDifferenceTrial trial, String optionId) {
    final board = trial.board;
    if (board.isDifference(optionId) && !board.isFound(optionId)) {
      board.markFound(optionId);
      return const TrialResponse.correct();
    }
    return const TrialResponse.incorrect(missTap);
  }

  @override
  String answerOf(SpotDifferenceTrial trial) => trial.board.unfound.isEmpty
      ? trial.placementId
      : trial.board.unfound.first;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      SpotDifferencePlayArea(props: props);
}

/// The original picture at the start edge (right in Arabic) and the
/// changed one next to it; stacked (original on top) when the area is
/// too narrow for both side by side. A tap on either picture counts.
class SpotDifferencePlayArea extends StatelessWidget {
  const SpotDifferencePlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Gap between the pictures, as a share of a picture's width.
  static const double gapShare = 0.05;

  /// Width of each picture and whether they are side by side.
  static ({double width, bool sideBySide}) layoutFor(Size area) {
    final side = min(area.width / (2 + gapShare), area.height * sceneAspect);
    final stacked = min(area.width, area.height / (2 + gapShare) * sceneAspect);
    return side >= stacked
        ? (width: side, sideBySide: true)
        : (width: stacked, sideBySide: false);
  }

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as SpotDifferenceTrial;
    final board = trial.board;
    final open = sceneOpen(props);
    // During "right" feedback the new difference is already on the board.
    final answer = props.phase == RunnerPhase.feedbackCorrect
        ? trial.placementId
        : (board.unfound.isEmpty ? trial.placementId : board.unfound.first);
    SceneMark mark(ScenePlacement p, {required bool changed}) {
      if (board.isFound(p.placementId)) return SceneMark.found;
      final m = ladderMark(props, p, answer);
      // The ring and the glow are drawn on the changed picture only.
      if (!changed && (m == SceneMark.ring || m == SceneMark.modelled)) {
        return SceneMark.normal;
      }
      return m;
    }

    VoidCallback? tap(ScenePlacement p) => open && !board.isFound(p.placementId)
        ? () => props.onChoose(p.placementId)
        : null;
    final spotlight = props.hintLevel >= 2 && open
        ? board.placement(answer).quadrant
        : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final l = layoutFor(constraints.biggest);
        final gap = l.width * gapShare;
        final originalPanel = ScenePanel(
          key: const Key('differenceOriginal'),
          props: props,
          placements: board.original,
          width: l.width,
          markOf: (p) => mark(p, changed: false),
          onTap: tap,
          spotlightQuadrant: spotlight,
        );
        final changedPanel = ScenePanel(
          key: const Key('differenceChanged'),
          props: props,
          placements: board.changed,
          width: l.width,
          markOf: (p) => mark(p, changed: true),
          onTap: tap,
          showItem: (p) =>
              !(board.isDifference(p.placementId) &&
                  board.changes[p.placementId] == null),
          spotlightQuadrant: spotlight,
        );
        final children = [
          originalPanel,
          SizedBox(width: gap, height: gap),
          changedPanel,
        ];
        return Center(
          child: l.sideBySide
              ? Row(mainAxisSize: MainAxisSize.min, children: children)
              : Column(mainAxisSize: MainAxisSize.min, children: children),
        );
      },
    );
  }
}
