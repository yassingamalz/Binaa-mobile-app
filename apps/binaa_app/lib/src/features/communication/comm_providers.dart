/// Providers of P06 (BK-030).
library;

import 'package:binaa_data/binaa_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config/app_config.dart';
import '../../app/providers.dart';
import '../../data/local_results.dart' show clockProvider;
import '../../data/sync.dart';
import '../parent/parent_providers.dart' show parentCacheStoreProvider;
import 'comm_models.dart';
import 'comm_repository.dart';
import 'fake_comm_repository.dart';

/// The backend when one is configured and a session exists **[Assumption –
/// pending D7]**, else FICTIONAL content. Both keep the last content.
final commRepositoryProvider = Provider<CommRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final transport = ref.watch(rpcTransportProvider);
  final tokens = ref.watch(sessionTokensProvider);
  final store = ref.watch(parentCacheStoreProvider);
  if (config.authMode == BinaaAuthMode.supabase &&
      transport != null &&
      tokens != null) {
    final links = HttpStorageLinks(
      baseUrl: Uri.parse(config.backendUrl.trim()),
      anonKey: config.backendAnonKey.trim(),
    );
    ref.onDispose(links.close);
    return CachedCommRepository(
      SupabaseCommRepository(
        transport: transport,
        links: links,
        tokens: tokens,
      ),
      store,
    );
  }
  return CachedCommRepository(
    FakeCommRepository(now: ref.watch(clockProvider)),
    store,
  );
});

/// Everything of one child.
final commOverviewProvider = FutureProvider.autoDispose
    .family<CommOverview, String>(
      (ref, childRef) => ref.watch(commRepositoryProvider).overview(childRef),
      retry: (_, _) => null,
    );

/// Opens a file in the browser or viewer of the phone; false when nothing
/// could open it.
final commFileOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
