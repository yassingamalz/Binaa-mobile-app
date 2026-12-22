import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One trial of ENG.DRAG_PUZZLE: a picture cut into a 2×2 grid. Part and
/// slot numbers are picture coordinates (0 top left, 1 top right, 2 bottom
/// left, 3 bottom right) and never mirror in RTL (catalog §2.8).
class DragPuzzleTrial extends Trial {
  DragPuzzleTrial({
    required this.itemId,
    required List<int> tray,
    required this.ghostOpacity,
  }) : tray = List.unmodifiable(tray);

  /// The picture.
  @override
  final String itemId;

  /// Pieces (part numbers) in tray order, shuffled.
  final List<int> tray;

  /// Opacity of the picture drawn under the empty slots (0 = none).
  final double ghostOpacity;

  static const int pieces = 4;

  /// The option of a full board: the part in each slot, slot order,
  /// joined by `>`. The right board is `0>1>2>3`.
  static String optionOf(List<int> partsBySlot) => partsBySlot.join('>');

  static String get answerOptionId =>
      optionOf([for (var i = 0; i < pieces; i++) i]);
}

/// ENG.DRAG_PUZZLE (catalog §4.2 #10, family F3 Slots, BK-084): the child
/// rebuilds a picture from pieces cut at run time. First mode: 2×2 grid,
/// no rotation, tap-to-place always on.
class DragPuzzlePreset extends EnginePreset<DragPuzzleTrial> {
  const DragPuzzlePreset();

  static final EngineId id = EngineId('ENG.DRAG_PUZZLE');

  /// A piece is in a slot it does not belong in (catalog §4.2 #10);
  /// `errorDetail` is the first wrong slot, from 1.
  static const String wrongSlot = 'wrong_slot';

  /// `dropped_outside` (catalog §4.2 #10) is not reported: a piece dropped
  /// outside the board simply goes back to the tray (no punishment).
  static const String droppedOutside = 'dropped_outside';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.PRB'), SkillId('VIS.SPA')};

  /// `engineParams`: `pieceCount` (4 for now), `ghostImageOpacity` (percent,
  /// 0–60), `pieceShape` (`grid` only), `rotation` (false only),
  /// `tapToPlace` (true only, FR-CM-12).
  static ({int pieceCount, double ghostOpacity}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final shape = r.optString('pieceShape') ?? 'grid';
    if (shape != 'grid') {
      throw r.error('pieceShape', 'pieceShape "$shape" is not supported yet');
    }
    if (r.has('rotation') && r.boolean('rotation')) {
      throw r.error('rotation', 'rotation is not supported yet');
    }
    if (r.has('tapToPlace') && !r.boolean('tapToPlace')) {
      throw r.error('tapToPlace', 'tap-to-place is always on (FR-CM-12)');
    }
    return (
      pieceCount: r.integer('pieceCount', min: 4, max: 4),
      ghostOpacity: r.integer('ghostImageOpacity', min: 0, max: 60) / 100,
    );
  }

  static List<ContentItem> _pool(ActivityConfig config, ContentSet content) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags) &&
          item.visual is ImageVisual)
        item,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    params(config);
    if (_pool(config, content).isEmpty) {
      throw ActivityDataException(
        'contentRef.itemTags',
        'no picture item in ${content.contentSetId}',
      );
    }
  }

  @override
  List<DragPuzzleTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content);
    final order = <ContentItem>[];
    while (order.length < config.questionCount) {
      final round = pool.toList()..shuffle(random);
      if (order.isNotEmpty && round.length > 1 && round.first == order.last) {
        round.add(round.removeAt(0));
      }
      order.addAll(round);
    }
    return [
      for (var t = 0; t < config.questionCount; t++)
        DragPuzzleTrial(
          itemId: order[t].itemId,
          tray: _tray(random),
          ghostOpacity: p.ghostOpacity,
        ),
    ];
  }

  /// The four parts shuffled, never in picture order.
  static List<int> _tray(Random random) {
    final tray = [for (var i = 0; i < DragPuzzleTrial.pieces; i++) i];
    for (var tries = 0; tries < 10; tries++) {
      tray.shuffle(random);
      if (DragPuzzleTrial.optionOf(tray) != DragPuzzleTrial.answerOptionId) {
        break;
      }
    }
    if (DragPuzzleTrial.optionOf(tray) == DragPuzzleTrial.answerOptionId) {
      tray.add(tray.removeAt(0));
    }
    return tray;
  }

  @override
  TrialResponse evaluate(DragPuzzleTrial trial, String optionId) {
    final parts = optionId.split('>');
    for (var slot = 0; slot < DragPuzzleTrial.pieces; slot++) {
      if (slot >= parts.length || parts[slot] != '$slot') {
        return TrialResponse.incorrect(wrongSlot, errorDetail: '${slot + 1}');
      }
    }
    return const TrialResponse.correct();
  }

  @override
  String answerOf(DragPuzzleTrial trial) => DragPuzzleTrial.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      DragPuzzlePlayArea(props: props);
}

/// The piece tray at the start edge (right in Arabic) and the 2×2 board.
/// Drag a piece onto a slot, or tap a piece and then a slot (tap-to-place,
/// FR-CM-12). Tapping an empty slot with no piece chosen puts the first
/// tray piece there. Tap a placed piece to take it back. When the board is
/// full it is reported once with `onChoose`; after "try again" the pieces
/// go back to the tray.
///
/// Hints: level 2 shows the picture clearer under the board and marks the
/// next piece; level 3 also outlines its slot; level 4 shows the piece and
/// its slot and only that move is taken.
class DragPuzzlePlayArea extends StatefulWidget {
  const DragPuzzlePlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest piece (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between pieces and slots, as a share of a piece.
  static const double gapShare = 0.1;

  /// Piece and slot size for [area]: a 2×2 tray beside a 2×2 board.
  static double pieceSizeFor(Size area, double target) {
    final byWidth = area.width / (4 + 4 * gapShare);
    final byHeight = area.height / (2 + gapShare);
    return max(minCard, min(target, min(byWidth, byHeight)));
  }

  @override
  State<DragPuzzlePlayArea> createState() => _DragPuzzlePlayAreaState();
}

class _DragPuzzlePlayAreaState extends State<DragPuzzlePlayArea> {
  /// Slot → part.
  final Map<int, int> _board = {};
  int? _selected;
  bool _submitted = false;

  PlayAreaProps get props => widget.props;
  DragPuzzleTrial get trial => props.trial as DragPuzzleTrial;

  bool get _open =>
      !_submitted &&
      (props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling);

  bool get _modelling => props.phase == RunnerPhase.modelling;

  @override
  void didUpdateWidget(DragPuzzlePlayArea old) {
    super.didUpdateWidget(old);
    final newTrial = !identical(old.props.trial, props.trial);
    final reopened =
        old.props.phase == RunnerPhase.feedbackTryAgain &&
        props.phase != RunnerPhase.feedbackTryAgain;
    if (newTrial || reopened) {
      _board.clear();
      _selected = null;
      _submitted = false;
    }
  }

  /// The next piece of the model: the first tray piece not placed yet.
  int? get _next {
    for (final part in trial.tray) {
      if (!_board.containsValue(part)) return part;
    }
    return null;
  }

  void _place(int part, int slot) {
    if (!_open || _board.containsKey(slot) || _board.containsValue(part)) {
      return;
    }
    if (_modelling && (part != _next || slot != part)) return;
    setState(() {
      _board[slot] = part;
      _selected = null;
    });
    if (_board.length == DragPuzzleTrial.pieces) {
      _submitted = true;
      props.onChoose(
        DragPuzzleTrial.optionOf([
          for (var s = 0; s < DragPuzzleTrial.pieces; s++) _board[s]!,
        ]),
      );
    }
  }

  void _tapPiece(int part) {
    if (!_open) return;
    if (_modelling && part != _next) return;
    setState(() => _selected = _selected == part ? null : part);
  }

  void _tapSlot(int slot) {
    if (!_open) return;
    final placed = _board[slot];
    if (placed != null) {
      if (_modelling) return;
      setState(() => _board.remove(slot));
      return;
    }
    final part = _selected ?? (_modelling ? _next : _firstFree);
    if (part != null) _place(part, slot);
  }

  int? get _firstFree {
    for (final part in trial.tray) {
      if (!_board.containsValue(part)) return part;
    }
    return null;
  }

  String get _label {
    final key = props.content.item(trial.itemId).labelKey;
    return props.strings.has(key) ? props.strings.text(key) : trial.itemId;
  }

  /// Share of a card its piece covers.
  static const double _pieceShare = 0.92;

  Widget _piece(int part, double size) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.14),
      child: FaceView(
        face: PartFace(trial.itemId, part),
        size: size,
        props: props,
      ),
    ),
  );

  /// The piece over the whole card (past the card's own padding), so the
  /// parts on the board read as one picture.
  Widget _onCard(int part, double card) {
    final side = card * _pieceShare;
    return OverflowBox(
      minWidth: side,
      maxWidth: side,
      minHeight: side,
      maxHeight: side,
      child: _piece(part, side),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = DragPuzzlePlayArea.pieceSizeFor(
          constraints.biggest,
          props.targetSize,
        );
        final gap = size * DragPuzzlePlayArea.gapShare;
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _tray(size, gap),
                SizedBox(width: gap * 4),
                _boardView(size, gap),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tray(double size, double gap) {
    final next = _next;
    final level = props.hintLevel;
    Widget cell(int i) {
      final part = trial.tray[i];
      final used = _board.containsValue(part);
      final hinted = part == next && (level >= 2 || _modelling) && !_submitted;
      final state = used
          ? AnswerCardState.hidden
          : _modelling
          ? (hinted ? AnswerCardState.modelled : AnswerCardState.dimmed)
          : hinted && props.phase == RunnerPhase.play
          ? AnswerCardState.modelled
          : AnswerCardState.normal;
      final enabled = _open && !used && (!_modelling || part == next);
      final card = _SelectableCard(
        key: Key('puzzlePiece_$part'),
        size: size,
        state: state,
        selected: _selected == part,
        label: _label,
        onTap: enabled ? () => _tapPiece(part) : null,
        child: _onCard(part, size),
      );
      if (!enabled) return card;
      return Draggable<int>(
        data: part,
        maxSimultaneousDrags: 1,
        feedback: Material(
          type: MaterialType.transparency,
          child: _piece(part, size),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: card),
        child: card,
      );
    }

    return Column(
      key: const Key('puzzleTray'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < 2; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              cell(r * 2),
              SizedBox(width: gap),
              cell(r * 2 + 1),
            ],
          ),
        ],
      ],
    );
  }

  Widget _boardView(double size, double gap) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final next = _next;
    final level = props.hintLevel;
    final ghost = level >= 2 || _modelling
        ? max(trial.ghostOpacity, 0.45)
        : trial.ghostOpacity;
    Widget slot(int s) {
      final part = _board[s];
      final outlined =
          next == s && (level >= 3 || _modelling) && _open && part == null;
      final Widget content;
      if (part != null) {
        content = _onCard(part, size);
      } else {
        content = Opacity(opacity: ghost, child: _onCard(s, size));
      }
      final state = part == null
          ? (outlined ? AnswerCardState.modelled : AnswerCardState.normal)
          : switch (props.phase) {
              RunnerPhase.feedbackCorrect => AnswerCardState.correct,
              RunnerPhase.feedbackTryAgain => AnswerCardState.tryAgain,
              _ => AnswerCardState.normal,
            };
      return DragTarget<int>(
        onWillAcceptWithDetails: (d) => _open && part == null,
        onAcceptWithDetails: (d) => _place(d.data, s),
        builder: (context, candidates, rejected) => Container(
          decoration: BoxDecoration(
            color: candidates.isNotEmpty
                ? palette.hintGlow.withValues(alpha: 0.25)
                : null,
          ),
          child: _SelectableCard(
            key: Key('puzzleSlot_$s'),
            size: size,
            state: state,
            selected: false,
            label: _label,
            onTap: _open ? () => _tapSlot(s) : null,
            child: content,
          ),
        ),
      );
    }

    // Picture coordinates: the board never mirrors (catalog §2.8).
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        key: const Key('puzzleBoard'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < 2; r++) ...[
            if (r > 0) SizedBox(height: gap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                slot(r * 2),
                SizedBox(width: gap),
                slot(r * 2 + 1),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// An [AnswerCard] with a focus ring while it is the chosen piece.
class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    super.key,
    required this.size,
    required this.state,
    required this.selected,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final double size;
  final AnswerCardState state;
  final bool selected;
  final String label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final card = AnswerCard(
      size: size,
      state: state,
      semanticLabel: label,
      onTap: onTap,
      child: child,
    );
    if (!selected) return card;
    return DecoratedBox(
      key: const Key('puzzleSelected'),
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.17),
        border: Border.all(
          color: tokens.focus,
          width: max(tokens.focusWidth, size * 0.04),
        ),
      ),
      child: card,
    );
  }
}
