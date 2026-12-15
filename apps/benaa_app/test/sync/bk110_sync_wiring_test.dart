// BK-110: the app's ResultSink writes to SyncWorker.record; connectivity and
// the app lifecycle feed SyncWorker.attach; store key from the key vault
// [Assumption – pending D64]; child mode never shows sync errors (FR-CM-18).
// Fictional test data only.
import 'dart:io';
import 'dart:typed_data';

import 'package:benaa_app/src/app/logging/benaa_logger.dart';
import 'package:benaa_app/src/sync/connectivity_source.dart';
import 'package:benaa_app/src/sync/offline_remote_api.dart';
import 'package:benaa_app/src/sync/store_key_vault.dart';
import 'package:benaa_app/src/sync/store_location.dart';
import 'package:benaa_app/src/sync/sync_providers.dart';
import 'package:benaa_app/src/sync/sync_result_sink.dart';
import 'package:benaa_app/src/sync/sync_services.dart';
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late Directory folder;
  late RecordingLogSink logs;
  late BenaaLogger logger;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('bk110_');
    folder = Directory('${temp.path}/store');
    logs = RecordingLogSink();
    logger = BenaaLogger(sinks: [logs], minimumLevel: LogLevel.debug);
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  /// Every log line as text: must never contain event or child data.
  void expectNoChildDataInLogs() {
    final text = logs.records
        .map((r) => '$r ${r.fields.values.join(' ')}')
        .join('\n');
    expect(text, isNot(contains(fakeChildRef)));
    expect(text, isNot(contains(fakeSessionId)));
    expect(text, isNot(contains(fakeAssignmentId)));
    expect(text, isNot(contains('00000000-0000-4000-9000')));
  }

  group('store key', () {
    test('is created once and reused', () async {
      final vault = InMemoryStoreKeyVault();
      final first = await loadOrCreateStoreKey(vault);
      final second = await loadOrCreateStoreKey(vault);
      expect(first.created, isTrue);
      expect(first.key, hasLength(32));
      expect(second.created, isFalse);
      expect(second.key, first.key);
      expect(vault.writes, 1);
    });

    test('a stored value that is not a 32-byte key is replaced', () async {
      final vault = InMemoryStoreKeyVault(Uint8List(5));
      final key = await loadOrCreateStoreKey(vault);
      expect(key.created, isTrue);
      expect(vault.key, hasLength(32));
    });

    test('SecureStorageKeyVault keeps the key in secure storage', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final vault = SecureStorageKeyVault();
      expect(await vault.read(), isNull);
      final key = AesGcmStoreCipher.generateKey();
      await vault.write(key);
      expect(await SecureStorageKeyVault().read(), key);
    });

    test('an unreadable secure-storage value counts as lost', () async {
      FlutterSecureStorage.setMockInitialValues({
        SecureStorageKeyVault.entryName: '%%%not-base64',
      });
      expect(await SecureStorageKeyVault().read(), isNull);
    });
  });

  group('connectivity', () {
    test('any interface other than none is online', () {
      expect(ConnectivityPlusSource.isOnline([ConnectivityResult.none]), false);
      expect(ConnectivityPlusSource.isOnline([]), false);
      expect(
        ConnectivityPlusSource.isOnline([
          ConnectivityResult.none,
          ConnectivityResult.wifi,
        ]),
        true,
      );
      expect(
        ConnectivityPlusSource.isOnline([ConnectivityResult.mobile]),
        true,
      );
    });

    test('without a backend the signal is always offline', () async {
      expect(await const OfflineConnectivitySource().watch().toList(), [false]);
    });

    test('the offline remote never succeeds', () async {
      await expectLater(
        const OfflineRemoteApi().fetchSnapshot(),
        throwsA(
          isA<RemoteException>().having(
            (e) => e.kind,
            'kind',
            RemoteErrorKind.network,
          ),
        ),
      );
    });
  });

  group('SyncServices.open', () {
    Future<SyncServices> open(StoreKeyVault vault) => SyncServices.open(
      vault: vault,
      location: FixedStoreLocation(folder),
      remote: const OfflineRemoteApi(),
      context: PlayContext.home,
      currentUserId: () => null,
      device: (id) => DeviceRegistration(
        deviceId: id,
        centerId: fakeCenterId,
        kind: DeviceKind.home,
        platform: 'android',
        appVersion: '0.1.0',
      ),
      logger: logger,
    );

    test('keeps queued results and the install ID across restarts', () async {
      final vault = InMemoryStoreKeyVault();
      final first = await open(vault);
      await first.worker.record(fakeEvent());
      final deviceRecord = await first.store.get(
        SyncServices.deviceCollection,
        'this',
      );
      await first.dispose();

      final second = await open(vault);
      expect(second.storeReset, isFalse);
      expect((await second.outbox.counts()).pending, 1);
      expect(
        await second.store.get(SyncServices.deviceCollection, 'this'),
        deviceRecord,
      );
      await second.dispose();
    });

    test('store files are encrypted (no event data in plain text)', () async {
      final services = await open(InMemoryStoreKeyVault());
      await services.worker.record(fakeEvent());
      await services.dispose();
      for (final file in folder.listSync().whereType<File>()) {
        final text = String.fromCharCodes(file.readAsBytesSync());
        expect(text, isNot(contains(fakeChildRef)), reason: file.path);
      }
    });

    test('lost key: old folder moved aside unread, new empty store '
        '[Assumption – pending D64]', () async {
      final first = await open(InMemoryStoreKeyVault());
      await first.worker.record(fakeEvent());
      await first.dispose();

      // Reinstall / restore: the vault is empty again.
      final second = await open(InMemoryStoreKeyVault());
      expect(second.storeReset, isTrue);
      expect((await second.outbox.counts()).pending, 0);
      await second.dispose();
      final aside = temp.listSync().whereType<Directory>().where(
        (d) => d.path.contains('store.lost-'),
      );
      expect(aside, hasLength(1), reason: 'nothing is deleted');
      expect(aside.single.listSync(), isNotEmpty);
      expect(
        logs.records.map((r) => r.event),
        contains('store_reset_key_lost'),
      );
    });

    test('files of another key are moved aside, not opened', () async {
      final first = await open(InMemoryStoreKeyVault());
      await first.worker.record(fakeEvent());
      await first.dispose();

      final other = InMemoryStoreKeyVault(AesGcmStoreCipher.generateKey());
      final second = await open(other);
      expect(second.storeReset, isTrue);
      expect((await second.outbox.counts()).pending, 0);
      await second.dispose();
      expect(
        logs.records.map((r) => r.event),
        contains('store_reset_unreadable'),
      );
    });
  });

  group('providers', () {
    test('no backend: results stay queued offline, nothing is sent and no '
        'failure is logged', () async {
      final foreground = FakeForegroundSource();
      final container = ProviderContainer(
        overrides: syncOverrides(
          folder: folder,
          vault: InMemoryStoreKeyVault(),
          logger: logger,
          foreground: foreground,
          adultId: fakeAdultId,
        ),
      );
      addTearDown(container.dispose);

      final sink = container.read(resultSinkProvider);
      final services = await container.read(syncServicesProvider.future);
      await Future<void>.delayed(Duration.zero); // offline signal arrives
      await sink.write(fakeEvent());
      await sink.write(fakeEvent(type: ResultEventType.activityEnded));
      foreground.controller.add(true);
      await services.worker.whenIdle();

      final pending = await services.outbox.pending();
      expect(pending, hasLength(2));
      expect(pending.every((e) => e.enqueuedOffline), isTrue);
      expect(logs.records.where((r) => r.event.contains('failed')), isEmpty);
      expect(logs.records.map((r) => r.event), contains('started'));
      expectNoChildDataInLogs();
    });

    test('the sink writes to SyncWorker.record; activity end sends the '
        'events', () async {
      final remote = FakeRemoteApi();
      final connectivity = FakeConnectivitySource();
      final container = ProviderContainer(
        overrides: syncOverrides(
          folder: folder,
          vault: InMemoryStoreKeyVault(),
          logger: logger,
          foreground: FakeForegroundSource(),
          connectivity: connectivity,
          remote: remote,
          adultId: fakeAdultId,
        ),
      );
      addTearDown(container.dispose);

      final services = await container.read(syncServicesProvider.future);
      await services.worker.whenIdle(); // app-start run
      final sink = container.read(resultSinkProvider);
      final started = fakeEvent(type: ResultEventType.activityStarted);
      final ended = fakeEvent(type: ResultEventType.activityEnded);
      await sink.write(started);
      expect((await services.outbox.counts()).pending, 1);
      await sink.write(ended);
      await eventually(() => remote.ingested.length == 2);
      await services.worker.whenIdle();
      expect(remote.ingested, [started.eventId, ended.eventId]);
      expect((await services.outbox.counts()).pending, 0);
      // The signed-in adult is kept as recorder (D40).
      expect(remote.registerCalls, greaterThanOrEqualTo(1));
      expectNoChildDataInLogs();
    });

    test('connectivity is attached: offline keeps results, reconnect sends '
        'them', () async {
      final remote = FakeRemoteApi();
      final connectivity = FakeConnectivitySource();
      final container = ProviderContainer(
        overrides: syncOverrides(
          folder: folder,
          vault: InMemoryStoreKeyVault(),
          logger: logger,
          foreground: FakeForegroundSource(),
          connectivity: connectivity,
          remote: remote,
          adultId: fakeAdultId,
        ),
      );
      addTearDown(container.dispose);

      final services = await container.read(syncServicesProvider.future);
      await services.worker.whenIdle();
      connectivity.controller.add(false);
      await Future<void>.delayed(Duration.zero);
      expect(services.worker.isOnline, isFalse);

      final sink = container.read(resultSinkProvider);
      await sink.write(fakeEvent(type: ResultEventType.activityEnded));
      await services.worker.whenIdle();
      expect(remote.ingested, isEmpty);
      expect((await services.outbox.pending()).single.enqueuedOffline, isTrue);

      connectivity.controller.add(true);
      await eventually(() => remote.ingested.length == 1);
      await services.worker.whenIdle();
      expect((await services.outbox.counts()).pending, 0);
    });

    test(
      'app lifecycle is attached: returning to the foreground syncs',
      () async {
        final remote = FakeRemoteApi();
        final foreground = FakeForegroundSource();
        final container = ProviderContainer(
          overrides: syncOverrides(
            folder: folder,
            vault: InMemoryStoreKeyVault(),
            logger: logger,
            foreground: foreground,
            connectivity: FakeConnectivitySource(),
            remote: remote,
            adultId: fakeAdultId,
          ),
        );
        addTearDown(container.dispose);

        final services = await container.read(syncServicesProvider.future);
        await services.worker.whenIdle();
        final before = remote.snapshotCalls;
        foreground.controller.add(false);
        foreground.controller.add(true);
        await eventually(() => remote.snapshotCalls > before);
        await services.worker.whenIdle();
      },
    );

    test('server errors are retried quietly and logged without data', () async {
      final remote = FakeRemoteApi()..failing = true;
      final container = ProviderContainer(
        overrides: syncOverrides(
          folder: folder,
          vault: InMemoryStoreKeyVault(),
          logger: logger,
          foreground: FakeForegroundSource(),
          connectivity: FakeConnectivitySource(),
          remote: remote,
          adultId: fakeAdultId,
        ),
      );
      addTearDown(container.dispose);

      final sink = container.read(resultSinkProvider);
      final services = await container.read(syncServicesProvider.future);
      await services.worker.whenIdle();
      // The play loop is not affected by the failing remote.
      await sink.write(fakeEvent(type: ResultEventType.activityEnded));
      await services.worker.whenIdle();
      expect((await services.outbox.counts()).pending, 1);
      expect(services.worker.retryScheduled, isTrue);
      expect(logs.records.map((r) => r.event), contains('sync_failed_server'));
      expectNoChildDataInLogs();
    });
  });

  group('SyncResultSink (FR-CM-18)', () {
    test('never throws: a failed local write is held, logged by error type '
        'only, and written again', () async {
      var fail = true;
      final written = <String>[];
      Future<bool> record(ResultEvent e) async {
        if (fail) throw StateError('disk full ${e.childRef}');
        written.add(e.eventId);
        return true;
      }

      final sink = SyncResultSink(record: Future.value(record), logger: logger);
      final first = fakeEvent();
      final second = fakeEvent();
      await sink.write(first);
      await sink.write(second);
      expect(sink.heldCount, 2);
      final errors = logs.records.where((r) => r.level == LogLevel.error);
      expect(errors, isNotEmpty);
      expect(errors.first.errorType, 'StateError');
      expectNoChildDataInLogs();

      fail = false;
      await sink.retryHeld();
      expect(sink.heldCount, 0);
      expect(written, [first.eventId, second.eventId]);
    });

    test('a store that failed to open does not reach the play loop', () async {
      final record = Future<RecordResult>.error(StateError('no store'))
        ..ignore();
      final sink = SyncResultSink(record: record, logger: logger);
      await sink.write(fakeEvent());
      expect(sink.heldCount, 1);
    });
  });
}
