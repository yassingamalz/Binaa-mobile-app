import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';

/// Items of the activity (`contentRef.itemTags`) that have tag [key]
/// (any item when [key] is null).
List<ContentItem> choicePool(
  ActivityConfig config,
  ContentSet content, [
  String? key,
]) => [
  for (final item in content.items)
    if (item.matches(config.contentRef.itemTags) &&
        (key == null || item.tags.containsKey(key)))
      item,
];

/// [answer] placed among [others] at a random index that differs from
/// [lastIndex] when there is a choice (the answer moves between trials).
/// Returns the cards and the answer's index.
(List<ChoiceCard>, int) placeAnswer(
  ChoiceCard answer,
  List<ChoiceCard> others,
  Random random,
  int? lastIndex,
) {
  final n = others.length + 1;
  var index = random.nextInt(n);
  if (n > 1 && index == lastIndex) {
    index = (index + 1 + random.nextInt(n - 1)) % n;
  }
  final cards = [...others]..insert(index, answer);
  return (List.unmodifiable(cards), index);
}

/// [count] values of [from] picked at random without repeats.
List<T> pickDistinct<T>(List<T> from, int count, Random random) {
  final copy = from.toList()..shuffle(random);
  return copy.take(count).toList();
}

/// Reads an optional mode string that only accepts [supported].
String readMode(
  JsonFields r,
  String key,
  Set<String> supported, {
  required String fallback,
}) {
  final mode = r.optString(key) ?? fallback;
  if (!supported.contains(mode)) {
    throw r.error(
      key,
      '"$mode" is not supported yet; expected one of ${supported.join(', ')}',
    );
  }
  return mode;
}
