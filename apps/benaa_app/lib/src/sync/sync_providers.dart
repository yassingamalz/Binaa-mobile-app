/// Riverpod providers of the result and sync wiring (BK-110,
/// docs/12-architecture.md §5.2, §6.4, §9).
///
/// The engine runner writes through [resultSinkProvider] into
/// `SyncWorker.record` (encrypted outbox); connectivity and the app
/// lifecycle feed `SyncWorker.attach`. Without a backend (dev flavor
/// without URL/key, tests) the remote is [OfflineRemoteApi] with an
/// always-offline connectivity signal: results are kept on the device and
/// nothing is sent or logged as a failure.
///
/// Child mode never reads [syncStatusProvider] (FR-CM-18); it is for adult
/// screens (P01, S01, A06).
library;

import 'dart:async';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import 'connectivity_source.dart';
import 'foreground_source.dart';
import 'offline_remote_api.dart';
import 'store_key_vault.dart';
import 'store_location.dart';
import 'sync_result_sink.dart';
import 'sync_services.dart';

/// App version sent with the device registration. Set at build time with
/// `--dart-define=BENAA_APP_VERSION=…`; defaults to the pubspec version.
const String benaaAppVersion = String.fromEnvironment(
  'BENAA_APP_VERSION',
  defaultValue: '0.1.0',
);

/// Keychain / Android Keystore holder of the store key **[Assumption –
/// pending D64]**. Tests override it with [InMemoryStoreKeyVault].
final storeKeyVaultProvider = Provider<StoreKeyVault>(
  (ref) => SecureStorageKeyVault(),
);

/// Folder of the encrypted store. Tests override it with a temp folder.
final storeLocationProvider = Provider<StoreLocation>(
  (ref) => const AppSupportStoreLocation(),
);

/// Backend calls, or null when this build has no backend.
///
/// Null for every build today: the `PostgrestGateway` adapter on the
/// Supabase client (needs the `supabase_flutter` dependency) is not part
/// of BK-110 **[Assumption – pending D1/D7 projects]**. When it exists,
/// this returns `SupabaseRemoteApi` if `AppConfig.hasBackend`. Tests
/// override it with a fake.
final syncRemoteApiProvider = Provider<RemoteApi?>((ref) => null);

/// Online / offline signal (connectivity_plus). Used only with a backend.
final connectivitySourceProvider = Provider<ConnectivitySource>(
  (ref) => ConnectivityPlusSource(),
);

/// Foreground / background signal of the app.
final foregroundSourceProvider = Provider<ForegroundSource>((ref) {
  final source = AppLifecycleForegroundSource();
  ref.onDispose(source.dispose);
  return source;
});

/// The signed-in adult (session owner) for the worker: null until sign-in
/// exists (D22, Phase 2), so the worker does not try to send.
final currentAdultUserIdProvider = Provider<String? Function()>(
  (ref) =>
      () => null,
);

/// Centre of the signed-in adult (`devices.center_id`); empty until
/// sign-in exists.
final currentCenterIdProvider = Provider<String>((ref) => '');

/// Where this device plays: home (family device) **[Assumption – a shared
/// centre tablet (D11) switches to `centerSession` after specialist
/// sign-in]**.
final playContextProvider = Provider<PlayContext>((ref) => PlayContext.home);

/// Platform name for `devices.platform` (`android`, `ios`, `ipados`,
/// `web`). iPads report `ios` until a device-class check exists
/// **[Suggestion]**.
String devicePlatformName() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => 'ios',
    _ => 'android',
  };
}

/// Opens the store and starts the sync worker once per app run.
///
/// Fails only if the device store cannot be opened at all; the error type
/// is logged and child mode is not affected (results wait in memory in
/// [SyncResultSink]).
final syncServicesProvider = FutureProvider<SyncServices>((ref) async {
  final logger = ref.watch(loggerProvider);
  final remote = ref.watch(syncRemoteApiProvider);
  final vault = ref.watch(storeKeyVaultProvider);
  final location = ref.watch(storeLocationProvider);
  final context = ref.watch(playContextProvider);
  final userId = ref.watch(currentAdultUserIdProvider);
  final centerId = ref.watch(currentCenterIdProvider);
  final connectivity = remote == null
      ? const OfflineConnectivitySource()
      : ref.watch(connectivitySourceProvider);
  final foreground = ref.watch(foregroundSourceProvider);

  SyncServices? opened;
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    final services = opened;
    if (services != null) unawaited(services.dispose());
  });

  final SyncServices services;
  try {
    services = await SyncServices.open(
      vault: vault,
      location: location,
      remote: remote ?? const OfflineRemoteApi(),
      context: context,
      currentUserId: userId,
      device: (deviceId) => DeviceRegistration(
        deviceId: deviceId,
        centerId: centerId,
        kind: context == PlayContext.home
            ? DeviceKind.home
            : DeviceKind.centerTablet,
        platform: devicePlatformName(),
        appVersion: benaaAppVersion,
      ),
      logger: logger,
    );
  } on Object catch (error, stackTrace) {
    logger.error(
      'sync',
      'store_open_failed',
      error: error,
      stackTrace: stackTrace,
    );
    rethrow;
  }
  opened = services;
  if (disposed) {
    await services.dispose();
    throw StateError('sync services disposed while opening');
  }
  services.worker.attach(
    connectivity: connectivity.watch(),
    foreground: foreground.watch(),
  );
  // Without a backend nothing is tried: no first run, and the offline
  // signal keeps foreground triggers from calling the remote.
  if (remote != null) unawaited(services.worker.start());
  logger.info('sync', 'started', {
    'action': remote == null ? 'offline' : 'online',
  });
  return services;
});

/// The app's [ResultSink]: give it to every `ActivityRunner` (via
/// [activityRunnerFactoryProvider]). Never throws into the play loop
/// (FR-CM-18).
final resultSinkProvider = Provider<SyncResultSink>((ref) {
  final record = ref
      .watch(syncServicesProvider.future)
      .then<RecordResult>((services) => services.worker.record);
  // Errors are logged by syncServicesProvider and handled per write.
  record.ignore();
  final sink = SyncResultSink(
    record: record,
    logger: ref.watch(loggerProvider),
  );
  // Events held after a failed write are written again in the foreground.
  final subscription = ref.watch(foregroundSourceProvider).watch().listen((
    inForeground,
  ) {
    if (inForeground && sink.heldCount > 0) unawaited(sink.retryHeld());
  });
  ref.onDispose(subscription.cancel);
  return sink;
});

/// Builds an [ActivityRunner] that writes to [resultSinkProvider].
typedef ActivityRunnerFactory = ActivityRunner Function({
  required EnginePreset preset,
  required ResolvedActivity activity,
  required PlaySession session,
});

/// Factory of activity runners wired to the app's result sink; child-mode
/// play screens (C04/C05) use it instead of creating a sink themselves.
final activityRunnerFactoryProvider = Provider<ActivityRunnerFactory>((ref) {
  final sink = ref.watch(resultSinkProvider);
  return ({required preset, required activity, required session}) =>
      ActivityRunner(
        preset: preset,
        activity: activity,
        session: session,
        sink: sink,
      );
});

/// Sync status for the "last synced" indicator on adult screens
/// (FR-SY-04). Never shown in child mode (FR-CM-18).
final syncStatusProvider = StreamProvider<SyncStatus>((ref) async* {
  final services = await ref.watch(syncServicesProvider.future);
  yield await services.worker.status();
  yield* services.worker.statusStream;
});
