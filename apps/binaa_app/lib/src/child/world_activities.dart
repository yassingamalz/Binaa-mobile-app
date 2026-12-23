import 'dart:async';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart' show currentChildProvider, localeProvider;
import '../choice/child_gender.dart';
import '../data/local_results.dart';
import '../features/child/child_data.dart';
import '../play/activity_catalog.dart';
import 'fitting_games.dart';
import 'skill_world.dart';
import 'world_topics.dart';

/// Activities assigned to the current child (BK-064).
///
/// **[Assumption – pending D27]** Until plans and assignments exist, the
/// assigned activities are the demo list of the player ([demoActivityIds],
/// D71). Free practice is off: activities that are not assigned are not
/// shown at all (FR-CM-03), not shown as locked.
final assignedActivityIdsProvider = Provider<List<String>>((ref) {
  // BK-063: the cached plan of the child (demo plan without accounts).
  final plan = ref.watch(childPlanProvider).value;
  if (plan == null) return demoActivityIds;
  final context = ref.watch(playContextProvider).wire;
  final ids = <String>[];
  for (final a in [
    ...plan.assignments,
  ]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex))) {
    if (a.status == 'active' &&
        a.playableIn(context) &&
        !ids.contains(a.activityId)) {
      ids.add(a.activityId);
    }
  }
  return ids;
});

/// Whether an activity is offered to the child here (U01): in a center
/// session always (the specialist reads the question); a child playing
/// alone only gets activities whose words are all recorded in the app's
/// language ([LoadedActivity.needsReader]).
final offeredHereProvider = Provider<bool Function(LoadedActivity)>((ref) {
  if (ref.watch(playContextProvider) == PlayContext.centerSession) {
    return (_) => true;
  }
  final locale = ref.watch(localeProvider).languageCode == 'en'
      ? ContentLocale.en
      : ContentLocale.ar;
  final child = ref.watch(childGenderProvider) == ChildGender.girl
      ? Addressee.girl
      : Addressee.boy;
  return (activity) => !activity.needsReader(locale, child);
});

/// The demo activity after [activityId] that is offered here (round
/// robin, «نشاط جديد»); [activityId] itself when there is no other.
final nextDemoActivityProvider = FutureProvider.family<String, String>((
  ref,
  activityId,
) async {
  final offered = ref.watch(offeredHereProvider);
  final start = demoActivityIds.indexOf(activityId) + 1;
  for (var i = 0; i < demoActivityIds.length; i++) {
    final id = demoActivityIds[(start + i) % demoActivityIds.length];
    if (id == activityId) continue;
    final activity = await firstActivityResult(ref, id);
    if (activity != null && offered(activity)) return id;
  }
  return activityId;
});

/// The assigned activities of [SkillWorld] (FR-CM-03): those whose config
/// `domain` is the world's taxonomy domain, in assignment order. The
/// domain is read from each activity's config, never from its id.
///
/// An activity that cannot be loaded or played on this app version (bad
/// data, engine not registered) or that needs an adult reader
/// ([offeredHereProvider]) is left out: the child only sees games that
/// open and can be understood.
final worldActivitiesProvider =
    FutureProvider.family<List<LoadedActivity>, SkillWorld>((ref, world) async {
      final ids = ref.watch(assignedActivityIdsProvider);
      final offered = ref.watch(offeredHereProvider);
      final loaded = await Future.wait([
        for (final id in ids) firstActivityResult(ref, id),
      ]);
      return [
        for (final a in loaded)
          if (a != null &&
              a.config.domain.value == world.domainCode &&
              offered(a))
            a,
      ];
    });

/// The games played on this device by a child without a specialist's plan,
/// oldest first (BK-129); empty for a child with an account, whose plan is
/// never changed. Read again every time. Without readable results the games
/// come as they always did.
Future<List<PlayRun>> _playRuns(Ref ref, {DateTime? before}) async {
  if (isAccountChild(ref.watch(currentChildProvider).childRef)) return const [];
  final childRef = ref.watch(childResultRefProvider);
  final now = ref.watch(clockProvider)();
  final events = <ResultEvent>[];
  // Only a sink the player already made (no database opened for this).
  if (ref.read(resultSinkProvider.exists)) {
    final sink = ref.read(resultSinkProvider);
    if (sink is OutboxResultSink) events.addAll(sink.unsaved);
  }
  try {
    // Read, not watched: a store that cannot open is tried again and again
    // (Riverpod), and every try would start this one anew.
    final read = ref.read(storedResultsReaderProvider);
    events.addAll(
      await _inTime(
        ref,
        read(childRef, now.subtract(Duration(days: FitRules.placeholder.days))),
      ),
    );
  } on Object {
    // No readable store: only this session's.
  }
  return playRunsOf([
    for (final e in events)
      if (e.childRef == childRef &&
          (before == null || e.deviceTime.isBefore(before)))
        e,
  ]);
}

/// How long the results may take: the child never waits for them longer.
const Duration playRunsTimeout = Duration(seconds: 2);

/// [read], or an error after [playRunsTimeout].
Future<List<ResultEvent>> _inTime(Ref ref, Future<List<ResultEvent>> read) {
  final done = Completer<List<ResultEvent>>();
  final timer = Timer(playRunsTimeout, () {
    if (!done.isCompleted) {
      done.completeError(TimeoutException('results', playRunsTimeout));
    }
  });
  ref.onDispose(timer.cancel);
  read.then(
    (events) {
      timer.cancel();
      if (!done.isCompleted) done.complete(events);
    },
    onError: (Object e, StackTrace s) {
      timer.cancel();
      if (!done.isCompleted) done.completeError(e, s);
    },
  );
  return done.future;
}

/// The runs today's session is made from: those before today, so the
/// session stays the same all day.
final runsBeforeTodayProvider = FutureProvider<List<PlayRun>>((ref) {
  final now = ref.watch(clockProvider)().toLocal();
  return _playRuns(ref, before: DateTime(now.year, now.month, now.day));
});

/// The game after [activityId] in the same world, round robin, so a child
/// who chose a world stays in it (BK-127); [activityId] itself when it is
/// the only one. Without a specialist's plan the last results may ask for
/// a harder or an easier game first ([GameFit], BK-129).
final nextInWorldProvider = FutureProvider.autoDispose
    .family<String, ({SkillWorld world, String activityId})>((ref, from) async {
      // Alive until the answer is there, then forgotten: the results are
      // new after every game.
      final link = ref.keepAlive();
      try {
        final runs = await _playRuns(ref);
        final list = await ref.watch(
          worldActivitiesProvider(from.world).future,
        );
        if (list.isEmpty) return from.activityId;
        final at = list.indexWhere(
          (a) => a.config.activityId.value == from.activityId,
        );
        final fit = GameFit(list, runs);
        final next =
            (at < 0 ? null : fit.after(list[at])) ??
            fit.inPlaceOf(
              list[(at + 1) % list.length],
              taken: {if (at >= 0) list[at]},
            );
        return next.config.activityId.value;
      } finally {
        link.close();
      }
    });

/// The game after `activityId` for a child who chose `topic` in a world with
/// many games (BK-143), and the topic it belongs to. First the other games
/// of the topic the child has not finished today, in their order; when none
/// is left the child goes on in the world, from the next game of another
/// topic. The difficulty rule ([GameFit]) looks at the whole world as always
/// and is never overruled: a game of the topic it would replace by one of
/// another topic is passed over.
final nextInTopicProvider = FutureProvider.autoDispose
    .family<
      ({String activityId, WorldTopic topic}),
      ({SkillWorld world, WorldTopic topic, String activityId})
    >((ref, from) async {
      final link = ref.keepAlive();
      try {
        final runs = await _playRuns(ref);
        final list = await ref.watch(
          worldActivitiesProvider(from.world).future,
        );
        final at = list.indexWhere((a) => _id(a) == from.activityId);
        final next = at < 0
            ? null
            : _nextOfTopic(
                list,
                at,
                from.topic,
                runs,
                ref.read(clockProvider)().toLocal(),
              );
        return next == null
            ? (activityId: from.activityId, topic: from.topic)
            : (activityId: _id(next), topic: WorldTopic.of(next));
      } finally {
        link.close();
      }
    });

String _id(LoadedActivity a) => a.config.activityId.value;

LoadedActivity? _nextOfTopic(
  List<LoadedActivity> list,
  int at,
  WorldTopic topic,
  List<PlayRun> runs,
  DateTime now,
) {
  final played = list[at];
  bool own(LoadedActivity a) => WorldTopic.of(a) == topic;
  final fit = GameFit(list, runs);
  final asked = fit.after(played);
  if (asked != null && own(asked)) return asked;

  final today = {
    for (final r in runs)
      if (r.completed &&
          r.endedAt != null &&
          _sameDate(r.endedAt!.toLocal(), now))
        r.activityId,
  };
  // Without readable results the topic is walked through once, to its end:
  // the child never goes round in it for ever.
  final known = today.contains(_id(played));
  final rest = [...list.skip(at + 1), if (known) ...list.take(at)];
  for (final planned in rest) {
    if (!own(planned) || today.contains(_id(planned))) continue;
    final game = fit.inPlaceOf(planned, taken: {played});
    if (own(game) && !today.contains(_id(game))) return game;
  }
  if (asked != null) return asked;
  for (final planned in [...list.skip(at + 1), ...list.take(at)]) {
    if (!own(planned)) return fit.inPlaceOf(planned, taken: {played});
  }
  return null;
}

/// Games of one day for a child without a specialist's plan (BK-127): a
/// short, varied session, other games every day. Short on purpose: the
/// session ends, it does not go on for ever (NFR-SAFE-04).
/// [Assumption – pending D6] the number.
const int dailySessionSize = 5;

/// [size] of [all] for [day]. The session walks through the worlds in turn
/// (five games come from five worlds when there are that many) and every
/// time a world has its turn again it gives its next game, so all games
/// come round. The same day gives the same session. Easier games first.
///
/// [runs]: the games played before that day; a kind of game that went well
/// or was hard gives a harder or an easier one of the same world in its
/// place ([GameFit], BK-129). Without runs nothing changes.
List<LoadedActivity> dailySession(
  List<LoadedActivity> all,
  DateTime day, {
  int size = dailySessionSize,
  List<PlayRun> runs = const [],
}) {
  if (all.length <= size) return all;
  final perDomain = <String, List<LoadedActivity>>{};
  for (final a in all) {
    perDomain.putIfAbsent(a.config.domain.value, () => []).add(a);
  }
  final pools = perDomain.values.toList();
  final dayNumber =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final fit = GameFit(all, runs);
  final chosen = <LoadedActivity>{};
  for (var turn = dayNumber * size; chosen.length < size; turn++) {
    final pool = pools[turn % pools.length];
    final planned = pool[(turn ~/ pools.length) % pool.length];
    chosen.add(fit.inPlaceOf(planned, taken: chosen));
  }
  final picked = [for (final (i, a) in chosen.indexed) (order: i, activity: a)];
  picked.sort((a, b) {
    final c = (a.activity.config.difficulty ?? '').compareTo(
      b.activity.config.difficulty ?? '',
    );
    return c != 0 ? c : a.order.compareTo(b.order);
  });
  return [for (final p in picked) p.activity];
}

/// The worlds with at least one game for the child now (U14), from the
/// same list the worlds open with.
final worldsWithGamesProvider = FutureProvider<Set<SkillWorld>>((ref) async {
  final lists = await Future.wait([
    for (final w in SkillWorld.values)
      ref.watch(worldActivitiesProvider(w).future),
  ]);
  return {
    for (final (i, list) in lists.indexed)
      if (list.isNotEmpty) SkillWorld.values[i],
  };
});

/// Ids of the activities the child finished on the device's current local
/// date (BK-064, user decision 2026-12-19: a light "played today" check on
/// the world cards; the card stays playable, no score, no penalty).
///
/// "Finished" = an `activity_ended` event with `completed: true` of the
/// demo child ([demoChildRefUuid], the one the player writes, pending
/// D27) whose device time falls on today's local date ([clockProvider]).
/// Read from the stored results and from events the device could not
/// store this session. If the results cannot be read, no check is shown.
/// Auto-disposed: a world opened again (after a game) reads them anew.
final playedTodayProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  final now = ref.watch(clockProvider)().toLocal();
  final childRef = ref.watch(childResultRefProvider);
  final startOfDay = DateTime(now.year, now.month, now.day);
  final events = <ResultEvent>[];
  // Only a sink the player already made (no database opened for this).
  if (ref.read(resultSinkProvider.exists)) {
    final sink = ref.read(resultSinkProvider);
    if (sink is OutboxResultSink) events.addAll(sink.unsaved);
  }
  try {
    final read = ref.watch(storedResultsReaderProvider);
    events.addAll(await read(childRef, startOfDay));
  } on Object {
    // No readable store (no cipher or key storage): only this session's.
  }
  return {
    for (final e in events)
      if (e.childRef == childRef &&
          e.eventType == ResultEventType.activityEnded &&
          e.payload['completed'] == true &&
          _sameDate(e.deviceTime.toLocal(), now))
        e.activityId.value,
  };
});

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The first outcome of loading [id]: the activity, or null when it fails.
/// Not `.future`: Riverpod retries a failing provider and its future only
/// ends after the last retry, which would keep the world loading.
Future<LoadedActivity?> firstActivityResult(Ref ref, String id) {
  final done = Completer<LoadedActivity?>();
  final sub = ref.listen<AsyncValue<LoadedActivity>>(activityProvider(id), (
    _,
    next,
  ) {
    if (done.isCompleted) return;
    if (next.hasError) {
      done.complete(null);
    } else if (next.hasValue) {
      done.complete(next.value);
    }
  }, fireImmediately: true);
  return done.future.whenComplete(sub.close);
}

/// Card title of [activity] in [locale]: the activity's own `title` in its
/// content strings when it has one (written with the content, per
/// locale), otherwise the name of its engine from the ARB files.
String activityCardTitle(
  LoadedActivity activity,
  ContentLocale locale,
  AppLocalizations l10n, {
  Addressee addressee = Addressee.boy,
}) {
  final strings = activity.strings[locale];
  if (strings != null && strings.has('title')) {
    return strings.text('title', addressee: addressee);
  }
  return switch (activity.config.engineId.value) {
    'ENG.ODD_ONE_OUT' => l10n.activityNameOddOneOut,
    'ENG.MATCH_IDENTICAL' => l10n.activityNameMatchIdentical,
    'ENG.CATEGORY_SORT' => l10n.activityNameCategorySort,
    'ENG.MEMORY_CARDS' => l10n.activityNameMemoryCards,
    _ => l10n.activityNameDefault,
  };
}

/// A few items of the activity's own content set, chosen so the card
/// picture hints at the game (BK-064, no new image assets):
/// - odd one out: two alike and the different one in the middle (by the
///   activity's `basis`, shape or colour);
/// - match identical and memory cards: a pair of the same item;
/// - category sort: one item of each bin;
/// - emotions: as many faces as the game shows, of its own emotions, so the
///   games differ (BK-149, C83);
/// - games that name their items (steps of a routine, things asked for,
///   pictures to colour, builds, cards of a sentence): the first of them;
/// - other engines: the first items of the set.
///
/// The choice is fixed per activity (the same picture every time).
List<ContentItem> activityPreviewItems(LoadedActivity activity) {
  // Only the items the activity plays with (contentRef.itemTags), so the
  // picture never shows an item the game does not use.
  final wanted = activity.config.contentRef.itemTags;
  final tagged = [
    for (final item in activity.content.items)
      if (item.matches(wanted)) item,
  ];
  final items = tagged.isEmpty ? activity.content.items : tagged;
  final params = activity.config.engineParams;
  // Start item: fixed per activity id, so two cards of one engine differ.
  final seed = activity.config.activityId.value.codeUnits.fold<int>(
    0,
    (sum, c) => (sum * 31 + c) % 2147483647,
  );
  final first = items[seed % items.length];

  ContentItem? other(bool Function(ContentItem item) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }

  // Games whose config names their items: the first of those, in the order
  // of the game (BK-131).
  final named = [
    for (final id in _namedItems(params))
      ?activity.content.items.where((i) => i.itemId == id).firstOrNull,
  ];
  if (named.length > 1) return named.take(3).toList();

  switch (activity.config.engineId.value) {
    case 'ENG.ODD_ONE_OUT':
      final basis = params['basis'];
      if (basis is String) {
        final rest = first.tags.entries.where((e) => e.key != basis);
        final odd =
            other(
              (i) =>
                  i.tags[basis] != first.tags[basis] &&
                  rest.every((e) => i.tags[e.key] == e.value),
            ) ??
            other((i) => i.tags[basis] != first.tags[basis]);
        if (odd != null) return [first, odd, first];
      }
      return _distinct(items, first, 3);
    case 'ENG.MATCH_IDENTICAL':
    case 'ENG.MEMORY_CARDS':
      return [first, first];
    case 'ENG.CATEGORY_SORT':
      final sortBy = params['sortBy'];
      final bins = params['bins'];
      if (sortBy is String && bins is List) {
        final picked = [
          for (final bin in bins) ?other((i) => i.tags[sortBy] == bin),
        ];
        if (picked.length >= 2) return picked.take(3).toList();
      }
      return _distinct(items, first, 3);
    case 'ENG.EMOTION_FACES':
      final set = params['emotionSet'];
      final count = params['optionsCount'];
      if (set is List<Object?> && count is int) {
        // One character per card; the emotions in the order of the game.
        final who = seed.isEven ? 'boy' : 'girl';
        final faces = [
          for (final emotion in set)
            ?other(
              (i) => i.tags['emotion'] == emotion && i.tags['character'] == who,
            ),
        ];
        if (faces.length >= 2) return faces.take(count.clamp(2, 4)).toList();
      }
      return _distinct(items, first, 3);
    default:
      return _distinct(items, first, 3);
  }
}

/// Item ids a game lists in its `engineParams`.
List<String> _namedItems(Map<String, Object?> params) => [
  for (final (key, field) in const [
    ('steps', null),
    ('pictures', null),
    ('commands', 'target'),
    ('builds', 'item'),
    ('sentence', 'item'),
  ])
    if (params[key] case final List<Object?> list)
      for (final e in list)
        if ((field == null ? e : (e is Map ? e[field] : null))
            case final String id)
          id,
];

/// [count] items starting at [first], in set order.
List<ContentItem> _distinct(
  List<ContentItem> items,
  ContentItem first,
  int count,
) {
  final start = items.indexOf(first);
  return [
    for (var i = 0; i < count && i < items.length; i++)
      items[(start + i) % items.length],
  ];
}
