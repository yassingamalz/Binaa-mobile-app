import 'dart:async';
import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One card of a memory board: half of a pair.
class MemoryCard {
  const MemoryCard(this.cardId, this.itemId);

  /// Card ID, `b<board>_c<index>` (index in reading order).
  final String cardId;

  /// The item on the face of the card (two cards per item).
  final String itemId;
}

/// One memory board: `2 × pairCount` cards, face down, in reading order.
///
/// The board is shared by the trials it is played in and remembers which
/// pairs were found and which wrong pairs were turned. Only
/// [MemoryCardsPreset.evaluate] writes it (once per attempt, called by
/// the runner); the play area reads it.
class MemoryBoard {
  MemoryBoard({
    required this.boardIndex,
    required List<MemoryCard> cards,
    this.flipBackDelay = Duration.zero,
  }) : cards = List.unmodifiable(cards);

  final int boardIndex;

  /// How long two different cards stay face up (`flipBackDelayMs`).
  final Duration flipBackDelay;

  /// The cards in reading order (the first is at the start edge).
  final List<MemoryCard> cards;

  final List<String> _found = [];
  final Set<String> _misses = {};

  int get pairCount => cards.length ~/ 2;

  /// Items of the pairs found so far, in the order they were found.
  List<String> get foundItems => List.unmodifiable(_found);

  bool isFound(String itemId) => _found.contains(itemId);

  MemoryCard? card(String cardId) {
    for (final c in cards) {
      if (c.cardId == cardId) return c;
    }
    return null;
  }

  /// The two cards of [itemId], in card order.
  List<MemoryCard> pairOf(String itemId) => [
    for (final c in cards)
      if (c.itemId == itemId) c,
  ];

  /// Items of the pairs not found yet, in the order of their first card.
  List<String> get unfoundItems {
    final out = <String>[];
    for (final c in cards) {
      if (!_found.contains(c.itemId) && !out.contains(c.itemId)) {
        out.add(c.itemId);
      }
    }
    return out;
  }
}

/// One trial of "Memory matching cards" = **finding one pair** (BK-058).
///
/// A board of `pairCount` pairs is played as `pairCount` trials: trial k
/// ends when the k-th pair is found (any pair: the child chooses the
/// order). Every two cards turned are one attempt: a pair is right, two
/// different cards are `mismatch` (or `repeat_mismatch` when the same
/// wrong two were turned before on this board). So `attempts` of a
/// trial = turns of two cards until a pair was found, and `itemId` is the
/// item of the pair found.
class MemoryCardsTrial extends Trial {
  const MemoryCardsTrial({required this.board, required this.pairIndex});

  final MemoryBoard board;

  /// Which pair of the board this trial finds (0 = the first found).
  final int pairIndex;

  /// The item of the pair found in this trial; before it is found, the
  /// pair the hints point at.
  @override
  String get itemId {
    final found = board.foundItems;
    return pairIndex < found.length
        ? found[pairIndex]
        : board.unfoundItems.first;
  }
}

/// ENG.MEMORY_CARDS (catalog §4.2 #1, family F2 Pairing, BK-058): cards
/// face down; the child turns two at a time to find the pairs. No time
/// pressure, no score, no lost points: two different cards turn back
/// calmly and the child goes on.
class MemoryCardsPreset extends EnginePreset<MemoryCardsTrial> {
  const MemoryCardsPreset();

  static final EngineId id = EngineId('ENG.MEMORY_CARDS');

  /// Two different cards were turned (catalog §4.2 #1).
  static const String mismatch = 'mismatch';

  /// The same two different cards were turned again on this board.
  static const String repeatMismatch = 'repeat_mismatch';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F2_PAIRING';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.MEM'), SkillId('VIS.MEM')};

  /// Option ID of turning [first], then [second].
  static String pairOption(String first, String second) => '$first+$second';

  /// The two card IDs of [optionId], or null when it is not a pair.
  static (String, String)? cardsOf(String optionId) {
    final parts = optionId.split('+');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return null;
    }
    return (parts[0], parts[1]);
  }

  /// `engineParams` read from the activity: pairs per board, pair type
  /// (only `identical` for now) and how long two different cards stay
  /// face up before they turn back.
  static ({int pairCount, int flipBackDelayMs}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final type = r.optString('pairType');
    if (type != null && type != 'identical') {
      throw r.error('pairType', 'only "identical" is supported');
    }
    return (
      pairCount: r.integer('pairCount', min: 2, max: 8),
      flipBackDelayMs: r.integer('flipBackDelayMs', min: 0, max: 5000),
    );
  }

  static List<ContentItem> _pool(ActivityConfig config, ContentSet content) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags)) item,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content);
    if (pool.length < p.pairCount) {
      throw ActivityDataException(
        'engineParams.pairCount',
        'needs ${p.pairCount} different items, the content has '
            '${pool.length}',
      );
    }
    if (config.questionCount % p.pairCount != 0) {
      throw ActivityDataException(
        'questionCount',
        'one trial is one pair: expected a multiple of pairCount '
            '(${p.pairCount})',
      );
    }
  }

  @override
  List<MemoryCardsTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content);
    final trials = <MemoryCardsTrial>[];
    final boards = config.questionCount ~/ p.pairCount;
    for (var b = 0; b < boards; b++) {
      final items = _pickItems(pool, p.pairCount, random);
      final faces = [
        for (final i in items) ...[i.itemId, i.itemId],
      ]..shuffle(random);
      final board = MemoryBoard(
        boardIndex: b,
        flipBackDelay: Duration(milliseconds: p.flipBackDelayMs),
        cards: [
          for (var c = 0; c < faces.length; c++)
            MemoryCard('b${b}_c$c', faces[c]),
        ],
      );
      for (var k = 0; k < p.pairCount; k++) {
        trials.add(MemoryCardsTrial(board: board, pairIndex: k));
      }
    }
    return trials;
  }

  /// [count] different items that look as different as the content
  /// allows: each pick shares the fewest tag values (shape, colour …)
  /// with the items already picked.
  static List<ContentItem> _pickItems(
    List<ContentItem> pool,
    int count,
    Random random,
  ) {
    final left = pool.toList()..shuffle(random);
    final picked = <ContentItem>[];
    int shared(ContentItem item) {
      var n = 0;
      for (final p in picked) {
        for (final e in item.tags.entries) {
          if (p.tags[e.key] == e.value) n++;
        }
      }
      return n;
    }

    while (picked.length < count) {
      var best = left.first;
      var bestShared = shared(best);
      for (final item in left.skip(1)) {
        final s = shared(item);
        if (s < bestShared) {
          best = item;
          bestShared = s;
        }
      }
      picked.add(best);
      left.remove(best);
    }
    return picked;
  }

  /// Judges two turned cards and records the result on the board (see
  /// [MemoryCardsTrial]).
  @override
  TrialResponse evaluate(MemoryCardsTrial trial, String optionId) {
    final board = trial.board;
    final ids = cardsOf(optionId);
    final a = ids == null ? null : board.card(ids.$1);
    final b = ids == null ? null : board.card(ids.$2);
    if (a == null || b == null || a.cardId == b.cardId) {
      return const TrialResponse.incorrect(mismatch);
    }
    if (a.itemId == b.itemId) {
      if (board.isFound(a.itemId)) {
        return const TrialResponse.incorrect(mismatch);
      }
      board._found.add(a.itemId);
      return const TrialResponse.correct();
    }
    final key = ([a.cardId, b.cardId]..sort()).join('+');
    return TrialResponse.incorrect(
      board._misses.add(key) ? mismatch : repeatMismatch,
    );
  }

  /// The first pair not found yet (in card order): the pair the engine
  /// shows at hint level 4 when no card is open.
  @override
  String answerOf(MemoryCardsTrial trial) {
    final pair = trial.board.pairOf(trial.board.unfoundItems.first);
    return pairOption(pair[0].cardId, pair[1].cardId);
  }

  /// How [card] looks for [props] and the play area's own state: the
  /// cards the child has open ([open]), the two different cards still
  /// shown after a wrong attempt ([shown]) and the pair the hints point
  /// at ([hintItem], null without hints).
  ///
  /// Hint ladder (§2.7): 1 replay (player); 2 the cards of the hint pair
  /// glow face down (the partner of an open card, else the first pair
  /// left); 3 the other pairs fade except one; 4 the hint pair turns
  /// face up with the glow and the child taps its two cards.
  static MemoryCardView cardView(
    PlayAreaProps props,
    MemoryCard card, {
    List<String> open = const [],
    List<String> shown = const [],
    String? hintItem,
  }) {
    final trial = props.trial as MemoryCardsTrial;
    final board = trial.board;
    final phase = props.phase;
    final found = board.foundItems;
    if (found.contains(card.itemId)) {
      final justFound =
          phase == RunnerPhase.feedbackCorrect &&
          trial.pairIndex < found.length &&
          found[trial.pairIndex] == card.itemId;
      return MemoryCardView(
        faceUp: true,
        state: justFound ? AnswerCardState.correct : AnswerCardState.normal,
      );
    }
    if (phase == RunnerPhase.modelling) {
      return card.itemId == hintItem
          ? const MemoryCardView(
              faceUp: true,
              state: AnswerCardState.modelled,
              tappable: true,
            )
          : const MemoryCardView(faceUp: false, state: AnswerCardState.dimmed);
    }
    if (shown.contains(card.cardId)) {
      return MemoryCardView(
        faceUp: true,
        state: phase == RunnerPhase.feedbackTryAgain
            ? AnswerCardState.tryAgain
            : AnswerCardState.normal,
      );
    }
    if (open.contains(card.cardId)) {
      return const MemoryCardView(faceUp: true, state: AnswerCardState.normal);
    }
    final play = phase == RunnerPhase.play;
    final level = props.hintLevel;
    if (hintItem != null && level >= 2 && card.itemId == hintItem) {
      return MemoryCardView(
        faceUp: false,
        state: AnswerCardState.normal,
        glow: true,
        tappable: play,
      );
    }
    if (hintItem != null && level >= 3) {
      final keep = [
        for (final i in board.unfoundItems)
          if (i != hintItem) i,
      ].firstOrNull;
      if (card.itemId != keep) {
        return MemoryCardView(
          faceUp: false,
          state: AnswerCardState.dimmed,
          tappable: play,
        );
      }
    }
    return MemoryCardView(
      faceUp: false,
      state: AnswerCardState.normal,
      tappable: play,
    );
  }

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      MemoryCardsPlayArea(props: props);
}

/// How one memory card looks.
@immutable
class MemoryCardView {
  const MemoryCardView({
    required this.faceUp,
    required this.state,
    this.glow = false,
    this.tappable = false,
  });

  final bool faceUp;

  /// State of the face (face up) or the fade (face down: normal or
  /// dimmed).
  final AnswerCardState state;

  /// The back glows (hint level 2 and 3).
  final bool glow;

  /// A tap turns the card.
  final bool tappable;

  @override
  bool operator ==(Object other) =>
      other is MemoryCardView &&
      other.faceUp == faceUp &&
      other.state == state &&
      other.glow == glow &&
      other.tappable == tappable;

  @override
  int get hashCode => Object.hash(faceUp, state, glow, tappable);

  @override
  String toString() =>
      'MemoryCardView(${faceUp ? 'up' : 'down'}, ${state.name}'
      '${glow ? ', glow' : ''}${tappable ? ', tappable' : ''})';
}

/// The memory board: cards in a grid, the first card at the start edge
/// (right in Arabic). The grid is the one that gives the largest cards
/// (e.g. 4 × 2 for 8 cards in landscape); cards keep the preferred size
/// (D61), shrink only to fit and never go below 64 dp.
///
/// The child taps a card to turn it, then a second one. Both stay face
/// up while the player gives feedback: a pair stays face up; two
/// different cards turn back after `flipBackDelayMs` once the board is
/// open again (or at once when the child taps another card). The turn is
/// a short flip, instant in low-stimulation mode and with reduced motion.
class MemoryCardsPlayArea extends StatefulWidget {
  const MemoryCardsPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest card (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between cards, as a share of the card.
  static const double gapShare = 0.12;

  /// Card size and grid for [count] cards in [area]: the grid that gives
  /// the larger cards, at most [target], at least [minCard].
  static ({double size, int columns, int rows}) gridFor(
    Size area,
    int count,
    double target,
  ) {
    var best = (size: -1.0, columns: count, rows: 1);
    for (var columns = 1; columns <= count; columns++) {
      final rows = (count + columns - 1) ~/ columns;
      if ((rows - 1) * columns >= count) continue;
      final size = min(
        target,
        min(
          area.width / (columns + (columns - 1) * gapShare),
          area.height / (rows + (rows - 1) * gapShare),
        ),
      );
      final even = count % columns == 0;
      final bestEven = count % best.columns == 0;
      if (size > best.size + 0.5 ||
          (size > best.size - 0.5 && even && !bestEven)) {
        best = (size: size, columns: columns, rows: rows);
      }
    }
    return (
      size: max(minCard, best.size),
      columns: best.columns,
      rows: best.rows,
    );
  }

  @override
  State<MemoryCardsPlayArea> createState() => _MemoryCardsPlayAreaState();
}

class _MemoryCardsPlayAreaState extends State<MemoryCardsPlayArea> {
  /// Cards the child turned in this attempt (0 or 1; 2 only for a frame).
  final List<String> _open = [];

  /// Two different cards still face up after a wrong attempt.
  List<String> _shown = const [];

  /// [_shown] waits for this before it turns back.
  bool _delayDone = true;
  Timer? _flipBack;

  /// The pair the hints point at in this trial.
  String? _hintItem;

  PlayAreaProps get props => widget.props;
  MemoryCardsTrial get _trial => props.trial as MemoryCardsTrial;

  bool get _isOpen =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  @override
  void initState() {
    super.initState();
    _syncHint();
  }

  @override
  void didUpdateWidget(MemoryCardsPlayArea old) {
    super.didUpdateWidget(old);
    final before = old.props.trial as MemoryCardsTrial;
    if (!identical(before.board, _trial.board)) {
      _flipBack?.cancel();
      _open.clear();
      _shown = const [];
      _delayDone = true;
    }
    if (!identical(before, _trial)) {
      _open.clear();
      _hintItem = null;
    }
    _syncHint();
    if (props.phase == RunnerPhase.modelling) {
      // The engine shows the answer: other cards turn back now.
      _shown = const [];
      _open.removeWhere((id) => _trial.board.card(id)?.itemId != _hintItem);
    }
    _closeShownIfDue();
  }

  @override
  void dispose() {
    _flipBack?.cancel();
    super.dispose();
  }

  String _hintItemFor() {
    final board = _trial.board;
    for (final id in _open) {
      final item = board.card(id)?.itemId;
      if (item != null && !board.isFound(item)) return item;
    }
    return board.unfoundItems.first;
  }

  void _syncHint() {
    if (props.hintLevel > 0 && _hintItem == null) {
      final board = _trial.board;
      if (board.unfoundItems.isNotEmpty) _hintItem = _hintItemFor();
    }
  }

  void _closeShownIfDue() {
    if (_shown.isNotEmpty && _delayDone && props.phase == RunnerPhase.play) {
      _shown = const [];
    }
  }

  void _turn(MemoryCard card) {
    if (!_isOpen) return;
    final board = _trial.board;
    if (board.isFound(card.itemId) || _open.contains(card.cardId)) return;
    if (props.phase == RunnerPhase.modelling && card.itemId != _hintItem) {
      return;
    }
    setState(() {
      if (_shown.isNotEmpty) {
        // The child goes on: the two different cards turn back now.
        _flipBack?.cancel();
        _shown = const [];
        _delayDone = true;
      }
      _open.add(card.cardId);
    });
    if (_open.length < 2) return;
    final first = _open[0];
    final second = _open[1];
    final same = board.card(first)!.itemId == board.card(second)!.itemId;
    // A pair stays face up because the board records it (evaluate);
    // two different cards stay up as [_shown] until they turn back.
    setState(_open.clear);
    if (!same) {
      setState(() {
        _shown = [first, second];
        _delayDone = false;
      });
      _flipBack?.cancel();
      _flipBack = Timer(board.flipBackDelay, () {
        if (!mounted) return;
        setState(() {
          _delayDone = true;
          _closeShownIfDue();
        });
      });
    }
    props.onChoose(MemoryCardsPreset.pairOption(first, second));
  }

  @override
  Widget build(BuildContext context) {
    final board = _trial.board;
    final tokens = BenaaTokens.of(context);
    final animate =
        tokens.idleAnimations && !MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = MemoryCardsPlayArea.gridFor(
          constraints.biggest,
          board.cards.length,
          props.targetSize,
        );
        final size = grid.size;
        // Shrink the gaps (never the cards) when the grid is tight.
        final gapW = grid.columns < 2
            ? 0.0
            : min(
                size * MemoryCardsPlayArea.gapShare,
                max(
                  0.0,
                  (constraints.maxWidth - grid.columns * size) /
                      (grid.columns - 1),
                ),
              );
        final gapH = grid.rows < 2
            ? 0.0
            : min(
                size * MemoryCardsPlayArea.gapShare,
                max(
                  0.0,
                  (constraints.maxHeight - grid.rows * size) / (grid.rows - 1),
                ),
              );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < grid.rows; r++) ...[
                if (r > 0) SizedBox(height: gapH),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (
                      var c = r * grid.columns;
                      c < min(board.cards.length, (r + 1) * grid.columns);
                      c++
                    ) ...[
                      if (c > r * grid.columns) SizedBox(width: gapW),
                      _card(board.cards[c], size, animate),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _card(MemoryCard card, double size, bool animate) {
    final item = props.content.item(card.itemId);
    final view = MemoryCardsPreset.cardView(
      props,
      card,
      open: _open,
      shown: _shown,
      hintItem: _hintItem,
    );
    final onTap = view.tappable && _isOpen ? () => _turn(card) : null;
    final backLabel = props.strings.has(MemoryCardBack.labelKey)
        ? props.strings.text(MemoryCardBack.labelKey)
        : '';
    return SizedBox.square(
      key: Key('memoryCard_${card.cardId}'),
      dimension: size,
      child: FlipCard(
        faceUp: view.faceUp,
        animate: animate,
        front: AnswerCard(
          size: size,
          state: view.state,
          semanticLabel: props.strings.text(item.labelKey),
          onTap: view.faceUp ? onTap : null,
          child: ItemPicture(
            item: item,
            size: size,
            assetRoot: props.assetRoot,
          ),
        ),
        back: MemoryCardBack(
          size: size,
          glow: view.glow,
          dimmed: view.state == AnswerCardState.dimmed,
          semanticLabel: backLabel,
          onTap: view.faceUp ? null : onTap,
        ),
      ),
    );
  }
}

/// Turns between [back] and [front] with a short flip around the
/// vertical axis; instant when [animate] is false (low-stimulation mode,
/// reduced motion).
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.faceUp,
    required this.animate,
    required this.front,
    required this.back,
  });

  final bool faceUp;
  final bool animate;
  final Widget front;
  final Widget back;

  /// Length of one turn.
  static const Duration duration = BenaaMotion.medium;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: FlipCard.duration,
    value: widget.faceUp ? 1 : 0,
  );

  @override
  void didUpdateWidget(FlipCard old) {
    super.didUpdateWidget(old);
    if (old.faceUp == widget.faceUp) return;
    final to = widget.faceUp ? 1.0 : 0.0;
    if (widget.animate) {
      _turn.animateTo(to, curve: BenaaMotion.standard);
    } else {
      _turn.value = to;
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _turn,
      builder: (context, _) {
        final t = _turn.value;
        final showFront = t >= 0.5;
        final angle = showFront ? (1 - t) * pi : t * pi;
        final face = showFront ? widget.front : widget.back;
        if (t == 0 || t == 1) return face;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(showFront ? -angle : angle),
          child: face,
        );
      },
    );
  }
}

/// The back of a memory card: a purple card with a star (reference
/// C03_01), painted with the play palette of the mode. A hint makes it
/// glow; a fade makes it pale.
class MemoryCardBack extends StatelessWidget {
  const MemoryCardBack({
    super.key,
    required this.size,
    required this.semanticLabel,
    required this.onTap,
    this.glow = false,
    this.dimmed = false,
  });

  /// Key of the card's name for screen readers in the activity texts.
  static const String labelKey = 'cardBack';

  final double size;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool glow;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    final s = size;
    final hc = palette.outline != null;
    final top = palette.itemColor('purple');
    final bottom = palette.ribbon;
    final Color border = glow
        ? (hc ? palette.star : palette.hintGlow)
        : (hc ? palette.cardFill : palette.dotTodo);
    final borderWidth = glow
        ? max(3.0, s * 0.045)
        : max(hc ? 3.0 : 2.0, s * (hc ? 0.035 : 0.03));
    final starColor = hc
        ? palette.star
        : palette.cardFill.withValues(alpha: 0.32);
    final enabled = onTap != null;
    Widget card = Container(
      key: glow ? const Key('memoryCardBackGlow') : null,
      width: s,
      height: s,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        borderRadius: BorderRadius.circular(s * 0.17),
        border: Border.all(color: border, width: borderWidth),
        boxShadow: [
          if (glow && !hc)
            BoxShadow(
              color: palette.hintGlow.withValues(alpha: 0.55),
              blurRadius: s * 0.12,
              spreadRadius: s * 0.01,
            )
          else if (palette.cardShadow.a > 0)
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: s * 0.09,
              offset: Offset(0, s * 0.03),
            ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(Icons.star_rounded, color: starColor, size: s * 0.56),
    );
    if (hc) {
      card = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s * 0.17),
          border: Border.all(color: palette.outline!, width: 2),
        ),
        position: DecorationPosition.foreground,
        child: card,
      );
    }
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? palette.dimmedOpacity : 1,
        // Switch access (BK-094): the card is one stop of the scan.
        child: ScanTarget(
          onActivate: enabled ? onTap : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: card,
          ),
        ),
      ),
    );
  }
}
