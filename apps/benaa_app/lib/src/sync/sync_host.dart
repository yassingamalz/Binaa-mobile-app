import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'sync_providers.dart';

/// Opens the store and starts the sync worker when the app starts
/// (BK-110, docs/12 §9: sync on app start).
///
/// Shows only [child]: no sync state, error or progress is drawn here, so
/// child mode never sees sync information (FR-CM-18). Adult screens read
/// `syncStatusProvider` themselves.
class SyncHost extends ConsumerWidget {
  /// Creates the host.
  const SyncHost({super.key, required this.child});

  /// The app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the services alive; failures are logged by the provider and
    // never shown.
    ref.listen(syncServicesProvider, (_, _) {});
    return child;
  }
}
