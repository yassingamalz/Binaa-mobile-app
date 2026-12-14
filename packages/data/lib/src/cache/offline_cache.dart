import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';

import '../outbox/outbox.dart';
import '../remote/remote_api.dart';
import '../store/local_store.dart';
import 'cache_models.dart';

/// Finds media asset IDs in activity config, locale rows and content
/// bundles. The content format is not frozen yet, so this is pluggable.
typedef AssetIdExtractor = Set<String> Function(Object? json);

final RegExp _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final RegExp _assetKey = RegExp(
  'asset|audio|image|media',
  caseSensitive: false,
);

/// Default [AssetIdExtractor] [Assumption – pending the content schema of
/// packages/content]: every UUID string found under a key whose name
/// contains `asset`, `audio`, `image` or `media` (e.g. `assetId`,
/// `instruction_audio_id`, `imageAssetIds`), at any depth.
Set<String> defaultAssetIdExtractor(Object? json) {
  final found = <String>{};
  void collect(Object? v) {
    if (v is String && _uuid.hasMatch(v)) {
      found.add(v.toLowerCase());
    } else if (v is List) {
      v.forEach(collect);
    }
  }

  void walk(Object? node) {
    if (node is Map) {
      for (final e in node.entries) {
        if (e.key is String && _assetKey.hasMatch(e.key as String)) {
          collect(e.value);
        }
        walk(e.value);
      }
    } else if (node is List) {
      node.forEach(walk);
    }
  }

  walk(json);
  return found;
}

/// An assignment as listed for a child, with whether it can be played from
/// the cache right now.
final class AssignmentView {
  /// Creates the view.
  const AssignmentView(this.cached, {required this.playableOffline});

  /// Assignment and plan version.
  final CachedAssignment cached;

  /// True when activity version, content and all assets are cached.
  final bool playableOffline;

  /// The assignment.
  Assignment get assignment => cached.assignment;
}

/// Encrypted on-device cache of what the signed-in adult may play: children
/// (minimal profile), assignments, activity versions, content bundles,
/// media and child settings (FR-SY-01, NFR-OFF-01). The server is
/// authoritative (NFR-OFF-06 a); only assigned content is cached.
final class OfflineCache {
  /// Creates the cache on [store]. [outbox] provides queued comfort
  /// changes that are shown on top of the cached server values.
  OfflineCache(
    this._store,
    this._outbox, {
    Clock? clock,
    AssetIdExtractor assetIdExtractor = defaultAssetIdExtractor,
  }) : _clockOverride = clock,
       _extractAssets = assetIdExtractor;

  final LocalStore _store;
  final Outbox _outbox;
  final Clock? _clockOverride;
  Clock get _clock => _clockOverride ?? clock;
  final AssetIdExtractor _extractAssets;
  final Map<String, int> _pins = {};

  static const _children = 'cache_children';
  static const _assignments = 'cache_assignments';
  static const _comfort = 'cache_comfort';
  static const _accommodations = 'cache_accommodations';
  static const _activities = 'cache_activities';
  static const _bundles = 'cache_bundles';
  static const _assets = 'cache_assets';
  static const _meta = 'cache_meta';

  /// All cache collections (for purging).
  static const collections = [
    _children,
    _assignments,
    _comfort,
    _accommodations,
    _activities,
    _bundles,
    _assets,
    _meta,
  ];

  static String _blobKey(String assetId) => 'media:$assetId';

  static bool _placeFits(AssignmentPlace place, PlayContext context) =>
      place == AssignmentPlace.both ||
      (context == PlayContext.home
          ? place == AssignmentPlace.home
          : place == AssignmentPlace.center);

  // ---------------------------------------------------------------- writes

  /// Replaces children, assignments and settings with [snapshot]
  /// (server authoritative). Returns the IDs of children no longer visible;
  /// their cached data is purged and their queued setting changes dropped.
  /// Their queued result events stay in the outbox (docs/12 9.4).
  Future<Set<String>> applySnapshot(RemoteSnapshot snapshot) async {
    final before = (await _store.getAll(_children)).keys.toSet();
    final now = snapshot.children.map((c) => c.id).toSet();
    final removed = before.difference(now);
    await _store.write([
      for (final c in [_children, _assignments, _comfort, _accommodations])
        StoreOp.clear(c),
      for (final c in snapshot.children)
        if (c.status != ChildStatus.anonymised)
          StoreOp.put(_children, c.id, _minimalChild(c)),
      for (final a in snapshot.assignments)
        if (now.contains(a.childId))
          StoreOp.put(
            _assignments,
            a.id,
            CachedAssignment(
              a,
              planVersionId: snapshot.planVersionIds[a.planId],
            ).toJson(),
          ),
      for (final s in snapshot.comfort)
        if (now.contains(s.childId))
          StoreOp.put(_comfort, s.childId, s.toJson()),
      for (final s in snapshot.accommodations)
        if (now.contains(s.childId))
          StoreOp.put(_accommodations, s.childId, s.toJson()),
      StoreOp.put(_meta, 'snapshot', {
        'at': _clock.now().toUtc().toIso8601String(),
      }),
    ]);
    for (final id in removed) {
      await _outbox.dropCommandsFor(id);
    }
    return removed;
  }

  /// Only the fields the device needs; no birth date, no admin note
  /// (NFR-OFF-01, NFR-PRIV-13).
  static StoreRecord _minimalChild(Child c) => {
    'id': c.id,
    'center_id': c.centerId,
    'display_name': c.displayName,
    'content_locale': c.contentLocale.wire,
    'status': c.status.wire,
    'created_at': c.createdAt.toIso8601String(),
  };

  /// Stores activity versions (immutable).
  Future<void> putActivityVersions(Iterable<CachedActivityVersion> versions) =>
      _store.write([
        for (final v in versions)
          StoreOp.put(_activities, v.key.storageKey, v.toJson()),
      ]);

  /// Stores content bundles (immutable).
  Future<void> putBundles(Iterable<ContentBundle> bundles) => _store.write([
    for (final b in bundles)
      StoreOp.put(_bundles, b.key.storageKey, b.toJson()),
  ]);

  /// Stores media asset rows.
  Future<void> putAssetRefs(Iterable<MediaAssetRef> refs) => _store.write([
    for (final r in refs) StoreOp.put(_assets, r.id, r.toJson()),
  ]);

  /// Stores the bytes of [asset] after checking its SHA-256. Returns false
  /// (and stores nothing) if the bytes do not match.
  Future<bool> putAssetBytes(MediaAssetRef asset, Uint8List bytes) async {
    if (sha256.convert(bytes).toString() != asset.sha256.toLowerCase()) {
      return false;
    }
    await _store.writeBlob(_blobKey(asset.id), bytes);
    return true;
  }

  // ---------------------------------------------------------- what to fetch

  Future<List<CachedAssignment>> _activeAssignments(PlayContext context) async {
    final children = await _store.getAll(_children);
    return [
      for (final r in (await _store.getAll(_assignments)).values)
        CachedAssignment.fromJson(r),
    ].where((c) {
      final a = c.assignment;
      final child = children[a.childId];
      return a.status == AssignmentStatus.active &&
          a.kind == AssignmentKind.activity &&
          _placeFits(a.place, context) &&
          child != null &&
          child['status'] == ChildStatus.active.wire;
    }).toList();
  }

  /// Activity versions referenced by playable assignments but not cached.
  Future<Set<VersionKey>> missingActivityVersions(PlayContext context) async {
    final cached = (await _store.getAll(_activities)).keys.toSet();
    return {
      for (final a in await _activeAssignments(context))
        if (a.activityKey case final k? when !cached.contains(k.storageKey)) k,
    };
  }

  Future<Map<String, CachedActivityVersion>> _activityMap() async => {
    for (final e in (await _store.getAll(_activities)).entries)
      e.key: CachedActivityVersion.fromJson(e.value),
  };

  /// Content bundles needed by cached, required activity versions.
  Future<Set<VersionKey>> missingBundles(PlayContext context) async {
    final cached = (await _store.getAll(_bundles)).keys.toSet();
    final activities = await _activityMap();
    return {
      for (final a in await _activeAssignments(context))
        if (activities[a.activityKey?.storageKey]?.bundleKey case final k?
            when !cached.contains(k.storageKey))
          k,
    };
  }

  Set<String> _assetIdsOf(CachedActivityVersion v, StoreRecord? bundle) => {
    ..._extractAssets(v.version.config),
    ..._extractAssets(v.locales),
    if (bundle != null) ..._extractAssets(bundle),
  };

  Future<Set<String>> _requiredAssetIds(PlayContext context) async {
    final activities = await _activityMap();
    final bundles = await _store.getAll(_bundles);
    final ids = <String>{};
    for (final a in await _activeAssignments(context)) {
      final v = activities[a.activityKey?.storageKey];
      if (v == null) continue;
      ids.addAll(_assetIdsOf(v, bundles[v.bundleKey?.storageKey]));
    }
    return ids;
  }

  /// Asset IDs whose `media_assets` row is not cached yet.
  Future<Set<String>> missingAssetRefs(PlayContext context) async {
    final refs = (await _store.getAll(_assets)).keys.toSet();
    return (await _requiredAssetIds(context)).difference(refs);
  }

  /// Asset rows (required ones and their variants) whose bytes are not
  /// cached yet.
  Future<List<MediaAssetRef>> assetsToDownload(PlayContext context) async {
    final required = await _requiredAssetIds(context);
    final blobs = await _store.blobKeys();
    return [
      for (final r in (await _store.getAll(_assets)).values)
        if (MediaAssetRef.fromJson(r) case final ref
            when (required.contains(ref.id) ||
                    required.contains(ref.variantOf)) &&
                !blobs.contains(_blobKey(ref.id)))
          ref,
    ];
  }

  /// Removes cached activity versions, bundles and media no longer needed
  /// by any active assignment, except those of running activities (pinned
  /// by [openActivity]).
  Future<void> collectGarbage(PlayContext context) async {
    final activities = await _activityMap();
    final bundles = await _store.getAll(_bundles);
    final keepActivities = <String>{
      for (final a in await _activeAssignments(context))
        if (a.activityKey != null) a.activityKey!.storageKey,
      ..._pins.keys,
    };
    final keepBundles = <String>{};
    final keepAssets = <String>{};
    for (final key in keepActivities) {
      final v = activities[key];
      if (v == null) continue;
      final b = v.bundleKey?.storageKey;
      if (b != null) keepBundles.add(b);
      keepAssets.addAll(_assetIdsOf(v, bundles[b]));
    }
    final refs = await _store.getAll(_assets);
    final dropRefs = [
      for (final r in refs.entries)
        if (!keepAssets.contains(r.key) &&
            !keepAssets.contains(r.value['variant_of']))
          r.key,
    ];
    await _store.write([
      for (final k in activities.keys)
        if (!keepActivities.contains(k)) StoreOp.delete(_activities, k),
      for (final k in bundles.keys)
        if (!keepBundles.contains(k)) StoreOp.delete(_bundles, k),
      for (final k in dropRefs) StoreOp.delete(_assets, k),
    ]);
    final blobs = await _store.blobKeys();
    for (final b in blobs) {
      if (!b.startsWith('media:')) continue;
      final id = b.substring('media:'.length);
      if (!refs.containsKey(id) || dropRefs.contains(id)) {
        await _store.deleteBlob(b);
      }
    }
  }

  // ----------------------------------------------------------------- reads

  /// Cached children (minimal profile). Never log [Child.displayName].
  Future<List<Child>> children() async => [
    for (final r in (await _store.getAll(_children)).values) Child.fromJson(r),
  ]..sort((a, b) => a.id.compareTo(b.id));

  /// Active assignments of [childId] for [context] (home: `home`/`both`;
  /// center session: `center`/`both`), in the specialist's order. Paused,
  /// ended and replaced assignments are not listed (FR-AS-07).
  Future<List<AssignmentView>> assignmentsFor(
    String childId,
    PlayContext context,
  ) async {
    final children = await _store.getAll(_children);
    final child = children[childId];
    if (child == null || child['status'] != ChildStatus.active.wire) {
      return const [];
    }
    final list =
        [
            for (final r in (await _store.getAll(_assignments)).values)
              CachedAssignment.fromJson(r),
          ].where((c) {
            final a = c.assignment;
            return a.childId == childId &&
                a.status == AssignmentStatus.active &&
                _placeFits(a.place, context);
          }).toList()
          ..sort(
            (a, b) =>
                a.assignment.orderIndex.compareTo(b.assignment.orderIndex),
          );
    return [
      for (final c in list)
        AssignmentView(c, playableOffline: await _isPlayable(c)),
    ];
  }

  Future<bool> _isPlayable(CachedAssignment c) async {
    if (c.assignment.kind != AssignmentKind.activity) return false;
    final key = c.activityKey;
    if (key == null) return false;
    final r = await _store.get(_activities, key.storageKey);
    if (r == null) return false;
    final v = CachedActivityVersion.fromJson(r);
    StoreRecord? bundle;
    if (v.bundleKey case final b?) {
      bundle = await _store.get(_bundles, b.storageKey);
      if (bundle == null) return false;
    }
    final blobs = await _store.blobKeys();
    return _assetIdsOf(v, bundle).every((id) => blobs.contains(_blobKey(id)));
  }

  /// Freezes everything needed to play [assignmentId] (FR-SY-05) and pins
  /// its files until [closeActivity]. Null if it is not active or not
  /// fully cached.
  Future<PlayableActivity?> openActivity(String assignmentId) async {
    final r = await _store.get(_assignments, assignmentId);
    if (r == null) return null;
    final cached = CachedAssignment.fromJson(r);
    final child = await _store.get(_children, cached.assignment.childId);
    if (cached.assignment.status != AssignmentStatus.active ||
        child == null ||
        child['status'] != ChildStatus.active.wire ||
        !await _isPlayable(cached)) {
      return null;
    }
    final key = cached.activityKey!;
    final activity = CachedActivityVersion.fromJson(
      (await _store.get(_activities, key.storageKey))!,
    );
    final bundleRecord = activity.bundleKey == null
        ? null
        : await _store.get(_bundles, activity.bundleKey!.storageKey);
    final ids = _assetIdsOf(activity, bundleRecord);
    final assets = <String, MediaAssetRef>{};
    for (final ref in (await _store.getAll(_assets)).values) {
      final a = MediaAssetRef.fromJson(ref);
      if (ids.contains(a.id) || ids.contains(a.variantOf)) assets[a.id] = a;
    }
    _pins.update(key.storageKey, (n) => n + 1, ifAbsent: () => 1);
    return PlayableActivity(
      assignment: cached.assignment,
      planVersionId: cached.planVersionId,
      activity: activity,
      bundle: bundleRecord == null
          ? null
          : ContentBundle.fromJson(bundleRecord),
      assets: assets,
      loadAsset: (id) => assets.containsKey(id)
          ? _store.readBlob(_blobKey(id))
          : Future.value(),
    );
  }

  /// Releases the pin taken by [openActivity].
  void closeActivity(PlayableActivity activity) {
    final key = activity.activity.key.storageKey;
    final n = _pins[key];
    if (n == null) return;
    if (n <= 1) {
      _pins.remove(key);
    } else {
      _pins[key] = n - 1;
    }
  }

  /// Comfort settings of [childId]: the cached server row with queued,
  /// not yet sent changes applied on top (oldest first).
  Future<ChildComfortSettings?> comfortSettings(String childId) async {
    final r = await _store.get(_comfort, childId);
    if (r == null) return null;
    for (final c in await _outbox.commands(childId: childId)) {
      r[c.field.column] = c.value;
    }
    return ChildComfortSettings.fromJson(r);
  }

  /// Changes one comfort setting offline-first (D33): shown at once,
  /// queued for the server, which decides (last writer wins per field; a
  /// field the server refuses reverts at the next sync).
  Future<void> setComfortField(
    String childId,
    ComfortField field,
    Object value,
  ) async {
    if (await _store.get(_comfort, childId) == null) {
      throw StateError('no cached settings for this child');
    }
    await _outbox.addComfortChange(childId, field, value);
  }

  /// Clinical accommodations of [childId] (read-only on the device).
  Future<ChildAccommodations?> accommodations(String childId) async {
    final r = await _store.get(_accommodations, childId);
    return r == null ? null : ChildAccommodations.fromJson(r);
  }

  /// When the last snapshot was applied, or null.
  Future<DateTime?> lastSnapshotAt() async {
    final at = (await _store.get(_meta, 'snapshot'))?['at'] as String?;
    return at == null ? null : DateTime.parse(at);
  }

  // ---------------------------------------------------------------- purges

  /// Removes everything cached for [childId] (child removed from this
  /// device). Queued result events stay in the outbox.
  Future<void> purgeChild(String childId) async {
    final assignments = await _store.getAll(_assignments);
    await _store.write([
      StoreOp.delete(_children, childId),
      StoreOp.delete(_comfort, childId),
      StoreOp.delete(_accommodations, childId),
      for (final a in assignments.entries)
        if (a.value['assignment'] case {'child_id': final String id}
            when id == childId)
          StoreOp.delete(_assignments, a.key),
    ]);
    await _outbox.dropCommandsFor(childId);
  }

  /// Removes the whole cache (logout, NFR-OFF-10). The outbox is kept so
  /// unsent results are not lost; use `LocalStore.clear` for a full wipe.
  Future<void> purgeAll() async {
    await _store.write([for (final c in collections) StoreOp.clear(c)]);
    for (final b in await _store.blobKeys()) {
      if (b.startsWith('media:')) await _store.deleteBlob(b);
    }
  }

  /// Purges the cache if the last snapshot is older than [maxAge]
  /// (NFR-OFF-10; value [Suggestion]: 30 days). Returns true if purged.
  Future<bool> purgeIfExpired(Duration maxAge) async {
    final at = await lastSnapshotAt();
    if (at == null || _clock.now().toUtc().difference(at) <= maxAge) {
      return false;
    }
    await purgeAll();
    return true;
  }
}
