import 'package:binaa_data/binaa_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  late LocalDatabase db;
  late FakeClock clock;
  late Outbox outbox;

  setUp(() {
    db = LocalDatabase(NativeDatabase.memory());
    clock = FakeClock();
    outbox = Outbox(db, now: clock.call, random: FixedRandom(0));
  });
  tearDown(() => db.close());

  group('enqueue', () {
    test('stores the event with queuedOffline and round-trips it', () async {
      expect(await outbox.enqueue(trialEvent(1)), isTrue);
      final pending = await outbox.pending();
      expect(pending, hasLength(1));
      expect(pending.single.eventId, eventIdFor(1));
      expect(pending.single.attempts, 0);
      expect(
        pending.single.toEvent(),
        trialEvent(1).copyWith(queuedOffline: true),
      );
    });

    test('is idempotent on eventId: second enqueue is a no-op', () async {
      expect(await outbox.enqueue(trialEvent(1)), isTrue);
      final changed = trialEvent(1)
          .copyWith(payload: {...trialEvent(1).payload, 'trialIndex': 99});
      expect(await outbox.enqueue(trialEvent(1)), isFalse);
      expect(await outbox.enqueue(changed), isFalse);
      expect(await outbox.count(), 1);
      // The first payload stays (append-only, NFR-OFF-05).
      expect(
        (await outbox.pending()).single.toEvent(),
        trialEvent(1).copyWith(queuedOffline: true),
      );
    });

    test('pending returns oldest first, limited', () async {
      for (final n in [5, 3, 9, 1]) {
        await outbox.enqueue(trialEvent(n));
      }
      final ids = [for (final e in await outbox.pending()) e.eventId];
      expect(ids, [
        for (final n in [5, 3, 9, 1]) eventIdFor(n),
      ]);
      expect(await outbox.pending(limit: 2), hasLength(2));
    });
  });

  group('delivery state', () {
    setUp(() async {
      for (var n = 1; n <= 3; n++) {
        await outbox.enqueue(trialEvent(n));
      }
    });

    test('markSent removes events from pending', () async {
      await outbox.markSent([eventIdFor(1), eventIdFor(2)]);
      expect(await outbox.count(), 1);
      expect(await outbox.count(status: OutboxStatus.sent), 2);
      expect(
        [for (final e in await outbox.pending()) e.eventId],
        [eventIdFor(3)],
      );
    });

    test(
      'markRejected keeps the row, stops retries, sanitises the code',
      () async {
        await outbox.markRejected([eventIdFor(2)], 'Not Linked: child 123!');
        expect(await outbox.count(status: OutboxStatus.rejected), 1);
        expect(await outbox.count(), 2);
        final row = await (db.select(
          db.outboxEvents,
        )..where((r) => r.eventId.equals(eventIdFor(2)))).getSingle();
        expect(row.lastError, 'notlinkedchild123');
      },
    );

    test('markFailed backs off exponentially, capped, with jitter', () async {
      final id = eventIdFor(1);
      final expected = <Duration>[
        const Duration(seconds: 5),
        const Duration(seconds: 10),
        const Duration(seconds: 20),
        const Duration(seconds: 40),
      ];
      for (final delay in expected) {
        await outbox.markFailed([id], 'offline');
        // Not due just before the delay ends ...
        clock.advance(delay - const Duration(milliseconds: 1));
        expect(
          (await outbox.pending()).map((e) => e.eventId),
          isNot(contains(id)),
        );
        // ... due exactly at the end.
        clock.advance(const Duration(milliseconds: 1));
        expect((await outbox.pending()).map((e) => e.eventId), contains(id));
      }
      final row = await (db.select(
        db.outboxEvents,
      )..where((r) => r.eventId.equals(id))).getSingle();
      expect(row.attempts, 4);
      expect(row.lastError, 'offline');
    });

    test('nextDueAt reports the earliest retry time', () async {
      expect(await outbox.nextDueAt(), clock.now);
      await outbox.markFailed([eventIdFor(1), eventIdFor(2)], 'server');
      await outbox.markSent([eventIdFor(3)]);
      expect(
        await outbox.nextDueAt(),
        clock.now.add(const Duration(seconds: 5)),
      );
      await outbox.markSent([eventIdFor(1), eventIdFor(2)]);
      expect(await outbox.nextDueAt(), isNull);
    });

    test('purgeSent deletes only sent rows older than the window', () async {
      await outbox.markSent([eventIdFor(1)]);
      clock.advance(const Duration(days: 8));
      await outbox.markSent([eventIdFor(2)]);
      expect(await outbox.purgeSent(olderThan: const Duration(days: 7)), 1);
      expect(await outbox.count(status: OutboxStatus.sent), 1);
      expect(await outbox.count(), 1);
    });
  });

  test('eventsSince reads a child\'s events from a time, any state '
      '(BK-064)', () async {
    await outbox.enqueue(trialEvent(1));
    clock.advance(const Duration(hours: 1));
    final from = clock.now;
    await outbox.enqueue(trialEvent(2));
    await outbox.enqueue(
      trialEvent(3, childRef: '44444444-4444-4444-8444-444444444444'),
    );
    await outbox.enqueue(trialEvent(4));
    await outbox.markSent([eventIdFor(4)]);
    final events = await outbox.eventsSince(childA, from);
    expect([for (final e in events) e.eventId], [eventIdFor(2), eventIdFor(4)]);
    expect(events.first, trialEvent(2).copyWith(queuedOffline: true));
  });

  group('Backoff', () {
    test('cap and jitter range', () {
      const b = Backoff(
        baseDelay: Duration(seconds: 5),
        maxDelay: Duration(minutes: 15),
        jitter: 0.5,
      );
      expect(b.delayFor(0, FixedRandom(0)), Duration.zero);
      expect(b.delayFor(100, FixedRandom(0)), const Duration(minutes: 15));
      // Full jitter draw removes at most half the delay.
      expect(b.delayFor(1, FixedRandom(0.999999)).inMilliseconds, 2500);
      expect(b.delayFor(100, FixedRandom(1)), const Duration(seconds: 450));
    });
  });

  test('sanitizeCode keeps only short code characters', () {
    expect(Outbox.sanitizeCode('offline'), 'offline');
    expect(Outbox.sanitizeCode(''), 'unknown');
    expect(Outbox.sanitizeCode('x' * 100), hasLength(40));
  });
}
