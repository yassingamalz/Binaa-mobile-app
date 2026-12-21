import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'ordered_slots.dart';

/// ENG.ROUTINE_ORDER (catalog §4.2 #13, family F3 Slots, BK-084): the
/// child puts the steps of a daily routine in order, from the start edge
/// (right in Arabic). First layout: one row.
class RoutineOrderPreset extends EnginePreset<OrderedSlotsTrial> {
  const RoutineOrderPreset();

  static final EngineId id = EngineId('ENG.ROUTINE_ORDER');

  /// Two neighbouring steps swapped (catalog §4.2 #13).
  static const String orderSwap = 'order_swap';

  /// Any other wrong order.
  static const String orderWrong = 'order_wrong';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('DLS.RTN'), SkillId('COG.SEQ')};

  /// `engineParams`: `steps` (2–6 item IDs in the right order), optional
  /// `prefilledSteps` (steps the engine puts in first, 0 – steps−1, at
  /// most 4) and `layout` (only `row` for now).
  static ({List<String> steps, int prefilled}) params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final layout = r.optString('layout');
    if (layout != null && layout != 'row') {
      throw r.error('layout', 'layout "$layout" is not supported yet');
    }
    final raw = r.list('steps');
    if (raw.length < 2 || raw.length > 6) {
      throw r.error('steps', 'expected 2–6 steps');
    }
    final steps = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || v.trim().isEmpty) {
        throw ActivityDataException(
          '${r.path('steps')}[$i]',
          'expected an item ID',
        );
      }
      if (steps.contains(v)) {
        throw ActivityDataException('${r.path('steps')}[$i]', 'duplicate step');
      }
      steps.add(v);
    }
    final prefilled = r.optInt('prefilledSteps', min: 0, max: 4) ?? 0;
    if (prefilled >= steps.length) {
      throw r.error(
        'prefilledSteps',
        'must be smaller than the number of steps',
      );
    }
    return (steps: List.unmodifiable(steps), prefilled: prefilled);
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < p.steps.length; i++) {
      if (!ids.contains(p.steps[i])) {
        throw ActivityDataException(
          'engineParams.steps[$i]',
          'no item "${p.steps[i]}" in ${content.contentSetId}',
        );
      }
    }
  }

  @override
  List<OrderedSlotsTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    return [
      for (var t = 0; t < config.questionCount; t++)
        OrderedSlotsTrial(
          itemId: p.steps.first,
          slotCount: p.steps.length,
          cards: [
            for (final id in _shuffled(p.steps, p.prefilled, random))
              SlotCard(cardId: id, itemId: id),
          ],
          acceptedOrders: [p.steps],
          prefilled: {for (var i = 0; i < p.prefilled; i++) i: p.steps[i]},
        ),
    ];
  }

  /// [steps] shuffled so that the cards the child places are never
  /// already in the right order.
  static List<String> _shuffled(
    List<String> steps,
    int prefilled,
    Random random,
  ) {
    final open = steps.sublist(prefilled);
    final out = open.toList();
    for (var tries = 0; tries < 20; tries++) {
      out.shuffle(random);
      if (!_listEquals(out, open)) break;
    }
    if (_listEquals(out, open)) {
      out.add(out.removeAt(0));
    }
    return [...steps.sublist(0, prefilled), ...out];
  }

  static bool _listEquals(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  TrialResponse evaluate(OrderedSlotsTrial trial, String optionId) {
    final row = OrderedSlotsTrial.cardsOf(optionId);
    if (trial.isAccepted(row)) return const TrialResponse.correct();
    return TrialResponse.incorrect(
      trial.isAdjacentSwap(row) ? orderSwap : orderWrong,
    );
  }

  @override
  String answerOf(OrderedSlotsTrial trial) => trial.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      OrderedSlotsPlayArea(props: props);
}
