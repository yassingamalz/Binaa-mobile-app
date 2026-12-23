import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One card the child puts into an ordered slot: a picture, a word, or a
/// picture with its word.
class SlotCard {
  const SlotCard({required this.cardId, this.itemId, this.textKey});

  /// Option part of the card, e.g. `c2`.
  final String cardId;

  /// Content item drawn on the card; null = word only.
  final String? itemId;

  /// Content-string key of the card's word; null = picture only.
  final String? textKey;
}

/// One trial of an ordered-slots preset (routines, sentences): the cards
/// of the tray and the slots they go into, filled from the start edge
/// (right in Arabic, catalog §2.8).
///
/// The child fills every slot; then the play area reports the whole row
/// as one option, the card IDs in slot order joined by `>`
/// ([OrderedSlotsTrial.optionOf]).
class OrderedSlotsTrial extends Trial {
  OrderedSlotsTrial({
    required this.itemId,
    required List<SlotCard> cards,
    required this.slotCount,
    required List<List<String>> acceptedOrders,
    this.localeOrders = const {},
    Map<int, String> prefilled = const {},
    this.sceneItemId,
  }) : cards = List.unmodifiable(cards),
       acceptedOrders = List.unmodifiable([
         for (final o in acceptedOrders) List<String>.unmodifiable(o),
       ]),
       prefilled = Map.unmodifiable(prefilled);

  @override
  final String itemId;

  /// Every card of the trial in tray order (shuffled), prefilled ones
  /// included.
  final List<SlotCard> cards;

  /// Cards to place: [cards] without the prefilled ones.
  List<SlotCard> get tray => [
    for (final c in cards)
      if (!prefilled.containsValue(c.cardId)) c,
  ];

  final int slotCount;

  /// Every right order of the full row (Arabic may allow more than one,
  /// catalog §4.2 #18). The first is the one the engine models.
  final List<List<String>> acceptedOrders;

  /// More right orders in one language only: a verb may come first in
  /// Arabic, not in English (BK-146). The play area knows the language; it
  /// reports such a row as the answer.
  final Map<ContentLocale, List<List<String>>> localeOrders;

  /// Every right order in [locale].
  List<List<String>> ordersIn(ContentLocale locale) => [
    ...acceptedOrders,
    ...?localeOrders[locale],
  ];

  /// Slots already filled by the engine (slot index → card ID).
  final Map<int, String> prefilled;

  /// Picture shown above the slots (the scene of a sentence), or null.
  final String? sceneItemId;

  /// The option of the full row [cards] (slot order).
  static String optionOf(List<String> cards) => cards.join('>');

  /// The card IDs of [optionId], or null when it is not a row.
  static List<String> cardsOf(String optionId) => optionId.split('>');

  String get answerOptionId => optionOf(acceptedOrders.first);

  SlotCard card(String cardId) => cards.firstWhere((c) => c.cardId == cardId);

  /// The card that goes into [slot] next, given the cards [placed] so far
  /// (slot index → card ID): the card of the first order right in [locale]
  /// that agrees with them, else of the first order.
  String expectedAt(int slot, Map<int, String> placed, ContentLocale locale) {
    for (final order in ordersIn(locale)) {
      final agrees = placed.entries.every(
        (e) => e.key < order.length && order[e.key] == e.value,
      );
      if (agrees) return order[slot];
    }
    return acceptedOrders.first[slot];
  }

  bool isAccepted(List<String> row) =>
      acceptedOrders.any((o) => o.length == row.length && _same(o, row));

  static bool _same(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// True when [row] is one accepted order with two neighbours swapped.
  bool isAdjacentSwap(List<String> row) {
    for (final o in acceptedOrders) {
      if (o.length != row.length) continue;
      final diff = [
        for (var i = 0; i < o.length; i++)
          if (o[i] != row[i]) i,
      ];
      if (diff.length == 2 &&
          diff[1] == diff[0] + 1 &&
          o[diff[0]] == row[diff[1]] &&
          o[diff[1]] == row[diff[0]]) {
        return true;
      }
    }
    return false;
  }
}

/// Hint and feedback state of a tray card.
AnswerCardState trayCardState(
  PlayAreaProps props,
  SlotCard card,
  String? expected,
) {
  final isNext = card.cardId == expected;
  final level = props.hintLevel;
  if (props.phase == RunnerPhase.modelling) {
    return isNext ? AnswerCardState.modelled : AnswerCardState.dimmed;
  }
  if (props.phase != RunnerPhase.play || expected == null) {
    return AnswerCardState.normal;
  }
  if (level >= 3 && !isNext) return AnswerCardState.dimmed;
  if (level >= 2 && isNext) return AnswerCardState.modelled;
  return AnswerCardState.normal;
}

/// Slots in reading order (the first at the start edge) with the tray of
/// cards below. Tap a card: it goes into the first empty slot (tap-to-place,
/// FR-CM-12); or drag it onto an empty slot. Tap a placed card to take it
/// back. When every slot is filled the row is reported once with
/// `onChoose`. After "try again" the slots empty again (prefilled ones
/// stay). Targets ≥ 64 dp.
class OrderedSlotsPlayArea extends StatefulWidget {
  const OrderedSlotsPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest card (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between cards, as a share of the card.
  static const double gapShare = 0.14;

  /// Card size for [slots] slots and [tray] tray cards in [area] (two
  /// rows, plus the scene picture when [scene]).
  static double cardSizeFor(
    Size area,
    int slots,
    int tray,
    double target, {
    bool scene = false,
  }) {
    final perRow = max(slots, tray);
    final byWidth = area.width / (perRow + (perRow - 1) * gapShare);
    final rows = 2 + (scene ? 1 : 0);
    final byHeight = area.height / (rows + rows * gapShare * 1.5);
    return max(minCard, min(target, min(byWidth, byHeight)));
  }

  @override
  State<OrderedSlotsPlayArea> createState() => _OrderedSlotsPlayAreaState();
}

class _OrderedSlotsPlayAreaState extends State<OrderedSlotsPlayArea> {
  final Map<int, String> _placed = {};
  bool _submitted = false;

  PlayAreaProps get props => widget.props;
  OrderedSlotsTrial get trial => props.trial as OrderedSlotsTrial;

  bool get _open =>
      !_submitted &&
      (props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(OrderedSlotsPlayArea old) {
    super.didUpdateWidget(old);
    final newTrial = !identical(old.props.trial, props.trial);
    final reopened =
        old.props.phase == RunnerPhase.feedbackTryAgain &&
        props.phase != RunnerPhase.feedbackTryAgain;
    if (newTrial || reopened) _reset();
    if (old.props.phase != props.phase &&
        (props.phase == RunnerPhase.play ||
            props.phase == RunnerPhase.modelling) &&
        _submitted) {
      _reset();
    }
  }

  void _reset() {
    _placed
      ..clear()
      ..addAll(trial.prefilled);
    _submitted = false;
  }

  int? get _firstEmpty {
    for (var i = 0; i < trial.slotCount; i++) {
      if (!_placed.containsKey(i)) return i;
    }
    return null;
  }

  String? get _expected {
    final slot = _firstEmpty;
    return slot == null
        ? null
        : trial.expectedAt(slot, _placed, props.strings.locale);
  }

  bool _canPlace(SlotCard card) {
    if (!_open || _placed.containsValue(card.cardId)) return false;
    // While the answer is shown (hint level 4) only the next right card
    // can be placed: the child copies the model.
    if (props.phase == RunnerPhase.modelling) {
      return card.cardId == _expected;
    }
    return true;
  }

  void _place(SlotCard card, int? slot) {
    if (!_canPlace(card)) return;
    final target = slot ?? _firstEmpty;
    if (target == null || _placed.containsKey(target)) return;
    if (props.phase == RunnerPhase.modelling && target != _firstEmpty) return;
    setState(() => _placed[target] = card.cardId);
    if (_placed.length == trial.slotCount) {
      _submitted = true;
      final row = OrderedSlotsTrial.optionOf([
        for (var i = 0; i < trial.slotCount; i++) _placed[i]!,
      ]);
      final right = trial
          .ordersIn(props.strings.locale)
          .any((o) => OrderedSlotsTrial.optionOf(o) == row);
      props.onChoose(right ? trial.answerOptionId : row);
    }
  }

  void _takeBack(int slot) {
    if (!_open || trial.prefilled.containsKey(slot)) return;
    setState(() => _placed.remove(slot));
  }

  @override
  Widget build(BuildContext context) {
    final t = trial;
    final scene = t.sceneItemId;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = OrderedSlotsPlayArea.cardSizeFor(
          constraints.biggest,
          t.slotCount,
          t.tray.length,
          props.targetSize,
          scene: scene != null,
        );
        final gap = size * OrderedSlotsPlayArea.gapShare;
        final expected = _expected;
        return Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (scene != null) ...[
                  ExcludeSemantics(
                    child: ItemPicture(
                      key: const Key('slotsScene'),
                      item: props.content.item(scene),
                      size: size,
                      assetRoot: props.assetRoot,
                    ),
                  ),
                  SizedBox(height: gap),
                ],
                Row(
                  key: const Key('slotsRow'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < t.slotCount; i++) ...[
                      if (i > 0) SizedBox(width: gap),
                      _slot(i, size),
                    ],
                  ],
                ),
                SizedBox(height: gap * 1.6),
                Row(
                  key: const Key('slotsTray'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < t.tray.length; i++) ...[
                      if (i > 0) SizedBox(width: gap),
                      _trayCard(t.tray[i], size, expected),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _face(SlotCard card, double size) =>
      SlotCardFace(card: card, size: size, props: props);

  String _label(SlotCard card) {
    final s = props.strings;
    final text = card.textKey;
    if (text != null && s.has(text)) {
      return s.text(text, addressee: props.addressee);
    }
    final item = card.itemId;
    if (item != null) return s.text(props.content.item(item).labelKey);
    return card.cardId;
  }

  Widget _trayCard(SlotCard card, double size, String? expected) {
    final used = _placed.containsValue(card.cardId);
    final enabled = _canPlace(card);
    final state = used
        ? AnswerCardState.hidden
        : trayCardState(props, card, expected);
    final answer = AnswerCard(
      key: Key('slotCard_${card.cardId}'),
      size: size,
      state: state,
      semanticLabel: _label(card),
      onTap: enabled ? () => _place(card, null) : null,
      child: _face(card, size * 0.74),
    );
    if (!enabled) return answer;
    return Draggable<String>(
      data: card.cardId,
      maxSimultaneousDrags: 1,
      feedback: Material(
        type: MaterialType.transparency,
        child: SizedBox.square(dimension: size, child: _face(card, size)),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: answer),
      child: answer,
    );
  }

  Widget _slot(int index, double size) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final cardId = _placed[index];
    final phase = props.phase;
    if (cardId != null) {
      final card = trial.card(cardId);
      final prefilled = trial.prefilled.containsKey(index);
      final state = switch (phase) {
        RunnerPhase.feedbackCorrect => AnswerCardState.correct,
        RunnerPhase.feedbackTryAgain => AnswerCardState.tryAgain,
        _ => AnswerCardState.normal,
      };
      return AnswerCard(
        key: Key('slot_$index'),
        size: size,
        state: state,
        semanticLabel: _label(card),
        onTap: _open && !prefilled ? () => _takeBack(index) : null,
        child: _face(card, size * 0.74),
      );
    }
    final next = index == _firstEmpty;
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) => _open,
      onAcceptWithDetails: (d) {
        final card = trial.tray.where((c) => c.cardId == d.data);
        if (card.isNotEmpty) _place(card.single, index);
      },
      builder: (context, candidates, rejected) => Container(
        key: Key('slot_$index'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: candidates.isNotEmpty
              ? palette.hintGlow.withValues(alpha: 0.2)
              : tokens.surfaceTint,
          borderRadius: BorderRadius.circular(size * 0.17),
          border: Border.all(
            color: next && _open
                ? tokens.primary
                : palette.outline ?? palette.cardBorder,
            width: next && _open ? max(2.5, size * 0.03) : 1.5,
          ),
        ),
      ),
    );
  }
}

/// Draws a [SlotCard]: its picture, its word, or the picture with the
/// word below.
class SlotCardFace extends StatelessWidget {
  const SlotCardFace({
    super.key,
    required this.card,
    required this.size,
    required this.props,
  });

  final SlotCard card;
  final double size;
  final PlayAreaProps props;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final item = card.itemId;
    final textKey = card.textKey;
    final text = textKey != null && props.strings.has(textKey)
        ? props.strings.text(textKey, addressee: props.addressee)
        : null;
    Widget word(double height) => SizedBox(
      height: height,
      width: size,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text!,
          maxLines: 1,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: BinaaFonts.extraBold,
            fontSize: max(BinaaTypeScale.bodyMedium, size * 0.24),
            color: palette.promptText,
          ),
        ),
      ),
    );
    final Widget child;
    if (item != null && text != null) {
      // The lit card of a hint has a thicker border and a little less room.
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ItemPicture(
              item: props.content.item(item),
              size: size * 0.62,
              assetRoot: props.assetRoot,
            ),
          ),
          word(size * 0.3),
        ],
      );
    } else if (item != null) {
      child = ItemPicture(
        item: props.content.item(item),
        size: size,
        assetRoot: props.assetRoot,
      );
    } else {
      child = Center(child: word(size * 0.5));
    }
    return SizedBox.square(dimension: size, child: child);
  }
}
