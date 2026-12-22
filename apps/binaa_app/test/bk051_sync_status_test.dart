// BK-050 (remote wiring) and BK-051 (sync status card) in the app.
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/data/sync.dart';
import 'package:binaa_app/src/data/sync_status_card.dart';
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_data/testing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/state_host.dart';

const _ar = Locale('ar');
const _en = Locale('en');

Future<void> _pumpView(
  WidgetTester tester,
  SyncStatus status, {
  Locale locale = _en,
  Future<Object?> Function()? onSyncNow,
  bool showRejected = false,
}) => tester.pumpWidget(
  stateHost(
    locale: locale,
    child: SyncStatusView(
      status: status,
      onSyncNow: onSyncNow,
      showRejected: showRejected,
    ),
  ),
);

/// A fictional event (no child data, CLAUDE.md section 2).
ResultEvent _event(int n) => ResultEvent(
  eventId: 'aaaaaaaa-aaaa-4aaa-8aaa-${n.toString().padLeft(12, '0')}',
  eventType: ResultEventType.activityEnded,
  childRef: '11111111-1111-4111-8111-111111111111',
  sessionId: '33333333-3333-4333-8333-333333333333',
  activityId: ActivityId('ACT-ODD_SHAPE-0001'),
  activityVersion: 1,
  engineId: EngineId('ENG.ODD_ONE_OUT'),
  skillIds: TargetSkills(primary: SkillId('VIS.DSC')),
  context: PlayContext.home,
  isFreePractice: true,
  deviceTime: DateTime.utc(2026, 12, 19, 10),
  deviceTzOffsetMin: 120,
  appVersion: '0.1.0',
  payload: const {'completed': true},
);

void main() {
  group('SyncStatusView', () {
    testWidgets('all sent: calm "reached the center" with last time', (
      tester,
    ) async {
      await _pumpView(
        tester,
        SyncStatus(lastSentAt: DateTime.utc(2026, 12, 19, 9, 30)),
      );
      expect(find.text('All results have reached the center'), findsOneWidget);
      expect(find.byKey(const Key('syncLastSent')), findsOneWidget);
      expect(find.byKey(const Key('syncNowButton')), findsNothing);
    });

    testWidgets('pending offline: saved on this device, will be sent', (
      tester,
    ) async {
      var taps = 0;
      await _pumpView(
        tester,
        const SyncStatus(phase: SyncPhase.waitingForNetwork, pending: 3),
        onSyncNow: () async => taps++,
      );
      expect(find.text('3 results are saved on this device'), findsOneWidget);
      expect(find.byKey(const Key('syncHint')), findsOneWidget);
      expect(find.text('Nothing has been sent yet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('syncNowButton')));
      expect(taps, 1);
    });

    testWidgets('waiting for sign-in says so, without alarm', (tester) async {
      await _pumpView(
        tester,
        const SyncStatus(phase: SyncPhase.waitingForSignIn, pending: 1),
      );
      expect(find.text('1 result is saved on this device'), findsOneWidget);
      expect(
        find.text('They will be sent after you sign in again.'),
        findsOneWidget,
      );
    });

    testWidgets('no backend: kept safely on this device, no button', (
      tester,
    ) async {
      await _pumpView(
        tester,
        const SyncStatus(phase: SyncPhase.localOnly, pending: 2),
        onSyncNow: () async => null,
      );
      expect(find.text('2 results are saved on this device'), findsOneWidget);
      expect(find.byKey(const Key('syncNowButton')), findsNothing);
    });

    testWidgets('rejected results only for staff', (tester) async {
      const s = SyncStatus(rejected: 1, lastSentAt: null);
      await _pumpView(tester, s);
      expect(find.byKey(const Key('syncRejected')), findsNothing);
      await _pumpView(tester, s, showRejected: true);
      expect(find.byKey(const Key('syncRejected')), findsOneWidget);
    });

    testWidgets('Arabic: every state renders right to left with text', (
      tester,
    ) async {
      for (final s in [
        const SyncStatus(phase: SyncPhase.localOnly),
        const SyncStatus(phase: SyncPhase.localOnly, pending: 1),
        SyncStatus(lastSentAt: DateTime.utc(2026, 12, 19)),
        const SyncStatus(phase: SyncPhase.syncing, pending: 2),
        const SyncStatus(phase: SyncPhase.waitingForNetwork, pending: 11),
        const SyncStatus(phase: SyncPhase.waitingForSignIn, pending: 5),
        const SyncStatus(phase: SyncPhase.retrying, pending: 3, rejected: 2),
      ]) {
        await _pumpView(
          tester,
          s,
          locale: _ar,
          showRejected: true,
          onSyncNow: () async => null,
        );
        expect(tester.takeException(), isNull);
        final headline = tester.widget<Text>(
          find.byKey(const Key('syncHeadline')),
        );
        expect(headline.data, isNotEmpty);
        expect(
          Directionality.of(
            tester.element(find.byKey(const Key('syncHeadline'))),
          ),
          TextDirection.rtl,
        );
      }
    });
  });

  group('providers', () {
    test('no backend configured: no transport, no remote, local only', () {
      final db = inMemoryDatabase();
      addTearDown(db.close);
      final c = ProviderContainer(
        overrides: [outboxProvider.overrideWithValue(Outbox(db))],
      );
      addTearDown(c.dispose);
      expect(c.read(rpcTransportProvider), isNull);
      expect(c.read(remoteResultApiProvider), isNull);
      expect(c.read(syncServiceProvider).canSync, isFalse);
    });

    test('backend configured but nobody signed in: no remote yet', () {
      final c = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig(
              flavor: BinaaFlavor.dev,
              features: FeatureFlags.defaultsFor(BinaaFlavor.dev),
              backendUrl: 'https://example.invalid',
              backendAnonKey: 'fictional-anon-key',
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(rpcTransportProvider), isA<HttpRpcTransport>());
      expect(c.read(remoteResultApiProvider), isNull);
    });
  });

  testWidgets('card: live status from the outbox; "send now" uploads', (
    tester,
  ) async {
    final db = inMemoryDatabase();
    final outbox = Outbox(db);
    final rpc = FakeIngestRpc();
    final remote = SupabaseRemoteResultApi(
      transport: rpc,
      tokens: FakeSessionTokens(),
      device: DeviceIdentity(MemoryKeyStore()),
      description: const DeviceDescription(
        platform: 'android',
        appVersion: '0.1.0',
      ),
    );
    final service = SyncService(outbox: outbox, remote: remote);
    await tester.runAsync(() async {
      rpc.failWith = RpcFailure.offline;
      await outbox.enqueue(_event(1));
      await outbox.enqueue(_event(2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [syncServiceProvider.overrideWithValue(service)],
        child: stateHost(locale: _en, child: const SyncStatusCard()),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.text('2 results are saved on this device'), findsOneWidget);
    expect(service.current.phase, SyncPhase.waitingForNetwork);

    rpc.failWith = null;
    await tester.tap(find.byKey(const Key('syncNowButton')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(rpc.stored, hasLength(2));
    expect(find.text('All results have reached the center'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await service.dispose();
      await db.close();
    });
  });

  for (final (status, line) in [
    (const SyncStatus(phase: SyncPhase.localOnly), true),
    (const SyncStatus(phase: SyncPhase.localOnly, pending: 2), true),
    (const SyncStatus(), true),
    (const SyncStatus(phase: SyncPhase.syncing, pending: 2), true),
    (const SyncStatus(phase: SyncPhase.waitingForNetwork), true),
    (const SyncStatus(phase: SyncPhase.waitingForNetwork, pending: 2), false),
    (const SyncStatus(phase: SyncPhase.waitingForSignIn, pending: 2), false),
    (const SyncStatus(phase: SyncPhase.retrying, pending: 2), false),
  ]) {
    testWidgets('quiet card (P01, UX U15): ${status.phase.name}, '
        '${status.pending} waiting is ${line ? 'one line' : 'the card'}', (
      tester,
    ) async {
      final db = inMemoryDatabase();
      final service = SyncService(outbox: Outbox(db), remote: null);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncServiceProvider.overrideWithValue(service),
            syncStatusProvider.overrideWith((ref) => Stream.value(status)),
          ],
          child: stateHost(
            locale: _en,
            child: const SyncStatusCard(quiet: true),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const Key('syncStatusLine')),
        line ? findsOneWidget : findsNothing,
      );
      expect(
        find.byKey(const Key('syncStatusCard')),
        line ? findsNothing : findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await service.dispose();
        await db.close();
      });
    });
  }

  group('where the card is shown (FR-SY-04)', () {
    const status = SyncStatus(
      phase: SyncPhase.waitingForSignIn,
      pending: 2,
      rejected: 1,
    );
    final phone = testDevices.firstWhere((d) => d.id == 'iphone');

    testWidgets('S01: pending and refused results for the specialist', (
      tester,
    ) async {
      setDevice(tester, phone, Orientation.portrait);
      final h = IdentityHarness(syncStatus: status);
      h.repository.presetPin('u-specialist-1', '5937');
      await pumpIdentityApp(tester, harness: h);
      await signInAs(tester, 'specialist@example.test');
      expect(find.byKey(const Key('syncStatusCard')), findsNothing);
      await typeDigits(tester, '5937');
      await tester.tap(find.byKey(const Key('keypad_ok')).last);
      await settle(tester);
      expect(find.byKey(const Key('syncStatusCard')), findsOneWidget);
      expect(find.byKey(const Key('syncRejected')), findsOneWidget);
    });

    testWidgets('A06: a guardian sees the status, not the refused results', (
      tester,
    ) async {
      setDevice(tester, phone, Orientation.portrait);
      final h = await pumpIdentityApp(
        tester,
        harness: IdentityHarness(syncStatus: status),
      );
      await signInAs(tester, 'guardian@example.test');
      GoRouterLocation.router(tester.element(find.byType(Navigator).first))
          .go('/settings');
      await settle(tester);
      expect(h.syncStatus.pending, 2);
      await tester.scrollUntilVisible(
        find.byKey(const Key('syncStatusCard')),
        200,
      );
      expect(find.byKey(const Key('syncStatusCard')), findsOneWidget);
      expect(find.byKey(const Key('syncRejected')), findsNothing);
    });
  });
}
