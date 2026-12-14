import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';

import 'fixtures.dart';

/// In-memory stand-in for the Supabase backend. Mirrors the behaviour of
/// `ingest_events` that matters to the device: idempotent on eventId,
/// `unknown_device` before registration, `not_linked` for unknown children.
final class FakeRemote implements RemoteApi {
  /// When true every call fails like a device in airplane mode.
  bool offline = false;

  /// The next ingest stores the batch, then the reply is lost.
  bool loseNextReply = false;

  /// The next call fails with an auth error (expired session).
  bool expireSessionOnce = false;

  /// Simulates a revoked device (always `unknown_device`).
  bool deviceRevoked = false;

  /// Comfort columns locked by the specialist (server refuses them).
  final Set<String> lockedComfortColumns = {};

  final Set<String> registeredDevices = {};
  final Map<String, Map<String, Object?>> storedEvents = {};
  int ingestCalls = 0;
  int refreshCalls = 0;
  int insertedCount = 0;
  final List<int?> pendingAfterReports = [];

  List<Child> children = [child()];
  List<Assignment> assignments = [assignment()];
  Map<String, ChildComfortSettings> comfortRows = {childId: comfort()};
  List<ChildAccommodations> accommodationsList = [accommodations()];
  Map<String, String> planVersions = {};
  final Map<VersionKey, CachedActivityVersion> activityVersions = {
    const VersionKey('ACT-MEM-0001', 1): activityVersion(),
  };
  final Map<VersionKey, ContentBundle> bundles = {bundle.key: bundle};
  final Map<String, MediaAssetRef> media = {
    assetImageId: mediaRef(assetImageId),
    assetAudioId: mediaRef(assetAudioId, kind: 'audio'),
    assetLowStimId: mediaRef(assetLowStimId, variantOf: assetImageId),
  };
  final Map<String, Uint8List> mediaBytes = Map.of(assetBytes);
  int downloads = 0;

  void _gate() {
    if (offline) {
      throw const RemoteException(RemoteErrorKind.network, 'offline');
    }
    if (expireSessionOnce) {
      expireSessionOnce = false;
      throw const RemoteException(RemoteErrorKind.auth, 'jwt expired');
    }
  }

  @override
  Future<void> registerDevice(
    DeviceRegistration device, {
    required String registeredBy,
  }) async {
    _gate();
    if (!deviceRevoked) registeredDevices.add(device.deviceId);
  }

  @override
  Future<IngestResponse> ingestEvents({
    required String deviceId,
    required List<Map<String, Object?>> events,
    int? pendingAfter,
  }) async {
    _gate();
    ingestCalls++;
    pendingAfterReports.add(pendingAfter);
    final results = <IngestItemResult>[];
    for (final e in events) {
      final id = e['eventId']! as String;
      if (storedEvents.containsKey(id)) {
        results.add(IngestItemResult(id, IngestStatus.duplicate));
      } else if (!registeredDevices.contains(deviceId)) {
        results.add(
          IngestItemResult(
            id,
            IngestStatus.rejected,
            reason: IngestRejectReason.unknownDevice,
          ),
        );
      } else if (!children.any((c) => c.id == e['childRef'])) {
        results.add(
          IngestItemResult(
            id,
            IngestStatus.rejected,
            reason: IngestRejectReason.notLinked,
          ),
        );
      } else {
        ResultEvent.fromJson(e); // wire format must parse
        storedEvents[id] = Map.of(e);
        insertedCount++;
        results.add(IngestItemResult(id, IngestStatus.accepted));
      }
    }
    if (loseNextReply) {
      loseNextReply = false;
      throw const RemoteException(RemoteErrorKind.network, 'reply lost');
    }
    return IngestResponse(results);
  }

  @override
  Future<bool> updateComfortField({
    required String childId,
    required String column,
    required Object value,
  }) async {
    _gate();
    final row = comfortRows[childId];
    if (row == null || lockedComfortColumns.contains(column)) return false;
    final json = row.toJson()
      ..[column] = value
      ..['row_version'] = row.rowVersion + 1
      ..['updated_at'] = DateTime.utc(2027, 2).toIso8601String();
    comfortRows[childId] = ChildComfortSettings.fromJson(json);
    return true;
  }

  @override
  Future<RemoteSnapshot> fetchSnapshot() async {
    _gate();
    return RemoteSnapshot(
      children: children,
      assignments: assignments,
      comfort: comfortRows.values.toList(),
      accommodations: accommodationsList,
      planVersionIds: planVersions,
    );
  }

  @override
  Future<List<CachedActivityVersion>> fetchActivityVersions(
    Set<VersionKey> keys,
  ) async {
    _gate();
    return [for (final k in keys) ?activityVersions[k]];
  }

  @override
  Future<List<ContentBundle>> fetchContentBundles(Set<VersionKey> keys) async {
    _gate();
    return [for (final k in keys) ?bundles[k]];
  }

  @override
  Future<List<MediaAssetRef>> fetchMediaAssets(Set<String> ids) async {
    _gate();
    return [
      for (final m in media.values)
        if (ids.contains(m.id) || ids.contains(m.variantOf)) m,
    ];
  }

  @override
  Future<Uint8List> downloadMedia(MediaAssetRef asset) async {
    _gate();
    downloads++;
    return mediaBytes[asset.id]!;
  }

  @override
  Future<void> refreshSession() async {
    _gate();
    refreshCalls++;
  }
}
