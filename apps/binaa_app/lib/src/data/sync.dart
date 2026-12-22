// Result sync in the app (BK-050 remote side, BK-051 status).
//
// The sync service sends the outbox to the backend RPC `ingest_events`
// when a backend is configured (BINAA_BACKEND_URL and
// BINAA_BACKEND_ANON_KEY, docs/12 §7) AND a signed-in session is
// available ([sessionTokensProvider], filled by sign-in, BK-040 – 044).
// Otherwise results stay on the device and the status says so
// [Assumption – pending D7].
import 'dart:async';

import 'package:binaa_data/binaa_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart' show appConfigProvider;
import '../play/activity_catalog.dart' show binaaAppVersion;
import 'local_results.dart';

/// The signed-in session for uploads. Null until sign-in exists: the
/// identity work (BK-040 – 044) overrides this with an adapter of its auth
/// client (access token + refresh). A new value rebuilds and restarts the
/// sync service; an adapter that stays the same object should call
/// `ref.read(syncServiceProvider).onSignedIn()` after each sign-in.
final sessionTokensProvider = Provider<SessionTokens?>((ref) => null);

/// How this installation describes itself to `register_device`.
final deviceDescriptionProvider = Provider<DeviceDescription>(
  (ref) => DeviceDescription(
    platform: switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      _ when kIsWeb => 'web',
      _ => 'android',
    },
    appVersion: binaaAppVersion,
  ),
);

/// The backend transport, or null when this build has no backend.
final rpcTransportProvider = Provider<RpcTransport?>((ref) {
  final config = ref.watch(appConfigProvider);
  final url = Uri.tryParse(config.backendUrl.trim());
  final key = config.backendAnonKey.trim();
  if (url == null || !url.hasScheme || url.host.isEmpty || key.isEmpty) {
    return null;
  }
  final transport = HttpRpcTransport(baseUrl: url, anonKey: key);
  ref.onDispose(transport.close);
  return transport;
});

/// The remote side of the outbox, or null (results stay on the device).
final remoteResultApiProvider = Provider<RemoteResultApi?>((ref) {
  final transport = ref.watch(rpcTransportProvider);
  final tokens = ref.watch(sessionTokensProvider);
  if (transport == null || tokens == null) return null;
  return SupabaseRemoteResultApi(
    transport: transport,
    tokens: tokens,
    device: DeviceIdentity(const SecureKeyStore(FlutterSecureStorage())),
    description: ref.watch(deviceDescriptionProvider),
  );
});

/// The sync service: triggers, status, sign-out purge.
///
/// For sign-out (BK-044, FR-ID-10): read `current.pending` to warn, offer
/// `syncNow()`, then call `purgeAll()` (on a shared center tablet,
/// `purgeAll(keepPending: true)`, D40).
final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    outbox: ref.watch(outboxProvider),
    remote: ref.watch(remoteResultApiProvider),
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

/// Sync status for families and staff (BK-051). Starting it also starts
/// the service (idempotent). Never shown in child mode (FR-CM-18).
final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final service = ref.watch(syncServiceProvider);
  unawaited(service.start().catchError((Object _) {}));
  return service.status;
});

/// Starts the sync at app start (when a backend is configured) and sends
/// again when the app returns to the foreground. Wraps the app; adds no
/// widget of its own.
class SyncHost extends ConsumerStatefulWidget {
  const SyncHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncHost> createState() => _SyncHostState();
}

class _SyncHostState extends ConsumerState<SyncHost> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Without a backend nothing is sent: do not even open the database.
    if (ref.read(rpcTransportProvider) == null) return;
    // Also starts a new service after a sign-in change rebuilt it.
    ref.listenManual<SyncService>(
      syncServiceProvider,
      (_, service) => unawaited(service.start().catchError((Object _) {})),
      fireImmediately: true,
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(
        ref
            .read(syncServiceProvider)
            .onAppForeground()
            .catchError((Object _) {}),
      ),
      onHide: () => ref.read(syncServiceProvider).onAppBackground(),
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
