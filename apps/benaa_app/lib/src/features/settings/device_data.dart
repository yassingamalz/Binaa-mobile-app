/// Child data kept on the device and its purge at sign-out (BK-044;
/// FR-ID-10, NFR-OFF-10).
library;

import 'package:benaa_data/benaa_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_results.dart';
import '../../data/sync.dart';

/// The child data on this device: the encrypted result outbox of
/// packages/data (BK-050) with its unsent and sent events.
abstract interface class DeviceChildData {
  /// Result events not yet sent to the server (FR-ID-10 warning).
  Future<int> unsentCount();

  /// Removes every cached child result from the device.
  Future<void> purge();
}

/// [DeviceChildData] on the encrypted outbox of packages/data (SQLCipher,
/// D72) through the sync service (BK-050): the purge also stops the
/// pending uploads first.
///
/// A database that cannot be opened (no cipher, no key storage) holds
/// nothing: then there is nothing to count or purge.
class SyncDeviceChildData implements DeviceChildData {
  const SyncDeviceChildData(this._sync, this._outbox);

  final SyncService _sync;
  final Outbox _outbox;

  @override
  Future<int> unsentCount() async {
    try {
      return await _outbox.count();
    } on Object {
      return 0;
    }
  }

  @override
  Future<void> purge() async {
    try {
      // Pending, sent and rejected events of every child on this device.
      // [Assumption – pending D40] a shared center tablet would keep the
      // pending ones (purgeAll(keepPending: true)).
      await _sync.purgeAll();
    } on Object {
      // No readable database: no stored child data.
    }
  }
}

final deviceChildDataProvider = Provider<DeviceChildData>(
  (ref) => SyncDeviceChildData(
    ref.watch(syncServiceProvider),
    ref.watch(outboxProvider),
  ),
);

/// The purge run at sign-out, before the session ends (BK-044, FR-ID-10):
/// [SyncService.purgeAll] through [deviceChildDataProvider].
final signOutPurgeProvider = Provider<Future<void> Function()>(
  (ref) => ref.watch(deviceChildDataProvider).purge,
);
