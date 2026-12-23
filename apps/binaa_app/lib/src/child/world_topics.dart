import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart' show currentChildProvider;
import '../features/child/child_data.dart' show isAccountChild;
import '../play/activity_catalog.dart';
import 'world_activities.dart' show activityPreviewItems;

/// A world with more games than this shows its topics first (BK-143,
/// approved by the user): the child chooses a topic, then a game. Smaller
/// worlds stay one row of cards. [Assumption – pending D6] the number.
const int topicsAbove = 12;

/// The topic tiles of a world with many games (BK-143), in their order.
/// Which game belongs to a topic is written in the activity itself (`topic`,
/// docs/04 §2.2); [more] takes the games without one.
enum WorldTopic {
  animals(ActivityTopic.animals, ['animal_cat', 'animal_lion']),
  animalLife(ActivityTopic.animalLife, ['animal_dog', 'food_bone']),
  birds(ActivityTopic.birds, ['bird_parrot', 'bird_duck']),
  transport(ActivityTopic.transport, ['vehicle_car', 'vehicle_airplane']),
  home(ActivityTopic.home, ['household_bed', 'household_lamp']),
  food(ActivityTopic.food, ['fruit_apple', 'food_bread']),
  coloursShapes(ActivityTopic.coloursShapes, [
    'shape_circle_orange',
    'shape_star_blue',
  ]),
  relations(ActivityTopic.relations, ['animal_cow', 'food_milk']),
  aroundUs(ActivityTopic.aroundUs, ['household_cup', 'clothes_tshirt']),
  more(null, []);

  const WorldTopic(this.topic, this.pictures);

  /// The value in the content; null for [more].
  final ActivityTopic? topic;

  /// Items of the content sets on the tile. A tile keeps its pictures when
  /// games are added; only pictures the topic's games use are shown
  /// ([topicPictures]).
  final List<String> pictures;

  static WorldTopic of(LoadedActivity activity) => values.firstWhere(
    (t) => t.topic == activity.config.topic,
    orElse: () => more,
  );

  /// The topic named [name] (query parameter of the routes), or null.
  static WorldTopic? named(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return null;
  }

  String title(AppLocalizations l10n) => switch (this) {
    animals => l10n.topicAnimals,
    animalLife => l10n.topicAnimalLife,
    birds => l10n.topicBirds,
    transport => l10n.topicTransport,
    home => l10n.topicHome,
    food => l10n.topicFood,
    coloursShapes => l10n.topicColoursShapes,
    relations => l10n.topicRelations,
    aroundUs => l10n.topicAroundUs,
    more => l10n.topicMore,
  };
}

/// One topic of a world and its games, in the order of the world.
typedef TopicGames = ({WorldTopic topic, List<LoadedActivity> games});

/// The topics of a world with [games], or nothing when the world is small
/// enough (or all about one thing): then it is one row of cards.
List<TopicGames> topicsOf(List<LoadedActivity> games) {
  if (games.length <= topicsAbove) return const [];
  final byTopic = <WorldTopic, List<LoadedActivity>>{};
  for (final a in games) {
    byTopic.putIfAbsent(WorldTopic.of(a), () => []).add(a);
  }
  if (byTopic.length < 2) return const [];
  return [
    for (final t in WorldTopic.values)
      if (byTopic[t] case final own?) (topic: t, games: own),
  ];
}

/// Whether worlds may show topics: only for a child without a specialist's
/// plan. A plan is short and in the order the specialist gave it.
final topicsAllowedProvider = Provider<bool>(
  (ref) => !isAccountChild(ref.watch(currentChildProvider).childRef),
);

/// The pictures on the tile of [group]: those of [WorldTopic.pictures] its
/// games play with, else the first pictures of its first game.
List<ContentItem> topicPictures(TopicGames group) {
  final found = [
    for (final id in group.topic.pictures)
      ?group.games
          .expand((a) => a.content.items)
          .where((i) => i.itemId == id)
          .firstOrNull,
  ];
  if (found.isNotEmpty) return found;
  return activityPreviewItems(group.games.first).toSet().take(2).toList();
}
