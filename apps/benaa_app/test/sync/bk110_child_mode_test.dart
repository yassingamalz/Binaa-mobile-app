// BK-110 / FR-CM-18: child mode never shows sync information or errors,
// even while every sync call fails. Fictional test data only.
import 'dart:io';

import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/app/logging/benaa_logger.dart';
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/demo/demo_child_profile.dart';
import 'package:benaa_app/src/sync/store_key_vault.dart';
import 'package:benaa_app/src/sync/sync_host.dart';
import 'package:benaa_app/src/sync/sync_providers.dart';
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/devices.dart';
import '../helpers/pump_app.dart';
import 'sync_test_support.dart';

void main() {
  testWidgets('child home shows no sync state or error while sync fails', (
    tester,
  ) async {
    setDevice(tester, testDevices[3], Orientation.landscape);
    final temp = await tester.runAsync(
      () => Directory.systemTemp.createTemp('bk110_child_'),
    );
    addTearDown(() => temp!.deleteSync(recursive: true));
    final logs = RecordingLogSink();
    final remote = FakeRemoteApi()..failing = true;

    final overrides = [
      ...syncOverrides(
        folder: Directory('${temp!.path}/store'),
        vault: InMemoryStoreKeyVault(),
        logger: BenaaLogger(sinks: [logs]),
        foreground: FakeForegroundSource(),
        connectivity: FakeConnectivitySource(),
        remote: remote,
        adultId: fakeAdultId,
      ),
      initialLocationProvider.overrideWithValue(
        AppRoute.childHome.location(childRef: demoChildProfile.childRef),
      ),
    ];

    List<String> texts() => [
      for (final t in tester.widgetList<Text>(find.byType(Text)))
        t.data ?? t.textSpan?.toPlainText() ?? '',
    ];

    // Reference: the same screen without any sync wiring.
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const BenaaRouterApp()),
    );
    await settle(tester);
    final withoutSync = texts();

    // The store and worker are opened outside the fake-async zone (real
    // file I/O); every sync call fails.
    final container = ProviderContainer(overrides: overrides);
    await tester.runAsync(() async {
      final services = await container.read(syncServicesProvider.future);
      await services.worker.whenIdle();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: const ValueKey('withSync'),
        container: container,
        child: const SyncHost(child: BenaaRouterApp()),
      ),
    );
    await settle(tester);
    await tester.runAsync(() async {
      final services = await container.read(syncServicesProvider.future);
      await container
          .read(resultSinkProvider)
          .write(fakeEvent(type: ResultEventType.activityEnded));
      await services.worker.whenIdle();
    });
    await settle(tester);

    // The sync really failed …
    expect(logs.records.map((r) => r.event), contains('sync_failed_server'));
    // … and the child sees exactly the same screen, with no message.
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(texts(), withoutSync);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MaterialBanner), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      final services = await container.read(syncServicesProvider.future);
      await services.dispose();
      container.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 1)));
}
