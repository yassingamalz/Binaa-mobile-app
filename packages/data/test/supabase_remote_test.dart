import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

const deviceId = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';

void main() {
  late FakeIngestRpc rpc;
  late FakeSessionTokens tokens;
  late MemoryKeyStore keys;
  late SupabaseRemoteResultApi remote;

  setUp(() {
    rpc = FakeIngestRpc();
    tokens = FakeSessionTokens();
    keys = MemoryKeyStore()..values[DeviceIdentity.storageName] = deviceId;
    remote = SupabaseRemoteResultApi(
      transport: rpc,
      tokens: tokens,
      device: DeviceIdentity(keys),
      description: const DeviceDescription(
        platform: 'android',
        appVersion: '0.1.0',
      ),
    );
  });

  List<ResultEvent> events(Iterable<int> ns) => [
    for (final n in ns) trialEvent(n),
  ];

  Future<UploadErrorCategory?> failure(Future<Object?> f) async {
    try {
      await f;
      return null;
    } on RemoteUploadException catch (e) {
      return e.category;
    }
  }

  test(
    'registers the device once, then sends the batch in the RPC format',
    () async {
      final out = await remote.upload(events([1, 2]), pendingAfter: 7);
      expect(out.stored, {eventIdFor(1), eventIdFor(2)});
      expect(
        [for (final c in rpc.calls) c.function],
        ['register_device', 'ingest_events'],
      );

      final reg = rpc.calls.first.params;
      expect(reg['p_device_id'], deviceId);
      expect(reg['p_platform'], 'android');
      expect(reg['p_app_version'], '0.1.0');

      final ingest = rpc.calls.last;
      expect(ingest.accessToken, 'token-1');
      expect(ingest.params['p_device_id'], deviceId);
      expect(ingest.params['p_pending_after'], 7);
      final sent = ingest.params['p_events']! as List;
      expect(sent, hasLength(2));
      final first = (sent.first as Map).cast<String, Object?>();
      // ResultEvent.toJson(): the keys ingest_events reads (camelCase).
      for (final k in [
        'eventId',
        'eventType',
        'childRef',
        'sessionId',
        'assignmentId',
        'activityId',
        'activityVersion',
        'context',
        'deviceTimestamp',
        'deviceTzOffsetMin',
        'appVersion',
        'payload',
      ]) {
        expect(first, contains(k), reason: k);
      }
      expect(first['eventId'], eventIdFor(1));

      await remote.upload(events([3]));
      expect(rpc.registerCalls, 1, reason: 'registered once per session');
      expect(rpc.ingestCalls, 2);
    },
  );

  test('a new device ID is made and kept when none is stored', () async {
    keys.values.clear();
    await remote.upload(events([1]));
    final made = keys.values[DeviceIdentity.storageName];
    expect(
      made,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(rpc.calls.last.params['p_device_id'], made);
  });

  test('resend is idempotent: duplicates count as stored', () async {
    await remote.upload(events([1, 2]));
    final out = await remote.upload(events([1, 2, 3]));
    expect(out.stored, {eventIdFor(1), eventIdFor(2), eventIdFor(3)});
    expect(rpc.stored, hasLength(3));
  });

  test('per-event results: rejected with reason, others stored', () async {
    rpc.rejectWhen = (e) => e['eventId'] == eventIdFor(2) ? 'no_consent' : null;
    final out = await remote.upload(events([1, 2, 3]));
    expect(out.stored, {eventIdFor(1), eventIdFor(3)});
    expect(out.rejected, {eventIdFor(2): 'no_consent'});
    expect(out.retryable, isEmpty);
  });

  test(
    'parseIngestReply: unknown status is retryable, foreign IDs ignored',
    () {
      final (out, unknown) = SupabaseRemoteResultApi.parseIngestReply({
        'results': [
          {'eventId': eventIdFor(1), 'status': 'accepted'},
          {'eventId': eventIdFor(2), 'status': 'later'},
          {
            'eventId': eventIdFor(3),
            'status': 'rejected',
            'reason': 'unknown_device',
          },
          {'eventId': 'not-in-batch', 'status': 'accepted'},
          'garbage',
        ],
      }, events([1, 2, 3, 4]));
      expect(out.stored, {eventIdFor(1)});
      expect(out.retryable, {eventIdFor(2)});
      expect(unknown, {eventIdFor(3)});
      // eventIdFor(4) is missing from the reply: the worker retries it.
      expect(out.rejected, isEmpty);
    },
  );

  test('malformed reply is a server error', () async {
    expect(
      () => SupabaseRemoteResultApi.parseIngestReply({
        'accepted': 1,
      }, events([1])),
      throwsA(
        isA<RemoteUploadException>().having(
          (e) => e.category,
          'category',
          UploadErrorCategory.server,
        ),
      ),
    );
  });

  test('nobody signed in: auth, nothing sent', () async {
    tokens.token = null;
    expect(await failure(remote.upload(events([1]))), UploadErrorCategory.auth);
    expect(rpc.calls, isEmpty);
  });

  test('expired token: refreshes once and retries', () async {
    tokens.token = 'expired';
    tokens.refreshTo = 'token-1';
    final out = await remote.upload(events([1]));
    expect(out.stored, {eventIdFor(1)});
    expect(tokens.refreshes, 1);
    expect(rpc.calls.map((c) => c.accessToken), [
      'expired',
      'token-1',
      'token-1',
    ]);
  });

  test(
    'expired token that cannot be refreshed: auth (wait for sign-in)',
    () async {
      tokens.token = 'expired';
      tokens.refreshTo = null;
      expect(
        await failure(remote.upload(events([1]))),
        UploadErrorCategory.auth,
      );
      expect(rpc.stored, isEmpty);
    },
  );

  test('HTTP failures map to categories', () async {
    for (final (status, category) in [
      (403, UploadErrorCategory.auth),
      (500, UploadErrorCategory.server),
      (503, UploadErrorCategory.server),
      (429, UploadErrorCategory.server),
      (404, UploadErrorCategory.unknown),
      (400, UploadErrorCategory.unknown),
    ]) {
      rpc.statusOverride = status;
      expect(
        await failure(remote.upload(events([1]))),
        category,
        reason: '$status',
      );
    }
  });

  test('no reply: offline and timeout', () async {
    rpc.failWith = RpcFailure.offline;
    expect(
      await failure(remote.upload(events([1]))),
      UploadErrorCategory.offline,
    );
    rpc.failWith = RpcFailure.timeout;
    expect(
      await failure(remote.upload(events([1]))),
      UploadErrorCategory.timeout,
    );
  });

  test(
    'unknown_device: registers again and resends those events once',
    () async {
      await remote.upload(events([1]));
      rpc.devices.clear(); // e.g. the row was removed on the server
      final out = await remote.upload(events([2, 3]));
      expect(out.stored, {eventIdFor(2), eventIdFor(3)});
      expect(rpc.registerCalls, 2);
      expect(rpc.ingestCalls, 3);
    },
  );

  test('revoked device: auth, no upload', () async {
    rpc.revokedDevices.add(deviceId);
    expect(await failure(remote.upload(events([1]))), UploadErrorCategory.auth);
    expect(rpc.ingestCalls, 0);
  });

  test('sessionChanged registers again on the next upload', () async {
    await remote.upload(events([1]));
    remote.sessionChanged();
    expect(remote.isRegistered, isFalse);
    await remote.upload(events([2]));
    expect(rpc.registerCalls, 2);
  });

  test('errors carry only a category (no payload, token or message)', () async {
    rpc.statusOverride = 500;
    try {
      await remote.upload(events([1]));
      fail('should throw');
    } on RemoteUploadException catch (e) {
      final text = e.toString();
      expect(text, 'RemoteUploadException(server)');
      expect(text, isNot(contains('token')));
      expect(text, isNot(contains(childA)));
    }
  });
}
