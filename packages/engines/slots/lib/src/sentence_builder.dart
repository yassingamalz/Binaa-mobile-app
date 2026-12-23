import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'ordered_slots.dart';

/// Parameters of ENG.SENTENCE_BUILDER (`engineParams`).
typedef SentenceBuilderParams = ({
  List<SlotCard> sentence,
  List<SlotCard> distractors,
  List<List<String>> acceptedOrders,
  Map<ContentLocale, List<List<String>>> localeOrders,
  String? scene,
});

/// ENG.SENTENCE_BUILDER (catalog §4.2 #18, family F3 Slots, BK-084): the
/// child builds a short sentence from word or picture cards. The slots
/// fill from the start edge, so Arabic sentences fill from the right.
class SentenceBuilderPreset extends EnginePreset<OrderedSlotsTrial> {
  const SentenceBuilderPreset();

  static final EngineId id = EngineId('ENG.SENTENCE_BUILDER');

  /// A distractor card is in the sentence (catalog §4.2 #18).
  static const String wrongCard = 'wrong_card';

  /// The right cards in an order that is not accepted.
  static const String orderWrong = 'order_wrong';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('LNG.SEN')};

  /// `engineParams`:
  /// - `sentence`: 2–5 cards in the right order; each card is
  ///   `{"text": "<text key>"}`, `{"item": "<item ID>"}` or both. The cards
  ///   are `c1`, `c2`, … in this order.
  /// - `distractorCards`: 0–2 more cards the sentence does not use (`d1`,
  ///   `d2`).
  /// - `acceptedOrders`: other right orders, e.g. `"c2>c1>c3"` (the
  ///   sentence order is always accepted).
  /// - `localeOrders`: more right orders in one language, e.g.
  ///   `{"ar": ["c2>c1>c3"]}` (verb first, BK-146).
  /// - `scene`: an item ID drawn above the slots.
  /// - `readBack`, `showText`: not supported yet (no audio here; text is
  ///   always shown).
  static SentenceBuilderParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    if (r.has('readBack') && r.boolean('readBack')) {
      throw r.error('readBack', 'readBack is not supported yet');
    }
    if (r.has('showText') && !r.boolean('showText')) {
      throw r.error('showText', 'showText false is not supported yet');
    }
    final sentence = _cards(r, 'sentence', 'c', 2, 5);
    final distractors = r.has('distractorCards')
        ? _cards(r, 'distractorCards', 'd', 0, 2)
        : <SlotCard>[];
    final ids = [for (final c in sentence) c.cardId];
    final accepted = <List<String>>[ids];
    void read(JsonFields from, String key, List<List<String>> into) {
      final raw = from.list(key);
      for (var i = 0; i < raw.length; i++) {
        final v = raw[i];
        final path = '${from.path(key)}[$i]';
        if (v is! String) {
          throw ActivityDataException(path, 'expected an order like "c2>c1"');
        }
        final order = OrderedSlotsTrial.cardsOf(v);
        final sorted = order.toList()..sort();
        final want = ids.toList()..sort();
        if (sorted.join('>') != want.join('>')) {
          throw ActivityDataException(
            path,
            'expected every sentence card once (${ids.join(', ')})',
          );
        }
        final known = [...accepted, ...into];
        if (!known.any((o) => o.join('>') == v)) into.add(order);
      }
    }

    if (r.has('acceptedOrders')) read(r, 'acceptedOrders', accepted);
    final byLocale = <ContentLocale, List<List<String>>>{};
    if (r.has('localeOrders')) {
      final o = JsonFields(
        config.engineParams['localeOrders'],
        r.path('localeOrders'),
      );
      for (final key in o.raw.keys) {
        final locale = ContentLocale.values.where((l) => l.wire == key);
        if (locale.isEmpty) throw o.error(key, 'unknown language');
        read(o, key, byLocale[locale.single] = []);
      }
    }
    return (
      sentence: sentence,
      distractors: distractors,
      acceptedOrders: List.unmodifiable(accepted),
      localeOrders: Map.unmodifiable(byLocale),
      scene: r.optString('scene'),
    );
  }

  static List<SlotCard> _cards(
    JsonFields r,
    String key,
    String prefix,
    int min,
    int max,
  ) {
    final raw = r.list(key);
    if (raw.length < min || raw.length > max) {
      throw r.error(key, 'expected $min–$max cards');
    }
    return [
      for (var i = 0; i < raw.length; i++)
        _card(JsonFields(raw[i], '${r.path(key)}[$i]'), '$prefix${i + 1}'),
    ];
  }

  static SlotCard _card(JsonFields c, String cardId) {
    final text = c.optString('text');
    final item = c.optString('item');
    if (text == null && item == null) {
      throw c.error('text', 'a card needs a text key, an item or both');
    }
    return SlotCard(cardId: cardId, itemId: item, textKey: text);
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    void check(String path, String? item) {
      if (item != null && !ids.contains(item)) {
        throw ActivityDataException(
          path,
          'no item "$item" in ${content.contentSetId}',
        );
      }
    }

    for (var i = 0; i < p.sentence.length; i++) {
      check('engineParams.sentence[$i].item', p.sentence[i].itemId);
    }
    for (var i = 0; i < p.distractors.length; i++) {
      check('engineParams.distractorCards[$i].item', p.distractors[i].itemId);
    }
    check('engineParams.scene', p.scene);
  }

  @override
  List<OrderedSlotsTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final ids = [for (final c in p.sentence) c.cardId];
    final trials = <OrderedSlotsTrial>[];
    for (var t = 0; t < config.questionCount; t++) {
      final cards = [...p.sentence, ...p.distractors];
      // The tray never starts in a right order.
      for (var tries = 0; tries < 20; tries++) {
        cards.shuffle(random);
        final first = [
          for (final c in cards)
            if (ids.contains(c.cardId)) c.cardId,
        ];
        final right = [
          ...p.acceptedOrders,
          for (final l in p.localeOrders.values) ...l,
        ];
        if (!right.any((o) => o.join('>') == first.join('>'))) {
          break;
        }
      }
      trials.add(
        OrderedSlotsTrial(
          itemId: p.sentence.first.itemId ?? p.sentence.first.textKey!,
          cards: cards,
          slotCount: p.sentence.length,
          acceptedOrders: p.acceptedOrders,
          localeOrders: p.localeOrders,
          sceneItemId: p.scene,
        ),
      );
    }
    return trials;
  }

  @override
  TrialResponse evaluate(OrderedSlotsTrial trial, String optionId) {
    final row = OrderedSlotsTrial.cardsOf(optionId);
    if (trial.isAccepted(row)) return const TrialResponse.correct();
    final wrong = row.indexWhere((c) => !c.startsWith('c'));
    if (wrong >= 0) {
      return TrialResponse.incorrect(wrongCard, errorDetail: '${wrong + 1}');
    }
    return const TrialResponse.incorrect(orderWrong);
  }

  @override
  String answerOf(OrderedSlotsTrial trial) => trial.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      OrderedSlotsPlayArea(props: props);
}
