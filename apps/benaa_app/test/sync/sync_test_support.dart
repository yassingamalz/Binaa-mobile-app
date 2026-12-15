// Fictional test data only (CLAUDE.md: no real child data).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:benaa_app/src/app/logging/benaa_logger.dart';
import 'package:benaa_app/src/app/providers.dart';
import 'package:benaa_app/src/sync/connectivity_source.dart';
import 'package:benaa_app/src/sync/foreground_source.dart';
import 'package:benaa_app/src/sync/store_key_vault.dart';
import 'package:benaa_app/src/sync/store_location.dart';
import 'package:benaa_app/src/sync/sync_providers.dart';
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:flutter_riverpod/misc.dart';

const fakeChildRef = '00000000-0000-4000-8000-00000000b001';
const fakeAdultId = '00000000-0000-4000-8000-00000000a001';
const fakeCenterId = '00000000-0000-4000-8000-00000000c001';
const fakeAssignmentId = '00000000-0000-4000-8000-0000000a5501';
const fakeSessionId = '00000000-0000-4000-8000-0000000051a1';

var _counter = 0;

/// A new fictional result event.
ResultEvent fakeEvent({
  ResultEventType type = ResultEventType.hintShown,
  String? eventId,
}) {
  _counter++;
  return ResultEvent(
    eventId:
        eventId ??
        '00000000-0000-4000-9000-${_counter.toRadixString(16).padLeft(12, '0')}',
    eventType: type,
    childRef: fakeChildRef,
    sessionId: fakeSessionId,
    assignmentId: fakeAssignmentId,
    activityId: ActivityId('ACT-MEM-0001'),
    activityVersion: 1,
    engineId: EngineId('ENG.MATCH'),
    skillIds: TargetSkills(primary: SkillId('COG.MEM')),
    context: PlayContext.home,
    deviceTime: DateTime.utc(2027, 1, 20, 15),
    deviceTzOffsetMin: 120,
    appVersion: '0.1.0',
    payload: type == ResultEventType.activityEnded
        ? const {'completed': true}
        : const {},
  );
}

/// Log sink that keeps every record.
class RecordingLogSink implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write(LogRecord record) => records.add(record);
}

/// Foreground signal driven by the test.
class FakeForegroundSource implements ForegroundSource {
  final StreamController<bool> controller = StreamController.broadcast();

  @override
  Stream<bool> watch() => controller.stream;

  @override
  void dispose() => unawaited(controller.close());
}

/// Connectivity driven by the test.
class FakeConnectivitySource implements ConnectivitySource {
  final StreamController<bool> controller = StreamController.broadcast();

  @override
  Stream<bool> watch() => controller.stream;
}

/// Backend stand-in: accepts every event; empty snapshot. [failing] makes
/// every call fail like a server error.
class FakeRemoteApi implements RemoteApi {
  bool failing = false;
  int registerCalls = 0;
  int snapshotCalls = 0;
  final List<String> ingested = [];

  void _gate() {
    if (failing) {
      throw const RemoteException(RemoteErrorKind.server, 'down', code: '503');
    }
  }

  @override
  Future<void> registerDevice(
    DeviceRegistration device, {
    required String registeredBy,
  }) async {
    _gate();
    registerCalls++;
  }

  @override
  Future<IngestResponse> ingestEvents({
    required String deviceId,
    required List<Map<String, Object?>> events,
    int? pendingAfter,
  }) async {
    _gate();
    final ids = [for (final e in events) e['eventId']! as String];
    ingested.addAll(ids);
    return IngestResponse([
      for (final id in ids) IngestItemResult(id, IngestStatus.accepted),
    ]);
  }

  @override
  Future<bool> updateComfortField({
    required String childId,
    required String column,
    required Object value,
  }) async {
    _gate();
    return true;
  }

  @override
  Future<RemoteSnapshot> fetchSnapshot() async {
    _gate();
    snapshotCalls++;
    return const RemoteSnapshot(
      children: [],
      assignments: [],
      comfort: [],
      accommodations: [],
    );
  }

  @override
  Future<List<CachedActivityVersion>> fetchActivityVersions(
    Set<VersionKey> keys,
  ) async => [];

  @override
  Future<List<ContentBundle>> fetchContentBundles(Set<VersionKey> keys) async =>
      [];

  @override
  Future<List<MediaAssetRef>> fetchMediaAssets(Set<String> ids) async => [];

  @override
  Future<Uint8List> downloadMedia(MediaAssetRef asset) async => Uint8List(0);

  @override
  Future<void> refreshSession() async {}
}

/// Overrides for a container with fakes. [remote] null = no backend.
List<Override> syncOverrides({
  required Directory folder,
  required StoreKeyVault vault,
  required BenaaLogger logger,
  required FakeForegroundSource foreground,
  FakeConnectivitySource? connectivity,
  RemoteApi? remote,
  String? adultId,
}) => [
  loggerProvider.overrideWithValue(logger),
  storeKeyVaultProvider.overrideWithValue(vault),
  storeLocationProvider.overrideWithValue(FixedStoreLocation(folder)),
  foregroundSourceProvider.overrideWithValue(foreground),
  if (connectivity != null)
    connectivitySourceProvider.overrideWithValue(connectivity),
  syncRemoteApiProvider.overrideWithValue(remote),
  currentAdultUserIdProvider.overrideWithValue(() => adultId),
  currentCenterIdProvider.overrideWithValue(fakeCenterId),
];

/// Waits until [condition] holds (real time; file I/O is asynchronous).
Future<void> eventually(
  FutureOr<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (!await condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TimeoutException('condition not met');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
