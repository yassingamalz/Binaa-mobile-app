import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:clock/clock.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  late InMemoryLocalStore store;
  late Outbox outbox;
  late PlayableActivity play;
  var now = t0;

  setUp(() async {
    now = t0;
    store = InMemoryLocalStore();
    outbox = Outbox(store, clock: Clock(() => now));
    // A minimal playable snapshot for building events.
    play = PlayableActivity(
      assignment: assignment(),
      planVersionId: planVersionId,
      activity: activityVersion(),
      bundle: bundle,
      assets: const {},
      loadAsset: (_) async => null,
    );
  });

  test('add is idempotent by eventId and keeps queue order', () async {
    final a = event(play);
    final b = event(play, type: ResultEventType.activityEnded);
    expect(await outbox.add(a), isTrue);
    expect(await outbox.add(b), isTrue);
    expect(await outbox.add(a), isFalse);
    final pending = await outbox.pending();
    expect([for (final e in pending) e.eventId], [a.eventId, b.eventId]);
    expect((await outbox.counts()).pending, 2);
  });

  test('the stored event is the engine event, unchanged', () async {
    final a = event(play, recordedBy: specialistA);
    await outbox.add(a, recordedByUserId: specialistB);
    final stored = (await outbox.pending()).single;
    expect(ResultEvent.fromJson(stored.event), a);
  });

  test(
    'D40: the recorder is added when missing and kept when present',
    () async {
      final a = event(play);
      await outbox.add(a, recordedByUserId: specialistA);
      expect(
        (await outbox.pending()).single.event['recordedByUserId'],
        specialistA,
      );
    },
  );

  test('queuedOffline is set on the wire when the event waited', () async {
    final online = event(play);
    final offline = event(play);
    await outbox.add(online);
    await outbox.add(offline, enqueuedOffline: true);
    var wire = [for (final e in await outbox.pending()) e.toWire()];
    expect(wire[0]['queuedOffline'], isFalse);
    expect(wire[1]['queuedOffline'], isTrue);
    await outbox.recordFailedAttempt([online.eventId]);
    wire = [for (final e in await outbox.pending()) e.toWire()];
    expect(wire[0]['queuedOffline'], isTrue);
  });

  test(
    'ingest reply: accepted and duplicate are synced, rejected kept',
    () async {
      final a = event(play), b = event(play), c = event(play), d = event(play);
      for (final e in [a, b, c, d]) {
        await outbox.add(e);
      }
      await outbox.applyIngest(
        IngestResponse([
          IngestItemResult(a.eventId, IngestStatus.accepted),
          IngestItemResult(b.eventId, IngestStatus.duplicate),
          IngestItemResult(
            c.eventId,
            IngestStatus.rejected,
            reason: IngestRejectReason.noConsent,
          ),
          IngestItemResult(
            d.eventId,
            IngestStatus.rejected,
            reason: IngestRejectReason.unknownDevice,
          ),
        ]),
        retryableReasons: {IngestRejectReason.unknownDevice},
      );
      final byId = {for (final e in await outbox.entries()) e.eventId: e};
      expect(byId[a.eventId]!.status, OutboxStatus.synced);
      expect(byId[b.eventId]!.status, OutboxStatus.synced);
      expect(byId[c.eventId]!.status, OutboxStatus.rejected);
      expect(byId[c.eventId]!.reason, 'no_consent');
      expect(byId[d.eventId]!.status, OutboxStatus.pending);
      final counts = await outbox.counts();
      expect((counts.pending, counts.rejected), (1, 1));

      expect(await outbox.retryRejected(reason: 'no_consent'), 1);
      expect((await outbox.counts()).pending, 2);
    },
  );

  test('synced events are deleted only after the retention window', () async {
    final a = event(play);
    await outbox.add(a);
    await outbox.applyIngest(
      IngestResponse([IngestItemResult(a.eventId, IngestStatus.accepted)]),
    );
    expect(await outbox.purgeSynced(const Duration(days: 7)), 0);
    now = t0.add(const Duration(days: 8));
    expect(await outbox.purgeSynced(const Duration(days: 7)), 1);
    expect(await outbox.entries(), isEmpty);
  });

  test('a failed store write leaves no half-queued event', () async {
    store.failNextWrite = true;
    await expectLater(outbox.add(event(play)), throwsStateError);
    expect(await outbox.entries(), isEmpty);
  });

  test('comfort commands: validated, ordered, per child', () async {
    await outbox.addComfortChange(childId, ComfortField.soundVolume, 30);
    await outbox.addComfortChange(child2Id, ComfortField.soundOn, false);
    await outbox.addComfortChange(childId, ComfortField.highContrast, true);
    expect(
      () => outbox.addComfortChange(childId, ComfortField.soundVolume, 300),
      throwsArgumentError,
    );
    final mine = await outbox.commands(childId: childId);
    expect(
      [for (final c in mine) c.field],
      [ComfortField.soundVolume, ComfortField.highContrast],
    );
    await outbox.dropCommandsFor(childId);
    expect((await outbox.commands()).single.childId, child2Id);
  });
}
