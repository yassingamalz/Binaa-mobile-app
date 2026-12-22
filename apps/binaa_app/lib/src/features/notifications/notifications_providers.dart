/// Providers of A08 (BK-087).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../app/providers.dart';
import '../../data/local_results.dart' show clockProvider;
import '../../data/sync.dart';
import 'notification_models.dart';
import 'notifications_repository.dart';
import 'push_delivery.dart';

/// The backend RPCs when a backend and a signed-in session exist
/// **[Assumption – pending D7]**, else FICTIONAL notifications.
final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  final config = ref.watch(appConfigProvider);
  final transport = ref.watch(rpcTransportProvider);
  final tokens = ref.watch(sessionTokensProvider);
  if (config.authMode == BinaaAuthMode.supabase &&
      transport != null &&
      tokens != null) {
    return SupabaseNotificationsRepository(
      transport: transport,
      tokens: tokens,
    );
  }
  return FakeNotificationsRepository(now: ref.watch(clockProvider));
});

/// Phone alerts: none until D30/D7 are decided **[pending D30/D7]**.
final pushDeliveryProvider = Provider<PushDelivery>(
  (ref) => const NoopPushDelivery(),
);

/// The guardian's notifications (A08 list, P01 badge).
final guardianNotificationsProvider =
    FutureProvider.autoDispose<List<GuardianNotification>>(
      (ref) => ref.watch(notificationsRepositoryProvider).list(),
      retry: (_, _) => null,
    );

/// The guardian's choices.
final notificationPrefsProvider = FutureProvider.autoDispose<NotificationPrefs>(
  (ref) => ref.watch(notificationsRepositoryProvider).prefs(),
  retry: (_, _) => null,
);
