/// Child data kept on the device and its purge at sign-out (BK-044;
/// FR-ID-10, NFR-OFF-10).
library;

import 'package:benaa_data/benaa_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_results.dart';

/// The child data on this device: the encrypted result outbox of
/// packages/data (BK-050) with its unsent and sent events.
abstract interface class DeviceChildData {
  /// Result events not yet sent to the server (FR-ID-10 warning).
  Future<int> unsentCount();

  /// Removes every cached child result from the device.
  Future<void> purge();
}

/// [DeviceChildData] on the encrypted local database (SQLCipher, D72).
///
/// The rows are deleted from the encrypted file; the database key stays in
/// the Keystore / Keychain so the (now empty) file can be used by the next
/// account. A database that cannot be opened (no cipher, no key storage)
/// holds nothing: then there is nothing to count or purge.
class OutboxDeviceChildData implements DeviceChildData {
  const OutboxDeviceChildData(this._db, this._outbox);

  final LocalDatabase _db;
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
      // Table `outbox` (packages/data tables.dart): pending, sent and
      // rejected events of every child on this device.
      await _db.customStatement('DELETE FROM outbox');
    } on Object {
      // No readable database: no stored child data.
    }
  }
}

final deviceChildDataProvider = Provider<DeviceChildData>(
  (ref) => OutboxDeviceChildData(
    ref.watch(localDatabaseProvider),
    ref.watch(outboxProvider),
  ),
);

/// The purge run at sign-out, before the session ends (BK-044, FR-ID-10).
///
/// A single hook so the sync service (BK-050) can replace it with its own
/// purge when the tracks are merged; today it empties the encrypted outbox.
final signOutPurgeProvider = Provider<Future<void> Function()>(
  (ref) => ref.watch(deviceChildDataProvider).purge,
);
