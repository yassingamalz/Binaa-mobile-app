import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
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
  List<ScenePlacement> get changed => applyChanges(original);

  /// [places] with the changed items (a missing one keeps its place).
  List<ScenePlacement> applyChanges(List<ScenePlacement> places) => [
    for (final p in places)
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
      final (:changes, :kinds) = _changes(
        original,
        items,
        spare,
        pool,
        p.kinds,
        p.differenceCount,
        random,
      );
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

  /// [count] differences of [original]. Two of them never look like one
  /// thing that moved (BK-148, C99): a new thing is never one of the first
  /// picture or one of the other new things, and it shares neither shape
  /// nor colour with what was in another changed place. Where the pictures
  /// leave no choice that last rule holds only for things that went away,
  /// then not at all. Places far from each other come first.
  static ({Map<String, String?> changes, Map<String, DifferenceKind> kinds})
  _changes(
    List<ScenePlacement> original,
    List<ContentItem> items,
    List<ContentItem> spare,
    List<ContentItem> pool,
    List<DifferenceKind> allowed,
    int count,
    Random random,
  ) {
    final here = {for (final i in items) i.itemId};
    final changes = <String, String?>{};
    final kinds = <String, DifferenceKind>{};
    final came = <ContentItem>[];
    final done = <int>[];

    double apart(int i) => done.isEmpty
        ? 0
        : [
            for (final d in done)
              sqrt(
                pow((original[i].x - original[d].x) * sceneAspect, 2) +
                    pow(original[i].y - original[d].y, 2),
              ),
          ].reduce(min);

    for (final rule in [2, 1, 0]) {
      final left = [
        for (var i = 0; i < items.length; i++)
          if (!done.contains(i)) i,
      ]..shuffle(random);
      while (changes.length < count && left.isNotEmpty) {
        left.sort((a, b) => apart(b).compareTo(apart(a)));
        final i = left.removeAt(0);
        final item = items[i];
        // What was in the other changed places and must not come back.
        final gone = [
          for (final d in done)
            if (rule == 2 ||
                (rule == 1 && changes[original[d].placementId] == null))
              items[d],
        ];
        bool fits(ContentItem other) =>
            !came.any((c) => c.itemId == other.itemId) &&
            !gone.any((g) => _looksLike(g, other));
        final fresh = rule == 0 || !came.any((c) => _looksLike(item, c));
        final swaps = [
          for (final s in spare)
            if (fits(s) && (rule < 2 || fresh)) s,
        ];
        final other = recolorOf(item, pool);
        final options = <(DifferenceKind, ContentItem?)>[
          if (allowed.contains(DifferenceKind.missing) && fresh)
            (DifferenceKind.missing, null),
          if (allowed.contains(DifferenceKind.swap) && swaps.isNotEmpty)
            (DifferenceKind.swap, swaps[random.nextInt(swaps.length)]),
          if (allowed.contains(DifferenceKind.recolor) && other != null)
            if ((rule == 0 || !here.contains(other.itemId)) &&
                fits(other) &&
                (rule < 2 || fresh))
              (DifferenceKind.recolor, other),
        ];
        if (options.isEmpty) continue;
        final (kind, result) = options[random.nextInt(options.length)];
        final id = original[i].placementId;
        changes[id] = result?.itemId;
        kinds[id] = kind;
        done.add(i);
        if (result != null) {
          came.add(result);
          spare.remove(result);
        }
      }
    }
    return (changes: changes, kinds: kinds);
  }

  /// Same picture, same shape or same colour.
  static bool _looksLike(ContentItem a, ContentItem b) =>
      a.itemId == b.itemId ||
      [
        'shape',
        'color',
      ].any((t) => a.tags[t] != null && a.tags[t] == b.tags[t]);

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
/// too narrow for both side by side. A tap on either picture counts, and
/// marks and hints show in both. Between them one circle per difference
/// fills as it is found, so the child sees how many are left.
class SpotDifferencePlayArea extends StatelessWidget {
  const SpotDifferencePlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Size of each picture, whether they are side by side, and the size of
  /// a counter circle in the gap between them.
  static ({Size panel, bool sideBySide, double dot, double gap}) layoutFor(
    Size area,
  ) {
    final dot = (area.shortestSide * 0.14).clamp(18.0, 36.0);
    final gap = dot * 1.8;
    // The arrangement whose pictures are nearer to a scene's shape wins.
    final beside = Size(max(0, (area.width - gap) / 2), area.height);
    final stacked = Size(area.width, max(0, (area.height - gap) / 2));
    final sideBySide =
        min(beside.width, beside.height * sceneAspect) >=
        min(stacked.width, stacked.height * sceneAspect);
    return (
      panel: sideBySide ? beside : stacked,
      sideBySide: sideBySide,
      dot: dot,
      gap: gap,
    );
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
    SceneMark mark(ScenePlacement p) => board.isFound(p.placementId)
        ? SceneMark.found
        : ladderMark(props, p, answer);

    VoidCallback? tap(ScenePlacement p) => open && !board.isFound(p.placementId)
        ? () => props.onChoose(p.placementId)
        : null;
    final l10n = AppLocalizations.of(context);
    String number(int n) => formatNumeral(n, eastern: props.easternNumerals);
    return LayoutBuilder(
      builder: (context, constraints) {
        final l = layoutFor(constraints.biggest);
        // Laid out once: both pictures have every thing in the same place.
        final fit = fitScene(
          board.original,
          panel: l.panel,
          keep: board.changes.keys.toSet(),
          comfortable: BinaaSizes.childTouchTarget,
        );
        final spotlight = props.hintLevel >= 2 && open
            ? fit.placement(answer).quadrant
            : null;
        ScenePanel picture(Key key, SceneFit places, {bool changed = false}) =>
            ScenePanel(
              key: key,
              props: props,
              fit: places,
              size: l.panel,
              markOf: mark,
              onTap: tap,
              showItem: (p) =>
                  !changed ||
                  !board.isDifference(p.placementId) ||
                  board.changes[p.placementId] != null,
              spotlightQuadrant: spotlight,
            );
        final children = [
          picture(const Key('differenceOriginal'), fit),
          SizedBox(
            width: l.sideBySide ? l.gap : null,
            height: l.sideBySide ? null : l.gap,
            child: Center(
              child: CounterDots(
                key: const Key('differenceCounter'),
                total: board.changes.length,
                done: board.found.length,
                dotSize: l.dot,
                axis: l.sideBySide ? Axis.vertical : Axis.horizontal,
                ticks: true,
                semanticLabel: l10n.playDifferencesFound(
                  number(board.found.length),
                  number(board.changes.length),
                ),
              ),
            ),
          ),
          picture(
            const Key('differenceChanged'),
            SceneFit(
              places: board.applyChanges(fit.places),
              touch: fit.touch,
              rows: fit.rows,
            ),
            changed: true,
          ),
        ];
        return l.sideBySide
            ? Row(children: children)
            : Column(children: children);
      },
    );
  }
}
