import 'dart:io';

import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  late LocalDatabase db;
  late FakeClock clock;
  late Outbox outbox;
  late FakeRemoteResultApi server;
  late SyncWorker worker;

  Outbox newOutbox(LocalDatabase d) =>
      Outbox(d, now: clock.call, random: FixedRandom(0));

  setUp(() {
    db = LocalDatabase(NativeDatabase.memory());
    clock = FakeClock();
    outbox = newOutbox(db);
    server = FakeRemoteResultApi();
    worker = SyncWorker(outbox: outbox, remote: server, batchSize: 2);
  });
  tearDown(() => db.close());

  Future<void> enqueue(Iterable<int> ns) async {
    for (final n in ns) {
      await outbox.enqueue(trialEvent(n));
    }
  }

  test('uploads in batches, oldest first, and marks events sent', () async {
    await enqueue([1, 2, 3, 4, 5]);
    final report = await worker.runOnce();
    expect(report.sent, 5);
    expect(report.remaining, 0);
    expect(report.error, isNull);
    expect(server.batchSizes, [2, 2, 1]);
    expect(server.stored.keys, [for (var n = 1; n <= 5; n++) eventIdFor(n)]);
    expect(server.lastPendingAfter, 0);
    // Nothing left: a second run does not call the server.
    await worker.runOnce();
    expect(server.calls, 3);
  });

  test('concurrent runOnce calls share one run', () async {
    await enqueue([1, 2]);
    final a = worker.runOnce();
    final b = worker.onAppForeground();
    expect(identical(a, b), isTrue);
    await a;
    expect(server.calls, 1);
    expect(worker.isRunning, isFalse);
  });

  test('rejected events are kept, not retried; others are sent', () async {
    await enqueue([1, 2, 3]);
    server.rejectWhen = (e) => e.eventId == eventIdFor(2) ? 'not_linked' : null;
    final report = await worker.runOnce();
    expect(report.sent, 2);
    expect(report.rejected, 1);
    expect(report.remaining, 0);
    expect(await outbox.count(status: OutboxStatus.rejected), 1);
    clock.advance(const Duration(hours: 1));
    await worker.runOnce();
    expect(server.received, 3); // the rejected event was not sent again
  });

  test('app_update_required keeps events queued (docs/12 9.4)', () async {
    await enqueue([1]);
    server.rejectWhen = (_) => 'app_update_required';
    final report = await worker.runOnce();
    expect(report.rejected, 0);
    expect(report.failed, 1);
    expect(await outbox.count(), 1);
    final row = await db.select(db.outboxEvents).getSingle();
    expect(row.lastError, 'app_update_required');
  });

  test('events missing from the reply are retried', () async {
    await enqueue([1]);
    final silent = SyncWorker(outbox: outbox, remote: _SilentApi());
    final report = await silent.runOnce();
    expect(report.failed, 1);
    expect(await outbox.count(), 1);
  });

  test('retryable events back off and are sent once due', () async {
    await enqueue([1, 2]);
    server.retryableIds.add(eventIdFor(2));
    var report = await worker.runOnce();
    expect(report.sent, 1);
    expect(report.failed, 1);
    expect(report.remaining, 1);

    server.retryableIds.clear();
    report = await worker.runOnce(); // still in backoff: nothing due
    expect(report.sent, 0);
    expect(server.calls, 1);

    clock.advance(const Duration(seconds: 5));
    report = await worker.runOnce();
    expect(report.sent, 1);
    expect(report.remaining, 0);
  });

  test(
    'airplane mode: play continues offline, reconnect delivers all',
    () async {
      server.failWith = UploadErrorCategory.offline;
      await enqueue([1, 2, 3]);
      var report = await worker.runOnce();
      expect(report.error, UploadErrorCategory.offline);
      expect(report.failed, 2); // first batch failed, run stopped
      expect(report.remaining, 3);
      expect(server.stored, isEmpty);

      // More play while offline.
      await enqueue([4]);
      clock.advance(const Duration(seconds: 5));
      report = await worker.runOnce();
      expect(report.error, UploadErrorCategory.offline);

      // Back online.
      server.failWith = null;
      clock.advance(const Duration(minutes: 1));
      report = await worker.onConnectivityRestored();
      expect(report.sent, 4);
      expect(report.remaining, 0);
      expect(server.stored, hasLength(4));
    },
  );

  test('an unexpected exception counts as "unknown" and is retried', () async {
    await enqueue([1]);
    final throwing = SyncWorker(outbox: outbox, remote: _ThrowingApi());
    final report = await throwing.runOnce();
    expect(report.error, UploadErrorCategory.unknown);
    final row = await db.select(db.outboxEvents).getSingle();
    expect(row.lastError, 'unknown');
    expect(row.attempts, 1);
  });

  test('resend after lost reply does not duplicate on the server', () async {
    await enqueue([1, 2]);
    server.loseNextReply = true;
    var report = await worker.runOnce();
    expect(report.error, UploadErrorCategory.timeout);
    expect(report.remaining, 2);
    expect(server.stored, hasLength(2)); // the server did store them

    clock.advance(const Duration(seconds: 5));
    report = await worker.runOnce();
    expect(report.sent, 2);
    expect(report.remaining, 0);
    expect(server.received, 4); // sent twice ...
    expect(server.stored, hasLength(2)); // ... stored once
  });

  test('kill and restart: pending queue survives in the file', () async {
    // Two databases exist at once here on purpose (memory + file).
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false,
    );
    final dir = await Directory.systemTemp.createTemp('binaa_outbox_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/local.sqlite');

    // First "app run": play offline, then the app is killed.
    final db1 = LocalDatabase(NativeDatabase(file));
    final outbox1 = newOutbox(db1);
    for (var n = 1; n <= 3; n++) {
      await outbox1.enqueue(trialEvent(n));
    }
    server.failWith = UploadErrorCategory.offline;
    await SyncWorker(outbox: outbox1, remote: server).runOnce();
    await db1.close();

    // Second run, online.
    server.failWith = null;
    clock.advance(const Duration(minutes: 1));
    final db2 = LocalDatabase(NativeDatabase(file));
    addTearDown(db2.close);
    final outbox2 = newOutbox(db2);
    expect(await outbox2.count(), 3);
    final report = await SyncWorker(outbox: outbox2, remote: server).runOnce();
    expect(report.sent, 3);
    expect(server.stored.keys, [for (var n = 1; n <= 3; n++) eventIdFor(n)]);
  });
}

class _SilentApi implements RemoteResultApi {
  @override
  Future<UploadOutcome> upload(
    List<Object?> events, {
    int? pendingAfter,
  }) async => UploadOutcome();
}

class _ThrowingApi implements RemoteResultApi {
  @override
  Future<UploadOutcome> upload(List<Object?> events, {int? pendingAfter}) =>
      throw StateError('socket closed while sending {"eventId": ...}');
}
