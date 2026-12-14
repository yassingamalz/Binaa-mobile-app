import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';

/// `(id, version)` of an immutable versioned row (activity version or
/// content set version). [storageKey] is `id@version`.
final class VersionKey implements Comparable<VersionKey> {
  /// Creates the key.
  const VersionKey(this.id, this.version);

  /// Parses `id@version`.
  factory VersionKey.parse(String key) {
    final at = key.lastIndexOf('@');
    return VersionKey(key.substring(0, at), int.parse(key.substring(at + 1)));
  }

  /// Activity or content set ID.
  final String id;

  /// Version number.
  final int version;

  /// Key in the local store.
  String get storageKey => '$id@$version';

  @override
  int compareTo(VersionKey other) {
    final c = id.compareTo(other.id);
    return c != 0 ? c : version.compareTo(other.version);
  }

  @override
  bool operator ==(Object other) =>
      other is VersionKey && other.id == id && other.version == version;

  @override
  int get hashCode => Object.hash(id, version);

  @override
  String toString() => storageKey;
}

/// An activity version as cached on the device: the `activity_versions`
/// row, its skills and its per-locale rows (`activity_version_locales`).
/// Immutable on the server, so cached once per version.
final class CachedActivityVersion {
  /// Creates the record.
  CachedActivityVersion({
    required this.version,
    required this.skills,
    Map<String, Map<String, Object?>> locales = const {},
  }) : locales = Map.unmodifiable(locales);

  /// Parses [toJson] output.
  factory CachedActivityVersion.fromJson(Map<String, Object?> json) =>
      CachedActivityVersion(
        version: ActivityVersion.fromJson(
          (json['version']! as Map).cast<String, Object?>(),
        ),
        skills: TargetSkills.fromJson(json['skills']),
        locales: {
          for (final e in (json['locales']! as Map).entries)
            e.key as String: (e.value as Map).cast<String, Object?>(),
        },
      );

  /// The version row (config, engine, content set reference).
  final ActivityVersion version;

  /// Primary and secondary skills (for the result events).
  final TargetSkills skills;

  /// Locale rows by locale code (`texts`, `instruction_audio_id`).
  final Map<String, Map<String, Object?>> locales;

  /// Store key.
  VersionKey get key => VersionKey(version.activityId.value, version.version);

  /// The content set version the activity uses, if any.
  VersionKey? get bundleKey {
    final id = version.contentSetId;
    final v = version.contentSetVersion;
    return id == null || v == null ? null : VersionKey(id.value, v);
  }

  /// JSON form for the local store.
  Map<String, Object?> toJson() => {
    'version': version.toJson(),
    'skills': skills.toJson(),
    'locales': locales,
  };
}

/// A content set version (`content_set_versions`): items, scenes, paths.
final class ContentBundle {
  /// Creates the bundle.
  const ContentBundle({
    required this.contentSetId,
    required this.version,
    required this.items,
    this.scenes,
    this.paths,
  });

  /// Parses a `content_set_versions` row or [toJson] output.
  factory ContentBundle.fromJson(Map<String, Object?> json) => ContentBundle(
    contentSetId: json['content_set_id']! as String,
    version: (json['version']! as num).toInt(),
    items: json['items']!,
    scenes: json['scenes'],
    paths: json['paths'],
  );

  /// Content set ID, e.g. `CS-ANIMALS-01`.
  final String contentSetId;

  /// Version.
  final int version;

  /// Items (JSON as stored on the server).
  final Object items;

  /// Scenes (JSON) or null.
  final Object? scenes;

  /// Paths (JSON) or null.
  final Object? paths;

  /// Store key.
  VersionKey get key => VersionKey(contentSetId, version);

  /// JSON form (column names of `content_set_versions`).
  Map<String, Object?> toJson() => {
    'content_set_id': contentSetId,
    'version': version,
    'items': items,
    'scenes': scenes,
    'paths': paths,
  };
}

/// A `media_assets` row: where the file is and its SHA-256 for checking
/// the download.
final class MediaAssetRef {
  /// Creates the reference.
  const MediaAssetRef({
    required this.id,
    required this.bucket,
    required this.path,
    required this.kind,
    required this.sha256,
    this.locale,
    this.variantOf,
    this.variant = 'base',
    this.mirrorInRtl = false,
    this.bytes,
  });

  /// Parses a `media_assets` row.
  factory MediaAssetRef.fromJson(Map<String, Object?> json) => MediaAssetRef(
    id: json['id']! as String,
    bucket: json['bucket']! as String,
    path: json['path']! as String,
    kind: json['kind']! as String,
    sha256: json['sha256']! as String,
    locale: json['locale'] as String?,
    variantOf: json['variant_of'] as String?,
    variant: (json['variant'] as String?) ?? 'base',
    mirrorInRtl: (json['mirror_in_rtl'] as bool?) ?? false,
    bytes: (json['bytes'] as num?)?.toInt(),
  );

  /// Asset ID.
  final String id;

  /// Storage bucket (`content-media`).
  final String bucket;

  /// Object path in the bucket.
  final String path;

  /// `image`, `audio` or `animation`.
  final String kind;

  /// Hex SHA-256 of the file.
  final String sha256;

  /// Locale or null (locale-neutral).
  final String? locale;

  /// Base asset of a variant.
  final String? variantOf;

  /// `base`, `low_stimulation` or `high_contrast`.
  final String variant;

  /// Whether the image is mirrored in RTL.
  final bool mirrorInRtl;

  /// File size if known.
  final int? bytes;

  /// JSON form (column names of `media_assets`).
  Map<String, Object?> toJson() => {
    'id': id,
    'bucket': bucket,
    'path': path,
    'kind': kind,
    'sha256': sha256,
    'locale': locale,
    'variant_of': variantOf,
    'variant': variant,
    'mirror_in_rtl': mirrorInRtl,
    'bytes': bytes,
  };
}

/// A cached assignment with the plan version it belongs to (FR-SY-06).
final class CachedAssignment {
  /// Creates the record.
  const CachedAssignment(this.assignment, {this.planVersionId});

  /// Parses [toJson] output.
  factory CachedAssignment.fromJson(Map<String, Object?> json) =>
      CachedAssignment(
        Assignment.fromJson(
          (json['assignment']! as Map).cast<String, Object?>(),
        ),
        planVersionId: json['plan_version_id'] as String?,
      );

  /// The assignment row (server authoritative).
  final Assignment assignment;

  /// `plan_versions.id` when known (specialist sessions).
  final String? planVersionId;

  /// The activity version it points to, for activity assignments.
  VersionKey? get activityKey {
    final id = assignment.activityId;
    final v = assignment.activityVersion;
    return id == null || v == null ? null : VersionKey(id.value, v);
  }

  /// JSON form for the local store.
  Map<String, Object?> toJson() => {
    'assignment': assignment.toJson(),
    'plan_version_id': planVersionId,
  };
}

/// Comfort-setting columns a guardian or specialist may change on the
/// device (D33). Each change is queued as its own command, so unrelated
/// fields never overwrite each other (docs/12 9.4).
enum ComfortField {
  /// `sound_on` (bool).
  soundOn('sound_on'),

  /// `sound_volume` (int 0–100).
  soundVolume('sound_volume'),

  /// `animation_on` (bool).
  animationOn('animation_on'),

  /// `low_stimulation` (bool).
  lowStimulation('low_stimulation'),

  /// `high_contrast` (bool).
  highContrast('high_contrast');

  const ComfortField(this.column);

  /// Column of `child_comfort_settings`.
  final String column;

  /// Parses a column name.
  static ComfortField fromColumn(String column) =>
      values.firstWhere((f) => f.column == column);

  /// Throws [ArgumentError] if [value] does not fit the column.
  void validate(Object value) {
    final ok = switch (this) {
      soundVolume => value is int && value >= 0 && value <= 100,
      _ => value is bool,
    };
    if (!ok) throw ArgumentError.value(value, column, 'invalid value');
  }
}

/// Everything needed to run one assigned activity, frozen when the
/// activity starts (FR-SY-05: a change that arrives mid-activity applies
/// from the next activity). Engines get config, content and assets from
/// here; result events take [activityVersion] and [planVersionId] from here
/// (FR-SY-06).
final class PlayableActivity {
  /// Creates the snapshot. Use `OfflineCache.openActivity`.
  PlayableActivity({
    required this.assignment,
    required this.planVersionId,
    required this.activity,
    required this.bundle,
    required Map<String, MediaAssetRef> assets,
    required this._loadAsset,
  }) : assets = Map.unmodifiable(assets);

  /// The assignment as it was when the activity started.
  final Assignment assignment;

  /// Plan version for the events, when known.
  final String? planVersionId;

  /// Activity version, skills and locale rows.
  final CachedActivityVersion activity;

  /// Content set version, if the activity uses one.
  final ContentBundle? bundle;

  /// Media assets of the activity by ID (with variants).
  final Map<String, MediaAssetRef> assets;

  final Future<Uint8List?> Function(String assetId) _loadAsset;

  /// Activity version number to put on every result event.
  int get activityVersion => activity.version.version;

  /// Bytes of a cached asset, or null if not cached.
  Future<Uint8List?> loadAsset(String assetId) => _loadAsset(assetId);
}
