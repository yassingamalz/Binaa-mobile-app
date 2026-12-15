import 'dart:typed_data';

import 'package:benaa_data/benaa_data.dart';

/// [RemoteApi] for builds without a backend (dev flavor without URL/key,
/// tests, and every build until the Supabase gateway adapter exists).
///
/// Every call fails as [RemoteErrorKind.network] without touching the
/// network, so results stay queued in the encrypted outbox. The app pairs
/// it with an always-offline connectivity source, so the sync worker does
/// not even try.
class OfflineRemoteApi implements RemoteApi {
  /// Creates the API.
  const OfflineRemoteApi();

  static Never _offline() =>
      throw const RemoteException(RemoteErrorKind.network, 'no backend');

  @override
  Future<void> registerDevice(
    DeviceRegistration device, {
    required String registeredBy,
  }) async => _offline();

  @override
  Future<IngestResponse> ingestEvents({
    required String deviceId,
    required List<Map<String, Object?>> events,
    int? pendingAfter,
  }) async => _offline();

  @override
  Future<bool> updateComfortField({
    required String childId,
    required String column,
    required Object value,
  }) async => _offline();

  @override
  Future<RemoteSnapshot> fetchSnapshot() async => _offline();

  @override
  Future<List<CachedActivityVersion>> fetchActivityVersions(
    Set<VersionKey> keys,
  ) async => _offline();

  @override
  Future<List<ContentBundle>> fetchContentBundles(Set<VersionKey> keys) async =>
      _offline();

  @override
  Future<List<MediaAssetRef>> fetchMediaAssets(Set<String> ids) async =>
      _offline();

  @override
  Future<Uint8List> downloadMedia(MediaAssetRef asset) async => _offline();

  @override
  Future<void> refreshSession() async => _offline();
}
