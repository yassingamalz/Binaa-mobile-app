/// Achievements, rewards and the journey of a child (BK-067; FR-CM-13 –
/// FR-CM-16, D23, D24).
///
/// Everything here is personal and for effort only: stars come from
/// completing an activity (never from speed or accuracy), badges and
/// rewards unlock automatically at milestones (no store, no price, no
/// balance to spend, D24), and no rule counts days in a row (D23). Nothing
/// is compared with other children.
library;

import 'dart:convert';

import 'package:binaa_data/binaa_data.dart';
import 'package:flutter/foundation.dart';

import '../../child/skill_world.dart';

/// Stars for one completed activity (the three stars of C06). Response
/// time and right answers never change them (FR-RA-10).
const int starsPerActivity = 3;

/// The badges of C07 (reference C07_01) and their milestone rules.
enum ChildBadge {
  /// The first completed activity.
  firstStar('badge_star.png'),

  /// Three activities in the thinking world.
  thinking('badge_thinking.png'),

  /// Five activities completed.
  focus('badge_focus.png'),

  /// Three activities in the shapes and colours world.
  puzzle('badge_puzzle.png'),

  /// Three different worlds visited.
  explorer('badge_reading.png'),

  /// One activity in the sounds world.
  listening('badge_listening.png'),

  /// Fifteen activities completed.
  builder('badge_building.png'),

  /// Twenty-five activities completed.
  challenge('badge_challenge.png');

  const ChildBadge(this.fileName);

  /// Picture in `assets/illustrations/badges/` (Codex CLI, D73).
  final String fileName;

  String get assetPath => 'assets/illustrations/badges/$fileName';

  /// The milestone of this badge is reached in [p]. No day-in-a-row rule
  /// (FR-CM-14).
  bool earnedBy(ChildProgress p) => switch (this) {
    firstStar => p.completed >= 1,
    thinking => p.inWorld(SkillWorld.thinking) >= 3,
    focus => p.completed >= 5,
    puzzle => p.inWorld(SkillWorld.shapesColours) >= 3,
    explorer => p.worldsVisited.length >= 3,
    listening => p.inWorld(SkillWorld.sounds) >= 1,
    builder => p.completed >= 15,
    challenge => p.completed >= 25,
  };
}

/// The rewards of C08 (reference C08_01): stickers that unlock by
/// themselves when the child's stars reach [stars]. The number is a
/// milestone, never a price (D24).
///
/// The six of the reference, then pictures the games already use (BK-133),
/// one every 60 stars (20 finished games). [Assumption – pending D6] the
/// numbers. New stickers go at the end; the milestone of a sticker never
/// goes up, so nobody loses one. The names are stored with the garden:
/// never rename one.
enum ChildReward {
  headphones('reward_headphones.png', 30),
  books('reward_books.png', 60),
  puzzle('reward_puzzle.png', 90),
  trophy('reward_trophy.png', 150),
  rocket('reward_rocket.png', 240),
  kite('reward_kite.png', 360),
  cat.picture('animals/cat.webp', 420),
  car.picture('vehicles/car.webp', 480),
  butterfly.picture('animals/butterfly.webp', 540),
  apple.picture('fruit/apple_red.webp', 600),
  boat.picture('vehicles/boat.webp', 660),
  rabbit.picture('animals/rabbit.webp', 720),
  train.picture('vehicles/train.webp', 780),
  fish.picture('animals/fish.webp', 840),
  strawberry.picture('fruit/strawberry.webp', 900),
  airplane.picture('vehicles/airplane.webp', 960),
  elephant.picture('animals/elephant.webp', 1020),
  hat.picture('clothes/hat.webp', 1080),
  bird.picture('animals/bird.webp', 1140),
  bus.picture('vehicles/bus.webp', 1200),
  turtle.picture('animals/turtle.webp', 1260),
  banana.picture('fruit/banana.webp', 1320),
  bicycle.picture('vehicles/bicycle.webp', 1380),
  lion.picture('animals/lion.webp', 1440);

  const ChildReward(String fileName, this.stars)
    : assetPath = 'assets/illustrations/rewards/$fileName';

  /// A picture of the shared game content.
  const ChildReward.picture(String path, this.stars)
    : assetPath = 'assets/content/shared/images/$path';

  final String assetPath;

  /// Stars at which the reward unlocks.
  final int stars;

  bool unlockedBy(ChildProgress p) => p.stars >= stars;
}

/// Avatar frames of C08: colours that unlock with completed activities.
enum AvatarFrame {
  lilac(0),
  orange(5),
  mint(10),
  sky(20);

  const AvatarFrame(this.activities);

  /// Completed activities needed.
  final int activities;

  bool unlockedBy(ChildProgress p) => p.completed >= activities;

  static AvatarFrame? named(String? name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }
}

/// The picture of the child in the app: a preset character and a frame
/// (preset IDs only, never a photo; `child_avatars.avatar_config`).
@immutable
class AvatarChoice {
  const AvatarChoice({this.character, this.frame = AvatarFrame.lilac});

  factory AvatarChoice.fromConfig(Map<String, String> config) => AvatarChoice(
    character: switch (config['character']) {
      'boy' => 'boy',
      'girl' => 'girl',
      _ => null,
    },
    frame: AvatarFrame.named(config['frame']) ?? AvatarFrame.lilac,
  );

  /// `boy` or `girl`; null follows the boy / girl choice (A-GENDER).
  final String? character;
  final AvatarFrame frame;

  Map<String, String> toConfig() => {
    'character': ?character,
    'frame': frame.name,
  };

  AvatarChoice copyWith({String? character, AvatarFrame? frame}) =>
      AvatarChoice(
        character: character ?? this.character,
        frame: frame ?? this.frame,
      );

  @override
  bool operator ==(Object other) =>
      other is AvatarChoice &&
      other.character == character &&
      other.frame == frame;

  @override
  int get hashCode => Object.hash(character, frame);
}

/// What the child did, kept on the device: stars, completed activities
/// and the worlds (domains) they belong to. No accuracy, no time.
@immutable
class ChildProgress {
  const ChildProgress({
    this.stars = 0,
    this.completed = 0,
    this.perDomain = const {},
  });

  factory ChildProgress.fromJson(Object? json) {
    if (json is! Map) return const ChildProgress();
    int count(Object? v) => v is int && v >= 0 ? v : 0;
    final domains = json['perDomain'];
    return ChildProgress(
      stars: count(json['stars']),
      completed: count(json['completed']),
      perDomain: {
        if (domains is Map)
          for (final e in domains.entries)
            if (e.key is String && count(e.value) > 0)
              e.key as String: count(e.value),
      },
    );
  }

  /// Personal points (FR-CM-13).
  final int stars;

  /// Activities completed (to the end).
  final int completed;

  /// Completed activities per taxonomy domain code (e.g. `COG`).
  final Map<String, int> perDomain;

  int inWorld(SkillWorld world) => perDomain[world.domainCode] ?? 0;

  /// Worlds with at least one completed activity, in world order.
  List<SkillWorld> get worldsVisited => [
    for (final w in SkillWorld.values)
      if (inWorld(w) > 0) w,
  ];

  Set<ChildBadge> get badges => {
    for (final b in ChildBadge.values)
      if (b.earnedBy(this)) b,
  };

  Set<ChildReward> get rewards => {
    for (final r in ChildReward.values)
      if (r.unlockedBy(this)) r,
  };

  /// The next reward to open; null when the child has them all.
  ChildReward? get nextReward {
    for (final r in ChildReward.values) {
      if (!r.unlockedBy(this)) return r;
    }
    return null;
  }

  /// How far the stars are from the last milestone to [nextReward], 0–1
  /// (1 when every reward is open).
  double get towardsNextReward {
    final next = nextReward;
    if (next == null) return 1;
    final from = next.index == 0 ? 0 : ChildReward.values[next.index - 1].stars;
    return (stars - from) / (next.stars - from);
  }

  /// Journey stage of the app (D23: never a developmental level).
  int get journeyStage => 1 + worldsVisited.length;

  /// One more completed activity of [domainCode].
  ChildProgress withCompletion(String domainCode) => ChildProgress(
    stars: stars + starsPerActivity,
    completed: completed + 1,
    perDomain: {...perDomain, domainCode: (perDomain[domainCode] ?? 0) + 1},
  );

  /// The larger of the device and the server figures (another device of
  /// the same child may have added stars, FR-SY-05).
  ChildProgress mergeServer(int serverStars) => serverStars <= stars
      ? this
      : ChildProgress(
          stars: serverStars,
          completed: completed,
          perDomain: perDomain,
        );

  Map<String, Object?> toJson() => {
    'stars': stars,
    'completed': completed,
    'perDomain': perDomain,
  };

  @override
  bool operator ==(Object other) =>
      other is ChildProgress &&
      other.stars == stars &&
      other.completed == completed &&
      mapEquals(other.perDomain, perDomain);

  @override
  int get hashCode => Object.hash(stars, completed, perDomain.length);
}

/// What one completed activity adds on the way to the stickers (BK-127):
/// shown on the end screen, so the child sees where the stars go.
@immutable
class RewardStep {
  const RewardStep({
    required this.reward,
    required this.from,
    required this.to,
    required this.unlocked,
  });

  /// The step between two states; null when every sticker is open already.
  static RewardStep? between(ChildProgress before, ChildProgress after) {
    for (final r in ChildReward.values) {
      if (r.unlockedBy(before)) continue;
      final unlocked = r.unlockedBy(after);
      return RewardStep(
        reward: r,
        from: before.towardsNextReward,
        to: unlocked ? 1 : after.towardsNextReward,
        unlocked: unlocked,
      );
    }
    return null;
  }

  final ChildReward reward;

  /// Share 0–1 of the way before and after the activity.
  final double from;
  final double to;

  /// This activity opened [reward].
  final bool unlocked;
}

/// The FICTIONAL journey of the demo child (no accounts): the numbers of
/// the demo profile (320 stars, 12 activities, 5 badges), so C07 – C09
/// show the references' state.
const ChildProgress demoChildProgress = ChildProgress(
  stars: 320,
  completed: 12,
  perDomain: {'COG': 4, 'VIS': 6, 'SOC': 2},
);

/// Keeps [ChildProgress] per child in the encrypted cache (key
/// `progress:<childRef>`). When the device cannot store (no cipher in
/// tests), the progress stays in memory for the session.
class ChildProgressStore {
  ChildProgressStore(this._cache);

  final LocalCache? _cache;
  final Map<String, ChildProgress> _memory = {};

  static String _key(String childRef) => 'progress:$childRef';

  Future<ChildProgress?> load(String childRef) async {
    final kept = _memory[childRef];
    if (kept != null) return kept;
    try {
      final text = await _cache?.read(_key(childRef));
      if (text == null) return null;
      return _memory[childRef] = ChildProgress.fromJson(jsonDecode(text));
    } on Object {
      return null;
    }
  }

  Future<void> save(String childRef, ChildProgress progress) async {
    _memory[childRef] = progress;
    try {
      await _cache?.write(_key(childRef), jsonEncode(progress.toJson()));
    } on Object {
      // Not stored on this device: kept for the session only.
    }
  }

  Future<void> purge(String childRef) async {
    _memory.remove(childRef);
    try {
      await _cache?.delete(_key(childRef));
    } on Object {
      // Nothing stored.
    }
  }
}
