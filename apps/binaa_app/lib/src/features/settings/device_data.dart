/// Child data kept on the device and its purge at sign-out (BK-044;
/// FR-ID-10, NFR-OFF-10).
library;

import 'package:binaa_data/binaa_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_results.dart';
import '../../data/sync.dart';
import '../child/child_comfort.dart';
import '../child/child_data.dart';
import '../child/game_sound_setting.dart';
import '../child/known_child_gender.dart';
import '../child/sticker_board.dart';
import '../parent/parent_providers.dart';
import '../parent/parent_repository.dart';

/// What "send now" before sign-out did (BK-044, FR-ID-10). Counts only.
final class SendUnsentResult {
  const SendUnsentResult({required this.waiting, this.rejected = 0})
    : possible = true;

  /// This build has no backend or no session for it: nothing was tried.
  const SendUnsentResult.notPossible()
    : possible = false,
      waiting = 0,
      rejected = 0;

  final bool possible;

  /// Results still on this device only.
  final int waiting;

  /// Results the center did not accept in this try.
  final int rejected;
}

/// The child data on this device: the encrypted result outbox of
/// packages/data (BK-050) with its unsent and sent events, and the copies
/// of plan, comfort settings, avatar, progress and parent overview.
abstract interface class DeviceChildData {
  /// Result events not yet sent to the server (FR-ID-10 warning).
  Future<int> unsentCount();

  /// Tries to send the unsent results now (FR-ID-10: "can sync first").
  /// Throws when the device storage cannot be read.
  Future<SendUnsentResult> sendUnsent();

  /// Removes every cached child result and copy from the device.
  Future<void> purge();
}

/// [DeviceChildData] on the encrypted outbox of packages/data (SQLCipher,
/// D72) through the sync service (BK-050): the purge also stops the
/// pending uploads first, then empties the local cache of the same
/// database: cached child plans, comfort and avatar edits, progress and
/// stars of every child (`plan:`, `comfort_pending:`, `avatar_pending:`,
/// `progress:`, `game_sounds:`, `stickers:` keys; FR-ID-10, NFR-OFF-10) and the last parent overviews
/// ([ParentCacheStore]). Answers of the server still on their way are not
/// stored after the purge.
///
/// A database that cannot be opened (no cipher, no key storage) holds
/// nothing: then there is nothing to count or purge.
class SyncDeviceChildData implements DeviceChildData {
  const SyncDeviceChildData({
    required this._sync,
    required this._outbox,
    required this._cache,
    required this._plans,
    required this._parentCache,
  });

  final SyncService _sync;
  final Outbox _outbox;
  final LocalCache _cache;
  final PlanSync _plans;
  final ParentCacheStore _parentCache;

  @override
  Future<int> unsentCount() async {
    try {
      return await _outbox.count();
    } on Object {
      return 0;
    }
  }

  @override
  Future<SendUnsentResult> sendUnsent() async {
    if (!_sync.canSync) return const SendUnsentResult.notPossible();
    final report = await _sync.syncNow();
    return SendUnsentResult(
      // Null: the try itself failed; count again (throws when unreadable).
      waiting: report?.remaining ?? await _outbox.count(),
      rejected: report?.rejected ?? 0,
    );
  }

  @override
  Future<void> purge() async {
    _plans.dropRunningWrites();
    try {
      // Pending, sent and rejected events of every child on this device.
      // [Assumption – pending D40] a shared center tablet would keep the
      // pending ones (purgeAll(keepPending: true)).
      await _sync.purgeAll();
    } on Object {
      // No readable database: no stored child data.
    }
    try {
      await _cache.clear();
    } on Object {
      // No readable database: nothing cached.
    }
    await _parentCache.clear();
  }
}

final deviceChildDataProvider = Provider<DeviceChildData>(
  (ref) => SyncDeviceChildData(
    sync: ref.watch(syncServiceProvider),
    outbox: ref.watch(outboxProvider),
    cache: ref.watch(localCacheProvider),
    plans: ref.watch(planSyncProvider),
    parentCache: ref.watch(parentCacheStoreProvider),
  ),
);

/// Forgets the child data the app still holds in memory after sign-out:
/// plan with avatar, progress, stickers, comfort settings and the child chosen in the
/// parent area. Outside `SessionController.signOut`, because some of these
/// providers watch the session (circular dependency in Riverpod).
void forgetChildDataInMemory(ProviderContainer container) {
  container
    ..invalidate(childPlanProvider)
    // The stores keep a copy in memory: they go first.
    ..invalidate(childProgressStoreProvider)
    ..invalidate(gameSoundStoreProvider)
    ..invalidate(knownChildGenderStoreProvider)
    ..invalidate(childGenderOfProvider)
    ..invalidate(stickerBoardStoreProvider)
    ..invalidate(childProgressProvider)
    ..invalidate(childGameSoundsProvider)
    ..invalidate(stickerBoardProvider)
    ..invalidate(childComfortSettingsProvider)
    ..invalidate(selectedParentChildRefProvider);
}

/// The purge run at sign-out, before the session ends (BK-044, FR-ID-10):
/// [SyncService.purgeAll] through [deviceChildDataProvider].
final signOutPurgeProvider = Provider<Future<void> Function()>(
  (ref) => ref.watch(deviceChildDataProvider).purge,
);
