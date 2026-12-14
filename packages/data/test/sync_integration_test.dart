import 'dart:io';

import 'dart:math';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';

import 'support/fake_remote.dart';
import 'support/fixtures.dart';
import 'support/harness.dart';

void main() {
  final a1 = assignmentIdFor(1);

  group('airplane-mode play (FR-SY-01, FR-CM-18, NFR-OFF-01)', () {
    test(
      'cached activities play offline; results are sent once on reconnect',
      () async {
        final h = Harness(InMemoryLocalStore(), FakeRemote());
        final first = await h.worker.start();
        expect(first.outcome, SyncOutcome.success);
        expect(
          first.assetsDownloaded,
          3,
        ); // image, audio, low-stimulation variant

        await h.goOffline();
        final views = await h.cache.assignmentsFor(childId, PlayContext.home);
        expect(views.single.playableOffline, isTrue);

        final events = await h.play(a1);
        expect(h.remote.ingestCalls, 0);
        expect((await h.worker.status()).pending, 2);
        expect((await h.worker.syncNow()).outcome, SyncOutcome.offline);

        await h.goOnline();
        expect(h.remote.storedEvents.keys, {for (final e in events) e.eventId});
        expect(h.remote.insertedCount, 2);
        expect(
          h.remote.storedEvents.values.every((e) => e['queuedOffline'] == true),
          isTrue,
        );
        final status = await h.worker.status();
        expect((status.pending, status.rejected), (0, 0));
        expect(status.lastSyncedAt, isNotNull);
        await h.dispose();
      },
    );

    test('nothing is playable before the first sync', () async {
      final h = Harness(InMemoryLocalStore(), FakeRemote());
      await h.goOffline();
      expect(await h.cache.assignmentsFor(childId, PlayContext.home), isEmpty);
      expect(await h.cache.openActivity(a1), isNull);
      await h.dispose();
    });

    test('an activity whose media is not cached is not playable', () async {
      final remote = FakeRemote();
      remote.mediaBytes[assetAudioId] =
          remote.mediaBytes[assetImageId]!; // bad checksum
      final h = Harness(InMemoryLocalStore(), remote);
      final report = await h.worker.start();
      expect(report.outcome, SyncOutcome.partial);
      expect(report.assetsFailed, 1);
      expect(h.worker.retryScheduled, isTrue);
      final views = await h.cache.assignmentsFor(childId, PlayContext.home);
      expect(views.single.playableOffline, isFalse);
      expect(await h.cache.openActivity(a1), isNull);
      await h.dispose();
    });
  });

  group('kill and restart with a pending queue (NFR-OFF-02)', () {
    late Directory dir;
    final key = AesGcmStoreCipher.generateKey();
    setUp(
      () async => dir = await Directory.systemTemp.createTemp('benaa_kill'),
    );
    tearDown(() async => dir.delete(recursive: true));

    test(
      'queued events and the cache survive a kill; delivered exactly once',
      () async {
        final remote = FakeRemote();
        // Process 1: sync, go offline, play, then the app is killed (no close).
        final p1 = Harness(
          await FileLocalStore.open(dir, AesGcmStoreCipher(key)),
          remote,
        );
        await p1.worker.start();
        await p1.goOffline();
        final events = await p1.play(a1);
        await p1.worker.dispose(); // timers only; the store is never closed

        // The files on disk hold no readable child data.
        for (final f in dir.listSync().whereType<File>()) {
          final text = String.fromCharCodes(f.readAsBytesSync());
          expect(text, isNot(contains(piiMarker)));
          expect(text, isNot(contains(childId)));
        }

        // Process 2: still offline at start; the cache still plays.
        final p2 = Harness(
          await FileLocalStore.open(dir, AesGcmStoreCipher(key)),
          remote,
        );
        await p2.goOffline();
        expect((await p2.worker.status()).pending, 2);
        final more = await p2.play(a1);
        expect((await p2.worker.status()).pending, 4);

        await p2.goOnline();
        expect(remote.insertedCount, 4);
        expect(remote.storedEvents.keys.toSet(), {
          for (final e in [...events, ...more]) e.eventId,
        });
        final calls = remote.ingestCalls;
        await p2.worker.syncNow();
        expect(remote.ingestCalls, calls, reason: 'nothing left to send');
        await p2.dispose();
      },
    );
  });

  group('resend after a lost reply (NFR-OFF-04)', () {
    test(
      'the batch is resent; the server reports duplicates; no doubles',
      () async {
        final remote = FakeRemote();
        final h = Harness(InMemoryLocalStore(), remote);
        await h.worker.start();
        await h.goOffline();
        final events = await h.play(a1);

        remote.loseNextReply = true;
        await h.goOnline(); // reconnect run: stored on the server, reply lost
        expect(remote.insertedCount, 2);
        var status = await h.worker.status();
        expect(status.pending, 2, reason: 'device did not get the reply');
        expect(status.lastErrorKind, RemoteErrorKind.network);
        expect(h.worker.retryScheduled, isTrue);

        final report = await h.worker.syncNow();
        expect(report.outcome, SyncOutcome.success);
        expect(report.sent, 2); // as duplicates
        expect(remote.insertedCount, 2);
        expect(remote.storedEvents.length, events.length);
        status = await h.worker.status();
        expect((status.pending, status.consecutiveFailures), (0, 0));
        await h.dispose();
      },
    );
  });

  group('retry with exponential backoff (NFR-OFF-03)', () {
    test('failed runs retry after 5 s, 10 s, … until the server answers', () {
      fakeAsync((async) {
        final remote = FakeRemote();
        final h = Harness(InMemoryLocalStore(), remote);
        SyncReport? report;
        h.worker.start().then((r) => report = r);
        async.flushMicrotasks();
        expect(report!.outcome, SyncOutcome.success);

        // Connectivity says online, but the server cannot be reached.
        remote.offline = true;
        final p = PlayableActivity(
          assignment: assignment(),
          planVersionId: null,
          activity: activityVersion(),
          bundle: bundle,
          assets: const {},
          loadAsset: (_) async => null,
        );
        h.worker.record(event(p, type: ResultEventType.activityEnded));
        async.flushMicrotasks();
        expect(h.worker.retryScheduled, isTrue);
        expect(remote.ingestCalls, 0);

        async.elapse(const Duration(seconds: 4));
        expect(remote.storedEvents, isEmpty);
        async.elapse(const Duration(seconds: 1)); // 5 s: retry 1 fails
        expect(h.worker.retryScheduled, isTrue);

        remote.offline = false;
        async.elapse(const Duration(seconds: 9));
        expect(remote.storedEvents, isEmpty);
        async.elapse(const Duration(seconds: 1)); // 10 s: retry 2 succeeds
        expect(remote.storedEvents, hasLength(1));
        expect(h.worker.retryScheduled, isFalse);
        h.dispose();
        async.flushMicrotasks();
      });
    });

    test('foreground starts a run and a periodic timer', () {
      fakeAsync((async) {
        final remote = FakeRemote();
        final h = Harness(InMemoryLocalStore(), remote);
        h.foreground.add(true);
        async.flushMicrotasks();
        expect(
          h.logs.where((l) => l.contains('trigger: foreground')),
          hasLength(1),
        );
        async.elapse(const Duration(minutes: 15));
        expect(
          h.logs.where((l) => l.contains('trigger: periodic')),
          hasLength(1),
        );
        h.foreground.add(false);
        async.elapse(const Duration(minutes: 30));
        expect(
          h.logs.where((l) => l.contains('trigger: periodic')),
          hasLength(1),
        );
        h.dispose();
        async.flushMicrotasks();
      });
    });
  });

  group('session and device', () {
    test(
      'an expired session is refreshed once, then the call is retried',
      () async {
        final remote = FakeRemote()..expireSessionOnce = true;
        final h = Harness(InMemoryLocalStore(), remote);
        expect((await h.worker.start()).outcome, SyncOutcome.success);
        expect(remote.refreshCalls, 1);
        await h.dispose();
      },
    );

    test('unknown_device: the device registers again and resends', () async {
      final remote = FakeRemote();
      final h = Harness(InMemoryLocalStore(), remote);
      await h.worker.start();
      remote.registeredDevices.clear(); // e.g. server restored from backup
      await h.goOffline();
      await h.play(a1);
      await h.goOnline();
      expect(remote.storedEvents, hasLength(2));
      expect((await h.worker.status()).pending, 0);
      await h.dispose();
    });

    test('a revoked device keeps its events and reports partial', () async {
      final remote = FakeRemote();
      final h = Harness(InMemoryLocalStore(), remote);
      await h.worker.start();
      remote
        ..registeredDevices.clear()
        ..deviceRevoked = true;
      await h.goOffline();
      await h.play(a1);
      await h.goOnline();
      final report = await h.worker.syncNow();
      expect(report.outcome, SyncOutcome.partial);
      expect(h.worker.retryScheduled, isTrue);
      expect((await h.worker.status()).pending, 2);
      await h.dispose();
    });

    test('signed out: nothing is sent', () async {
      final remote = FakeRemote();
      final h = Harness(InMemoryLocalStore(), remote)..userId = null;
      expect((await h.worker.syncNow()).outcome, SyncOutcome.signedOut);
      expect(remote.ingestCalls + remote.registeredDevices.length, 0);
      await h.dispose();
    });

    test(
      'D40: on a shared tablet specialist B uploads what A recorded',
      () async {
        final remote = FakeRemote()
          ..assignments = [assignment(place: AssignmentPlace.center)];
        final h = Harness(
          InMemoryLocalStore(),
          remote,
          context: PlayContext.centerSession,
          userId: specialistA,
        );
        await h.worker.start();
        await h.goOffline();
        await h.play(a1);
        h.userId = specialistB; // A locks, B unlocks with PIN
        await h.goOnline();
        expect(
          remote.storedEvents.values.map((e) => e['recordedByUserId']).toSet(),
          {specialistA},
        );
        expect(remote.storedEvents.values.map((e) => e['context']).toSet(), {
          'center_session',
        });
        await h.dispose();
      },
    );

    test(
      'runs are serialised: concurrent triggers give at most one more run',
      () async {
        final h = Harness(InMemoryLocalStore(), FakeRemote());
        final runs = await Future.wait([
          h.worker.syncNow(),
          h.worker.syncNow(),
          h.worker.syncNow(),
        ]);
        expect(runs.every((r) => r.outcome == SyncOutcome.success), isTrue);
        expect(h.logs.where((l) => l.startsWith('sync.done')), hasLength(2));
        await h.dispose();
      },
    );
  });

  group(
    'server-authoritative pull and conflicts (FR-SY-05, FR-SY-06, NFR-OFF-06)',
    () {
      test(
        'a pause mid-activity does not interrupt it; it is gone afterwards',
        () async {
          final remote = FakeRemote();
          final h = Harness(InMemoryLocalStore(), remote);
          await h.worker.start();
          final running = (await h.cache.openActivity(a1))!;

          remote.assignments = [assignment(status: AssignmentStatus.paused)];
          await h.worker.syncNow();
          // Still running with its frozen config and cached media.
          expect(running.activity.version.config['pairs'], 4);
          expect(await running.loadAsset(assetImageId), isNotNull);
          await h.worker.record(
            event(running, type: ResultEventType.activityEnded),
          );
          await h.worker.whenIdle();
          expect(
            remote.storedEvents,
            hasLength(1),
          ); // still accepted (docs/12 9.4)
          h.cache.closeActivity(running);

          expect(
            await h.cache.assignmentsFor(childId, PlayContext.home),
            isEmpty,
          );
          expect(await h.cache.openActivity(a1), isNull);
          await h.worker.syncNow(); // unpinned now: unused files are removed
          expect(await h.store.blobKeys(), isEmpty);
          await h.dispose();
        },
      );

      test(
        'results keep the activity and plan version they were played with',
        () async {
          final remote = FakeRemote()..planVersions = {planId: planVersionId};
          final h = Harness(InMemoryLocalStore(), remote);
          await h.worker.start();
          await h.goOffline();
          final v1Events = await h.play(a1);

          // While offline the specialist moves the assignment to v2.
          remote
            ..activityVersions[const VersionKey('ACT-MEM-0001', 2)] =
                activityVersion(version: 2)
            ..assignments = [assignment(version: 2)]
            ..planVersions = {planId: '00000000-0000-4000-8000-00000000d102'};
          await h.goOnline();
          for (final e in v1Events) {
            expect(remote.storedEvents[e.eventId]!['activityVersion'], 1);
            expect(
              remote.storedEvents[e.eventId]!['planVersionId'],
              planVersionId,
            );
          }
          final next = (await h.cache.openActivity(a1))!;
          expect(next.activityVersion, 2);
          expect(next.planVersionId, '00000000-0000-4000-8000-00000000d102');
          await h.dispose();
        },
      );

      test(
        'comfort settings: per-field last writer wins; refused field reverts',
        () async {
          final remote = FakeRemote();
          final h = Harness(InMemoryLocalStore(), remote);
          await h.worker.start();
          await h.goOffline();

          await h.cache.setComfortField(childId, ComfortField.soundVolume, 30);
          await h.cache.setComfortField(
            childId,
            ComfortField.lowStimulation,
            true,
          );
          var local = (await h.cache.comfortSettings(childId))!;
          expect((local.soundVolume, local.lowStimulation), (30, true));
          expect((await h.worker.status()).pendingCommands, 2);

          // Meanwhile at the center: high contrast on, low stimulation locked.
          final row = remote.comfortRows[childId]!.toJson()
            ..['high_contrast'] = true;
          remote.comfortRows[childId] = ChildComfortSettings.fromJson(row);
          remote.lockedComfortColumns.add('low_stimulation');

          await h.goOnline();
          local = (await h.cache.comfortSettings(childId))!;
          expect(local.soundVolume, 30); // device change applied
          expect(local.highContrast, isTrue); // unrelated field kept
          expect(local.lowStimulation, isFalse); // refused by server: reverted
          expect((await h.worker.status()).pendingCommands, 0);
          await h.dispose();
        },
      );

      test(
        'a child removed from the account is purged; its results are kept',
        () async {
          final remote = FakeRemote();
          final h = Harness(InMemoryLocalStore(), remote);
          await h.worker.start();
          await h.goOffline();
          await h.play(a1);
          await h.cache.setComfortField(childId, ComfortField.soundOn, false);

          remote.children = [];
          await h.goOnline();
          expect(await h.cache.children(), isEmpty);
          expect(await h.cache.comfortSettings(childId), isNull);
          expect(await h.cache.accommodations(childId), isNull);
          final status = await h.worker.status();
          expect(status.rejected, 2); // not_linked: kept, not retried forever
          expect(status.pendingCommands, 0);
          await h.dispose();
        },
      );

      test(
        'context filter: home lists home/both, center lists center/both',
        () async {
          final remote = FakeRemote()
            ..assignments = [
              assignment(n: 1, place: AssignmentPlace.home),
              assignment(n: 2, place: AssignmentPlace.center),
              assignment(n: 3, place: AssignmentPlace.both),
            ];
          final home = Harness(InMemoryLocalStore(), remote);
          await home.worker.start();
          final listed = await home.cache.assignmentsFor(
            childId,
            PlayContext.home,
          );
          expect(
            [for (final v in listed) v.assignment.id],
            [assignmentIdFor(1), assignmentIdFor(3)],
          );
          final center = await home.cache.assignmentsFor(
            childId,
            PlayContext.centerSession,
          );
          expect(
            [for (final v in center) v.assignment.id],
            [assignmentIdFor(2), assignmentIdFor(3)],
          );
          await home.dispose();
        },
      );
    },
  );

  group('purge and privacy (NFR-OFF-10, NFR-PRIV-04)', () {
    test(
      'logout purge keeps unsent results; expiry purges an old cache',
      () async {
        var now = t0;
        final store = InMemoryLocalStore();
        final h = Harness(store, FakeRemote());
        await h.worker.start();
        await h.goOffline();
        await h.play(a1);
        await h.cache.purgeAll();
        expect(await h.cache.children(), isEmpty);
        expect(await store.blobKeys(), isEmpty);
        expect((await h.worker.status()).pending, 2);

        final outbox = Outbox(store);
        final cache = OfflineCache(store, outbox, clock: Clock(() => now));
        await cache.applySnapshot(
          RemoteSnapshot(
            children: [child()],
            assignments: const [],
            comfort: const [],
            accommodations: const [],
          ),
        );
        now = t0.add(const Duration(days: 29));
        expect(await cache.purgeIfExpired(const Duration(days: 30)), isFalse);
        now = t0.add(const Duration(days: 31));
        expect(await cache.purgeIfExpired(const Duration(days: 30)), isTrue);
        expect(await cache.children(), isEmpty);
        await h.dispose();
      },
    );

    test('logs never contain child names or IDs', () async {
      final remote = FakeRemote()..loseNextReply = true;
      final h = Harness(InMemoryLocalStore(), remote);
      await h.worker.start();
      await h.play(a1);
      await h.worker.syncNow();
      expect(h.logs, isNotEmpty);
      for (final line in h.logs) {
        expect(line, isNot(contains(piiMarker)));
        expect(line, isNot(contains(childId)));
        expect(line, isNot(contains(guardianId)));
      }
      await h.dispose();
    });

    test('status stream reports pending counts for the indicator', () async {
      final h = Harness(InMemoryLocalStore(), FakeRemote());
      final seen = <int>[];
      final sub = h.worker.statusStream.listen((s) => seen.add(s.pending));
      await h.worker.start();
      await h.goOffline();
      await h.play(a1);
      await h.goOnline();
      await Future<void>.delayed(Duration.zero);
      expect(seen, containsAllInOrder([1, 2, 0]));
      await sub.cancel();
      await h.dispose();
    });
  });

  test('uuidV4 has the version and variant bits', () {
    final id = uuidV4(Random(3));
    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });
}
