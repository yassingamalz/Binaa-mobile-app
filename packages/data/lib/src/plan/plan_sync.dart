import 'dart:async';
import 'dart:convert';

import '../cache/local_cache.dart';
import 'child_plan.dart';
import 'remote_plan_api.dart';

/// Cached plan snapshots and pending settings edits per child, in the
/// [LocalCache] (BK-050, FR-SY-01, NFR-OFF-01). Keys:
/// `plan:<childId>`, `comfort_pending:<childId>`, `avatar_pending:<childId>`.
class ChildPlanStore {
  ChildPlanStore(this._cache);

  final LocalCache _cache;

  static String planKey(String childId) => 'plan:$childId';
  static String comfortPendingKey(String childId) => 'comfort_pending:$childId';
  static String avatarPendingKey(String childId) => 'avatar_pending:$childId';

  /// The cached snapshot of [childId], or null (none, or unreadable).
  Future<ChildPlanSnapshot?> load(String childId) async {
    final json = await _decode(planKey(childId));
    if (json == null) return null;
    try {
      final s = ChildPlanSnapshot.fromJson(json);
      return s.childId == childId ? s : null;
    } on FormatException {
      return null;
    }
  }

  /// Stores [snapshot] under its child.
  Future<void> save(ChildPlanSnapshot snapshot) =>
      _cache.write(planKey(snapshot.childId), jsonEncode(snapshot.toJson()));

  /// A comfort edit not yet confirmed by the server (its `rowVersion` is
  /// the server version it was based on).
  Future<PlanComfortSettings?> pendingComfort(String childId) async {
    final json = await _decode(comfortPendingKey(childId));
    return json is Map ? PlanComfortSettings.fromJson(json) : null;
  }

  Future<void> setPendingComfort(String childId, PlanComfortSettings c) =>
      _cache.write(comfortPendingKey(childId), jsonEncode(c.toJson()));

  Future<void> clearPendingComfort(String childId) =>
      _cache.delete(comfortPendingKey(childId));

  /// An avatar not yet confirmed by the server.
  Future<Map<String, String>?> pendingAvatar(String childId) async {
    final json = await _decode(avatarPendingKey(childId));
    if (json is! Map) return null;
    return {
      for (final e in json.entries)
        if (e.value is String) '${e.key}': e.value as String,
    };
  }

  Future<void> setPendingAvatar(String childId, Map<String, String> avatar) =>
      _cache.write(avatarPendingKey(childId), jsonEncode(avatar));

  Future<void> clearPendingAvatar(String childId) =>
      _cache.delete(avatarPendingKey(childId));

  /// Removes everything cached for [childId] (unlink, sign-out purge,
  /// FR-ID-10, NFR-OFF-10).
  Future<void> purgeChild(String childId) async {
    await _cache.delete(planKey(childId));
    await _cache.delete(comfortPendingKey(childId));
    await _cache.delete(avatarPendingKey(childId));
  }

  Future<Object?> _decode(String key) async {
    final text = await _cache.read(key);
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// Result of [PlanSync.refresh].
enum PlanRefreshStatus {
  /// The server snapshot was pulled and cached.
  updated,

  /// No backend configured: the cached snapshot (if any) is returned.
  noBackend,

  /// The pull failed: the cached snapshot (if any) is returned with the
  /// error category.
  failed,
}

/// What [PlanSync.refresh] returns.
final class PlanRefreshOutcome {
  const PlanRefreshOutcome({
    required this.snapshot,
    required this.status,
    this.error,
  });

  /// The snapshot to show (server or cache); null when nothing is cached
  /// and the pull failed.
  final ChildPlanSnapshot? snapshot;
  final PlanRefreshStatus status;

  /// Set when [status] is [PlanRefreshStatus.failed].
  final PlanErrorCategory? error;
}

/// Server pull with a local cache (BK-050, FR-SY-01, FR-SY-05, NFR-OFF-01,
/// NFR-OFF-06).
///
/// - The app plays from [cached]; [refresh] pulls when online.
/// - Comfort and avatar edits go to the cache first (the child's next
///   activity uses them at once, even offline), are kept as pending and are
///   sent now or on the next [refresh].
/// - A stale comfort edit (`conflict`) is dropped and the server value wins
///   (NFR-OFF-06).
///
/// Calls for the same child run one after the other. Nothing is logged.
class PlanSync {
  PlanSync({required this._store, this._remote});

  final ChildPlanStore _store;
  final RemotePlanApi? _remote;
  final Map<String, Future<void>> _tails = {};

  /// True when a backend is configured.
  bool get hasBackend => _remote != null;

  /// The cached snapshot of [childId] (offline play), or null.
  Future<ChildPlanSnapshot?> cached(String childId) => _store.load(childId);

  /// Sends pending edits, then pulls and caches the server snapshot.
  Future<PlanRefreshOutcome> refresh(String childId) =>
      _serial(childId, () => _refresh(childId));

  /// Saves comfort settings for [childId]: cache first (pending), then the
  /// server. `settings.rowVersion` must be the version the edit is based on
  /// (the cached `comfort.rowVersion`). Returns the snapshot now cached.
  Future<ChildPlanSnapshot> setComfort(
    String childId,
    PlanComfortSettings settings,
  ) => _serial(childId, () async {
    final base = await _snapshotOrEmpty(childId);
    final local = base.copyWith(comfort: settings);
    await _store.save(local);
    await _store.setPendingComfort(childId, settings);
    final remote = _remote;
    if (remote == null) return local;
    try {
      final stored = await remote.saveComfort(childId, settings);
      await _store.clearPendingComfort(childId);
      final next = local.copyWith(comfort: stored);
      await _store.save(next);
      return next;
    } on RemotePlanException catch (e) {
      if (_dropEdit(e.category)) {
        await _store.clearPendingComfort(childId);
        final r = await _refresh(childId);
        return r.snapshot ?? local;
      }
      return local; // offline, auth, forbidden, server: stays pending
    }
  });

  /// Saves the avatar (preset IDs) for [childId]: cache first (pending),
  /// then the server best effort. Returns the snapshot now cached.
  Future<ChildPlanSnapshot> setAvatar(
    String childId,
    Map<String, String> avatar,
  ) => _serial(childId, () async {
    final base = await _snapshotOrEmpty(childId);
    final local = base.copyWith(avatar: avatar);
    await _store.save(local);
    await _store.setPendingAvatar(childId, avatar);
    final remote = _remote;
    if (remote == null) return local;
    try {
      final stored = await remote.saveAvatar(childId, avatar);
      await _store.clearPendingAvatar(childId);
      final next = local.copyWith(avatar: stored);
      await _store.save(next);
      return next;
    } on RemotePlanException catch (e) {
      if (_dropEdit(e.category)) await _store.clearPendingAvatar(childId);
      return local;
    }
  });

  /// Removes the cache and pending edits of [childId].
  Future<void> purgeChild(String childId) =>
      _serial(childId, () => _store.purgeChild(childId));

  /// The server refused the edit for good: drop it, the server wins.
  static bool _dropEdit(PlanErrorCategory c) =>
      c == PlanErrorCategory.conflict || c == PlanErrorCategory.invalid;

  Future<ChildPlanSnapshot> _snapshotOrEmpty(String childId) async =>
      await _store.load(childId) ??
      ChildPlanSnapshot(childId: childId, fetchedAt: DateTime.now().toUtc());

  Future<PlanRefreshOutcome> _refresh(String childId) async {
    final remote = _remote;
    if (remote == null) {
      return PlanRefreshOutcome(
        snapshot: await _store.load(childId),
        status: PlanRefreshStatus.noBackend,
      );
    }

    // 1. Pending edits first, so the pull returns them.
    final comfort = await _store.pendingComfort(childId);
    if (comfort != null) {
      try {
        await remote.saveComfort(childId, comfort);
        await _store.clearPendingComfort(childId);
      } on RemotePlanException catch (e) {
        if (_dropEdit(e.category)) await _store.clearPendingComfort(childId);
      }
    }
    final avatar = await _store.pendingAvatar(childId);
    if (avatar != null) {
      try {
        await remote.saveAvatar(childId, avatar);
        await _store.clearPendingAvatar(childId);
      } on RemotePlanException catch (e) {
        if (_dropEdit(e.category)) await _store.clearPendingAvatar(childId);
      }
    }

    // 2. Pull.
    ChildPlanSnapshot fetched;
    try {
      fetched = await remote.fetch(childId);
    } on RemotePlanException catch (e) {
      return PlanRefreshOutcome(
        snapshot: await _store.load(childId),
        status: PlanRefreshStatus.failed,
        error: e.category,
      );
    }

    // 3. Edits still unsent stay visible on top of the server snapshot.
    final stillComfort = await _store.pendingComfort(childId);
    final stillAvatar = await _store.pendingAvatar(childId);
    final shown = fetched.copyWith(comfort: stillComfort, avatar: stillAvatar);
    await _store.save(shown);
    return PlanRefreshOutcome(
      snapshot: shown,
      status: PlanRefreshStatus.updated,
    );
  }

  /// Runs [action] after earlier calls for the same child finished.
  Future<T> _serial<T>(String childId, Future<T> Function() action) {
    final previous = _tails[childId] ?? Future<void>.value();
    final result = previous.then((_) => action());
    final tail = result.then<void>((_) {}, onError: (Object _) {});
    _tails[childId] = tail;
    unawaited(
      tail.then((_) {
        if (identical(_tails[childId], tail)) _tails.remove(childId);
      }),
    );
    return result;
  }
}
