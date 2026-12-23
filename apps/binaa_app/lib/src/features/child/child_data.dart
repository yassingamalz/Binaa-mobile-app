/// Child-mode data (BK-063, BK-066, BK-067, BK-078; BK-050 server pull).
///
/// - The plan, the comfort settings and the avatar come from the cached
///   `child_device_plan` snapshot ([PlanSync], FR-SY-01): child mode plays
///   from the cache and pulls the server copy in the background when a
///   backend and a signed-in session exist (FR-SY-05). Offline nothing
///   changes for the child and no sync text is shown (FR-CM-18).
/// - The demo build (no accounts) uses a FICTIONAL demo plan: the demo
///   activities of the player (D71), today = the first ones.
///   **[Assumption – pending D7]** development backend only.
library;

import 'dart:async';

import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../child/world_activities.dart';
import '../../data/local_results.dart';
import '../../data/sync.dart';
import '../../play/activity_catalog.dart';
import '../auth/session.dart';
import 'child_comfort.dart' show childComfortSettingsProvider;
import 'child_progress.dart';

final RegExp _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// True for a child of a real account (pseudonymous UUID), false for the
/// demo child.
bool isAccountChild(String childRef) => isUuid(childRef);

/// True for an id of the server.
bool isUuid(String id) => _uuid.hasMatch(id);

/// The child UUID written into result events: the active child's, or the
/// demo child's fictional UUID ([demoChildRefUuid]).
final childResultRefProvider = Provider<String>((ref) {
  final childRef = ref.watch(currentChildProvider).childRef;
  return isAccountChild(childRef) ? childRef : demoChildRefUuid;
});

/// Where results are played (FR-CS-02): child mode opened by a specialist
/// (S01) is a center session, otherwise home.
final playContextProvider = Provider<PlayContext>((ref) {
  final owner = ref.watch(sessionProvider.select((s) => s.owner));
  return owner == ChildModeOwner.specialist
      ? PlayContext.centerSession
      : PlayContext.home;
});

/// The key–value cache in the encrypted local database (BK-050).
final localCacheProvider = Provider<LocalCache>(
  (ref) => LocalCache(ref.watch(localDatabaseProvider)),
);

/// The server side of the plan pull, or null (no backend or no session).
final remotePlanApiProvider = Provider<RemotePlanApi?>((ref) {
  final transport = ref.watch(rpcTransportProvider);
  final tokens = ref.watch(sessionTokensProvider);
  if (transport == null || tokens == null) return null;
  return SupabaseRemotePlanApi(transport: transport, tokens: tokens);
});

/// Plan pull and cache (BK-050).
final planSyncProvider = Provider<PlanSync>(
  (ref) => PlanSync(
    store: ChildPlanStore(ref.watch(localCacheProvider)),
    remote: ref.watch(remotePlanApiProvider),
  ),
);

/// The FICTIONAL plan of the demo child: every demo activity assigned,
/// every day, at home and at the center.
ChildPlanSnapshot demoPlanSnapshot(DateTime now) => ChildPlanSnapshot(
  childId: demoChildRefUuid,
  fetchedAt: now,
  assignments: [
    for (final (i, id) in demoActivityIds.indexed)
      PlanAssignment(
        assignmentId: '',
        activityId: id,
        activityVersion: 1,
        place: 'both',
        orderIndex: i,
        status: 'active',
      ),
  ],
);

/// The current child's plan snapshot (cache first, then the server).
final childPlanProvider =
    AsyncNotifierProvider<ChildPlanController, ChildPlanSnapshot>(
      ChildPlanController.new,
    );

class ChildPlanController extends AsyncNotifier<ChildPlanSnapshot> {
  String get _childRef => ref.read(currentChildProvider).childRef;

  @override
  Future<ChildPlanSnapshot> build() async {
    final childRef = ref.watch(currentChildProvider).childRef;
    final now = ref.read(clockProvider)();
    if (!isAccountChild(childRef)) return demoPlanSnapshot(now);
    final sync = ref.watch(planSyncProvider);
    ChildPlanSnapshot? cached;
    try {
      cached = await sync.cached(childRef);
    } on Object {
      cached = null;
    }
    // The server copy replaces the cache when it arrives (FR-SY-05).
    if (sync.hasBackend) unawaited(_pull(sync, childRef));
    return cached ?? ChildPlanSnapshot(childId: childRef, fetchedAt: now);
  }

  Future<void> _pull(PlanSync sync, String childRef) async {
    try {
      final outcome = await sync.refresh(childRef);
      final snapshot = outcome.snapshot;
      if (snapshot != null && _childRef == childRef) {
        state = AsyncData(snapshot);
      }
    } on Object {
      // Offline or no database: the child keeps playing from the cache.
    }
  }

  /// Pulls the server copy now (e.g. after a parent saved settings).
  Future<void> refresh() async {
    final childRef = _childRef;
    if (!isAccountChild(childRef)) return;
    await _pull(ref.read(planSyncProvider), childRef);
  }

  ChildPlanSnapshot get _current =>
      state.value ??
      ChildPlanSnapshot(
        childId: _childRef,
        fetchedAt: ref.read(clockProvider)(),
      );

  /// The guardian changed the comfort settings (BK-066, P05): applied at
  /// once, sent to the server now or at the next sync.
  Future<void> setComfort(PlanComfortSettings comfort) async {
    final childRef = _childRef;
    state = AsyncData(_current.copyWith(comfort: comfort));
    if (!isAccountChild(childRef)) return;
    try {
      final saved = await ref
          .read(planSyncProvider)
          .setComfort(childRef, comfort);
      if (_childRef == childRef) state = AsyncData(saved);
    } on Object {
      // Kept in memory for the session.
    }
  }

  /// The child picked an avatar character or frame (C08).
  Future<void> setAvatar(AvatarChoice choice) async {
    final childRef = _childRef;
    final config = choice.toConfig();
    state = AsyncData(_current.copyWith(avatar: config));
    if (!isAccountChild(childRef)) return;
    try {
      final saved = await ref
          .read(planSyncProvider)
          .setAvatar(childRef, config);
      if (_childRef == childRef) state = AsyncData(saved);
    } on Object {
      // Kept in memory for the session.
    }
  }
}

/// Comfort settings of the current child (BK-066, D33). A fictional child
/// (no server) has its own only once the parent changed them (BK-147);
/// until then null, and the adult settings of A06 apply.
final childComfortProvider = Provider<PlanComfortSettings?>((ref) {
  final childRef = ref.watch(currentChildProvider).childRef;
  if (!isAccountChild(childRef)) {
    final own = ref.watch(childComfortSettingsProvider(childRef)).value;
    return own != null && own.saved ? own.comfort : null;
  }
  return ref.watch(childPlanProvider).value?.comfort;
});

/// Accommodations set by the specialist (read-only, D33): numerals (D16)
/// and tap-to-place.
final childAccommodationsProvider = Provider<PlanAccommodations>(
  (ref) =>
      ref.watch(childPlanProvider).value?.accommodations ??
      const PlanAccommodations(),
);

/// Motor access of the current child (BK-094, NFR-A11Y-10, NFR-A11Y-14):
/// the specialist's accommodations as the engines' [MotorAccess]. Every
/// engine's play area follows it ([MotorAccessScope] in the player).
final childMotorAccessProvider = Provider<MotorAccess>(
  (ref) => motorAccessOf(ref.watch(childAccommodationsProvider)),
);

/// [MotorAccess] of [a]; [MotorAccess.none] when nothing is switched on.
MotorAccess motorAccessOf(PlanAccommodations a) {
  if (!a.motorAccessOn) return MotorAccess.none;
  final interval = a.scanIntervalMs;
  return MotorAccess(
    ignoreRepeat: Duration(milliseconds: a.ignoreRepeatMs),
    firstTouchOnly: a.wholeHandTaps,
    scan: SwitchScanMode.fromWire(a.switchScan),
    scanInterval: interval == null
        ? MotorAccess.defaultScanInterval
        : Duration(milliseconds: interval),
  );
}

/// The guidance voice is on: the adult switch of A06 and, in child mode,
/// the child's own sound setting (BK-066).
final effectiveSoundOnProvider = Provider<bool>(
  (ref) =>
      ref.watch(appPreferencesProvider.select((p) => p.soundOn)) &&
      (ref.watch(childComfortProvider)?.soundOn ?? true),
);

/// The avatar of the current child (C01 greeting, C08).
final avatarChoiceProvider = Provider<AvatarChoice>((ref) {
  final config = ref.watch(childPlanProvider).value?.avatar;
  return config == null
      ? const AvatarChoice()
      : AvatarChoice.fromConfig(config);
});

/// One activity of today's list (C03).
@immutable
class TodayItem {
  const TodayItem({required this.activity, this.assignmentId});

  final LoadedActivity activity;

  /// The assignment played; null in the demo (free practice).
  final String? assignmentId;

  String get activityId => activity.config.activityId.value;
}

/// How many demo activities are "today" (the demo profile's number).
int _demoTodayCount(Ref ref) =>
    ref.read(currentChildProvider).todayActivityCount;

/// Today's assigned activities (FR-CM-02): due today on the device's local
/// date, playable in this context (home or center), in the specialist's
/// order; activities this app version cannot play, or that need an adult
/// reader ([offeredHereProvider]), are left out. The demo child has no
/// specialist's order: it gets the [dailySession] of the day.
final todayActivitiesProvider = FutureProvider<List<TodayItem>>((ref) async {
  final plan = await ref.watch(childPlanProvider.future);
  final now = ref.watch(clockProvider)().toLocal();
  final context = ref.watch(playContextProvider);
  final offered = ref.watch(offeredHereProvider);
  final demo = !isAccountChild(ref.watch(currentChildProvider).childRef);
  final due = [
    for (final a in plan.assignments)
      if (a.status == 'active' && a.isDueOn(now) && a.playableIn(context.wire))
        a,
  ]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
  final seen = <String>{};
  final picked = [
    for (final a in due)
      if (seen.add(a.activityId)) a,
  ];
  final loaded = await Future.wait([
    for (final a in picked) firstActivityResult(ref, a.activityId),
  ]);
  final items = [
    for (final (i, activity) in loaded.indexed)
      if (activity != null && offered(activity))
        TodayItem(
          activity: activity,
          assignmentId: picked[i].assignmentId.isEmpty
              ? null
              : picked[i].assignmentId,
        ),
  ];
  if (!demo) return items;
  // Awaited: the first answer is the session of the whole day (BK-129).
  final runs = await ref.watch(runsBeforeTodayProvider.future);
  final session = dailySession(
    [for (final i in items) i.activity],
    now,
    size: _demoTodayCount(ref),
    runs: runs,
  );
  return [for (final a in session) TodayItem(activity: a)];
});

/// The encrypted cache, or null when this device cannot open one.
final optionalCacheProvider = Provider<LocalCache?>((ref) {
  try {
    return ref.watch(localCacheProvider);
  } on Object {
    return null;
  }
});

/// Progress of the current child, on the device (BK-067).
final childProgressStoreProvider = Provider<ChildProgressStore>(
  (ref) => ChildProgressStore(ref.watch(optionalCacheProvider)),
);

final childProgressProvider =
    AsyncNotifierProvider<ChildProgressController, ChildProgress>(
      ChildProgressController.new,
    );

class ChildProgressController extends AsyncNotifier<ChildProgress> {
  @override
  Future<ChildProgress> build() async {
    final childRef = ref.watch(childResultRefProvider);
    final demo = !isAccountChild(ref.watch(currentChildProvider).childRef);
    final stored = await ref.watch(childProgressStoreProvider).load(childRef);
    final base = stored ?? (demo ? demoChildProgress : const ChildProgress());
    final serverStars = ref.watch(
      childPlanProvider.select((p) => p.value?.starsTotal ?? 0),
    );
    return base.mergeServer(serverStars);
  }

  /// An activity of [domainCode] was completed to the end.
  Future<void> recordCompletion(String domainCode) async {
    final childRef = ref.read(childResultRefProvider);
    final current = state.value ?? await future;
    final next = current.withCompletion(domainCode);
    state = AsyncData(next);
    await ref.read(childProgressStoreProvider).save(childRef, next);
  }
}
