import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../choice_content.dart';
import 'odd_one_out_params.dart';

/// One trial of `ENG.ODD_ONE_OUT`: the items in screen order (reading
/// order, first at the start edge), which one is odd, and for `askWhy`
/// the reason pictures.
@immutable
class OddOneOutTrial {
  /// Creates a trial. Throws [ChoiceContentException] if the items do not
  /// form an odd-one-out set for [basis] (one item differs, at least two
  /// share a value) or the reason step is inconsistent.
  OddOneOutTrial({
    required this.basis,
    required List<ChoiceItem> items,
    required this.oddIndex,
    List<ChoiceItem> reasons = const [],
    this.reasonIndex,
  }) : items = List<ChoiceItem>.unmodifiable(items),
       reasons = List<ChoiceItem>.unmodifiable(reasons) {
    if (items.length < OddOneOutParams.minItemsPerTrial) {
      throw ChoiceContentException(
        'a trial needs at least ${OddOneOutParams.minItemsPerTrial} items',
      );
    }
    if (oddIndex < 0 || oddIndex >= items.length) {
      throw ChoiceContentException('oddIndex $oddIndex is out of range');
    }
    final odd = items[oddIndex].tags[basis.wire];
    final members = [
      for (var i = 0; i < items.length; i++)
        if (i != oddIndex) items[i].tags[basis.wire],
    ];
    if (odd == null || members.any((v) => v == null)) {
      throw ChoiceContentException('every item needs a "${basis.wire}" tag');
    }
    if (members.toSet().length != 1 || members.first == odd) {
      throw ChoiceContentException(
        'the other items must share one "${basis.wire}" value that the odd '
        'item does not have',
      );
    }
    final r = reasonIndex;
    if ((r == null) != reasons.isEmpty ||
        (r != null && (r < 0 || r >= reasons.length))) {
      throw const ChoiceContentException('reasons and reasonIndex disagree');
    }
  }

  /// Basis of the trial.
  final OddOneOutBasis basis;

  /// Items in screen order.
  final List<ChoiceItem> items;

  /// Index of the odd item in [items].
  final int oddIndex;

  /// Reason pictures for the `askWhy` step (empty: no second step).
  final List<ChoiceItem> reasons;

  /// Index of the right reason in [reasons].
  final int? reasonIndex;

  /// The odd item.
  ChoiceItem get odd => items[oddIndex];

  /// Value the other items share (e.g. `fruit`).
  String get sharedValue => items[oddIndex == 0 ? 1 : 0].tags[basis.wire]!;

  /// Value of the odd item (e.g. `animals`).
  String get oddValue => odd.tags[basis.wire]!;

  /// True if the trial has the `askWhy` step.
  bool get asksWhy => reasons.isNotEmpty;

  /// Item ID reported for the trial (the odd item).
  String get itemId => odd.itemId;
}

/// Item picker of `ENG.ODD_ONE_OUT` (docs/04 5.2 "random selection,
/// distractors by tag, no repeats"): builds the trials of one activity from
/// a content set, with a seed so a replay or a golden test is stable.
///
/// Rules (same as the content validator, `benaa_content`):
/// - items are those of `contentRef.itemTags`; each needs the basis tag;
/// - a trial takes `itemsPerTrial - 1` items that share one basis value
///   and one odd item with another value, in random screen order; the
///   groups that can be the shared one take turns;
/// - odd items do not repeat until every candidate was used.
abstract final class OddOneOutTrialPicker {
  /// Picks [questionCount] trials. [reasonPictures] maps a basis value to
  /// its picture for the `askWhy` step; for basis `category` the content
  /// set's category pictures are used when it is null.
  ///
  /// Throws [ChoiceContentException] if the content cannot make a trial.
  static List<OddOneOutTrial> pick({
    required ChoiceContentSet contentSet,
    required OddOneOutParams params,
    required int questionCount,
    Map<String, String> itemTags = const {},
    Map<String, ChoiceItem>? reasonPictures,
    int seed = 0,
  }) {
    final basis = params.basis;
    final key = basis.wire;
    final pool = contentSet.select(itemTags);
    for (final item in pool) {
      if (item.tags[key] == null) {
        throw ChoiceContentException(
          'item "${item.itemId}" of ${contentSet.contentSetId} has no '
          '"$key" tag',
        );
      }
    }
    final groups = <String, List<ChoiceItem>>{};
    for (final item in pool) {
      groups.putIfAbsent(item.tags[key]!, () => []).add(item);
    }
    final need = params.itemsPerTrial - 1;
    final memberValues = [
      for (final e in groups.entries)
        if (e.value.length >= need && groups.length > 1) e.key,
    ];
    if (memberValues.isEmpty) {
      throw ChoiceContentException(
        '${contentSet.contentSetId} has no "$key" value with $need items '
        'plus an item with another value',
      );
    }
    final pictures =
        reasonPictures ??
        (basis == OddOneOutBasis.category
            ? {
                for (final c in contentSet.categories)
                  if (c.tags['category'] case final String v) v: c,
              }
            : const <String, ChoiceItem>{});

    final random = math.Random(seed);
    final usedOdd = <String>{};
    final trials = <OddOneOutTrial>[];
    // Groups take turns, so every value is the odd one in turn.
    final order = [...memberValues]..shuffle(random);
    for (var t = 0; t < questionCount; t++) {
      final shared = order[t % order.length];
      final members = [...groups[shared]!]..shuffle(random);
      final candidates = [
        for (final item in pool)
          if (item.tags[key] != shared) item,
      ];
      var fresh = [
        for (final c in candidates)
          if (!usedOdd.contains(c.itemId)) c,
      ];
      if (fresh.isEmpty) {
        usedOdd.removeAll(candidates.map((c) => c.itemId));
        fresh = candidates;
      }
      final odd = fresh[random.nextInt(fresh.length)];
      usedOdd.add(odd.itemId);
      final items = [...members.take(need), odd]..shuffle(random);
      var reasons = const <ChoiceItem>[];
      int? reasonIndex;
      if (params.askWhy) {
        final right = pictures[shared];
        final other = pictures[odd.tags[key]];
        if (right == null || other == null) {
          throw ChoiceContentException(
            'askWhy needs a picture for "$key" values "$shared" and '
            '"${odd.tags[key]}"',
          );
        }
        reasons = [right, other]..shuffle(random);
        reasonIndex = reasons.indexOf(right);
      }
      trials.add(
        OddOneOutTrial(
          basis: basis,
          items: items,
          oddIndex: items.indexOf(odd),
          reasons: reasons,
          reasonIndex: reasonIndex,
        ),
      );
    }
    return trials;
  }
}
