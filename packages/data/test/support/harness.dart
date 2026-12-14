import 'dart:async';
import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';

import 'fake_remote.dart';
import 'fixtures.dart';

/// One "app process": store, outbox, cache and worker wired together.
final class Harness {
  Harness(
    this.store,
    this.remote, {
    this.context = PlayContext.home,
    this.userId = guardianId,
    BackoffPolicy backoff = const BackoffPolicy(jitter: 0),
  }) {
    outbox = Outbox(store);
    cache = OfflineCache(store, outbox);
    worker = SyncWorker(
      store: store,
      outbox: outbox,
      cache: cache,
      remote: remote,
      device: homeDevice(),
      context: context,
      currentUserId: () => userId,
      backoff: backoff,
      random: Random(1),
      log: (event, fields) => logs.add('$event $fields'),
    );
    worker.attach(
      connectivity: connectivity.stream,
      foreground: foreground.stream,
    );
  }

  final LocalStore store;
  final FakeRemote remote;
  final PlayContext context;
  String? userId;
  late final Outbox outbox;
  late final OfflineCache cache;
  late final SyncWorker worker;
  final List<String> logs = [];
  final StreamController<bool> connectivity = StreamController<bool>();
  final StreamController<bool> foreground = StreamController<bool>();

  /// Airplane mode on: the OS reports offline and the network fails.
  Future<void> goOffline() async {
    remote.offline = true;
    connectivity.add(false);
    await Future<void>.delayed(Duration.zero);
  }

  /// Airplane mode off: the reconnect trigger starts a sync.
  Future<void> goOnline() async {
    remote.offline = false;
    connectivity.add(true);
    await Future<void>.delayed(Duration.zero);
    await worker.whenIdle();
  }

  /// Plays [assignmentId] from the cache: started + ended events.
  Future<List<ResultEvent>> play(String assignmentId, {String? session}) async {
    final p = await cache.openActivity(assignmentId);
    if (p == null) throw StateError('not playable offline');
    // The engine loads its media from the cache, not the network.
    for (final id in p.assets.keys) {
      if (await p.loadAsset(id) == null) throw StateError('asset missing');
    }
    final s = session ?? uuidV4();
    final events = [
      event(p, session: s, context: context),
      event(
        p,
        session: s,
        context: context,
        type: ResultEventType.activityEnded,
      ),
    ];
    for (final e in events) {
      await worker.record(e);
    }
    cache.closeActivity(p);
    await worker.whenIdle();
    return events;
  }

  Future<void> dispose() async {
    await worker.dispose();
    await connectivity.close();
    await foreground.close();
  }
}
