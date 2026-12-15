import 'dart:async';
import 'dart:io';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';

import '../app/logging/benaa_logger.dart';
import 'store_key_vault.dart';
import 'store_location.dart';

/// Everything the device needs to keep results and sync them (BK-110): the
/// encrypted store, outbox, offline cache and the sync worker, opened once
/// per app run by `syncServicesProvider`.
class SyncServices {
  SyncServices._({
    required this.store,
    required this.outbox,
    required this.cache,
    required this.worker,
    required this.storeReset,
  });

  /// Collection of the install data (random device ID).
  static const String deviceCollection = 'app_device';

  /// Opens the store and creates the worker.
  ///
  /// The store key comes from [vault] (Keychain / Android Keystore) and is
  /// created on first run. If the key was lost (a new key had to be made
  /// while store files exist) or the files cannot be decrypted, the old
  /// folder is moved aside unread and a new, empty store is opened
  /// **[Assumption – pending D64]**: nothing is deleted; what the adult is
  /// told and when the moved folder is removed is decided in D64.
  ///
  /// [device] builds the registration from the random install ID.
  static Future<SyncServices> open({
    required StoreKeyVault vault,
    required StoreLocation location,
    required RemoteApi remote,
    required PlayContext context,
    required String? Function() currentUserId,
    required DeviceRegistration Function(String deviceId) device,
    required BenaaLogger logger,
    DateTime Function() now = DateTime.now,
  }) async {
    final key = await loadOrCreateStoreKey(vault);
    final cipher = AesGcmStoreCipher(key.key);
    final directory = await location.directory();
    var reset = false;

    Future<void> moveAside(String reason) async {
      reset = true;
      if (await directory.exists()) {
        final aside = '${directory.path}.lost-${now().millisecondsSinceEpoch}';
        await directory.rename(aside);
      }
      logger.warning('sync', 'store_reset_$reason');
    }

    if (key.created && await _hasFiles(directory)) {
      await moveAside('key_lost');
    }

    LocalStore store;
    String deviceId;
    try {
      store = await FileLocalStore.open(directory, cipher);
      deviceId = await _deviceId(store);
    } on StoreCorruptedException {
      await moveAside('unreadable');
      store = await FileLocalStore.open(directory, cipher);
      deviceId = await _deviceId(store);
    }

    final outbox = Outbox(store);
    final cache = OfflineCache(store, outbox);
    final worker = SyncWorker(
      store: store,
      outbox: outbox,
      cache: cache,
      remote: remote,
      device: device(deviceId),
      context: context,
      currentUserId: currentUserId,
      log: (event, fields) => _log(logger, event, fields),
    );
    return SyncServices._(
      store: store,
      outbox: outbox,
      cache: cache,
      worker: worker,
      storeReset: reset,
    );
  }

  /// Encrypted local store.
  final LocalStore store;

  /// Queue of results and setting changes.
  final Outbox outbox;

  /// Offline cache of assignments and content.
  final OfflineCache cache;

  /// The sync worker.
  final SyncWorker worker;

  /// The store was replaced by an empty one at opening (key lost or files
  /// unreadable) **[Assumption – pending D64]**.
  final bool storeReset;

  /// Stops the worker and closes the store. Queued data stays on disk.
  Future<void> dispose() async {
    await worker.dispose();
    await store.close();
  }

  static Future<bool> _hasFiles(Directory directory) async =>
      await directory.exists() && !(await directory.list().isEmpty);

  /// Random install ID, created once (NFR-PRIV-05: never a hardware ID).
  static Future<String> _deviceId(LocalStore store) async {
    final existing = (await store.get(deviceCollection, 'this'))?['id'];
    if (existing is String) return existing;
    final id = uuidV4();
    await store.write([
      StoreOp.put(deviceCollection, 'this', {'id': id}),
    ]);
    return id;
  }

  /// Maps the worker's log hook to the app logger with the allowed keys
  /// only (counts and enum names; docs/12 §6.6).
  static void _log(
    BenaaLogger logger,
    String event,
    Map<String, Object> fields,
  ) {
    final name = event.replaceAll('.', '_');
    final trigger = fields['trigger'];
    final kind = fields['kind'];
    final outcome = fields['outcome'];
    final suffix = [?outcome, ?kind].join('_');
    final fullName = suffix.isEmpty ? name : '${name}_$suffix';
    final logFields = <String, Object?>{
      'action': trigger,
      'count': fields['sent'] ?? fields['failures'],
      'durationMs': fields['retryInMs'],
    };
    if (event == 'sync.failed') {
      logger.warning('sync', fullName, logFields);
    } else {
      logger.info('sync', fullName, logFields);
    }
  }
}
