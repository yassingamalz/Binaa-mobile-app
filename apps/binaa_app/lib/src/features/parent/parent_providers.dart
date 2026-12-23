/// Providers of the parent area (BK-075 – BK-077): the repository of this
/// build, the guardian's children, the child shown and its week.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/config/app_config.dart';
import '../../app/providers.dart';
import '../../data/local_results.dart' show clockProvider;
import '../../data/sync.dart';
import '../auth/auth_models.dart';
import '../auth/fake_auth_repository.dart';
import '../auth/session.dart';
import 'fake_parent_repository.dart';
import 'parent_models.dart';
import 'parent_repository.dart';

/// The device copy of the last overviews. Encrypted storage with a real
/// backend; memory otherwise. Emptied at sign-out (settings/device_data.dart)
/// and when the signed-in account changes (FR-ID-10).
final parentCacheStoreProvider = Provider<ParentCacheStore>((ref) {
  final config = ref.watch(appConfigProvider);
  final ParentCacheStore store = config.authMode == BinaaAuthMode.supabase
      ? SecureParentCacheStore(const FlutterSecureStorage())
      : MemoryParentCacheStore();
  ref.listen(sessionProvider.select((s) => s.account?.userId), (
    previous,
    next,
  ) {
    if (previous != null && previous != next) store.clear();
  });
  return store;
});

/// The parent data of this build: the backend RPCs when a backend and a
/// signed-in session exist **[Assumption – pending D7]**, else FICTIONAL
/// data.
final parentRepositoryProvider = Provider<ParentRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final transport = ref.watch(rpcTransportProvider);
  final tokens = ref.watch(sessionTokensProvider);
  final clock = ref.watch(clockProvider);
  if (config.authMode == BinaaAuthMode.supabase &&
      transport != null &&
      tokens != null) {
    return CachedParentRepository(
      SupabaseParentRepository(
        transport: transport,
        tokens: tokens,
        now: clock,
      ),
      ref.watch(parentCacheStoreProvider),
    );
  }
  return CachedParentRepository(
    FakeParentRepository(now: clock),
    ref.watch(parentCacheStoreProvider),
  );
});

/// The guardian's children: from the account with accounts (D22), else the
/// FICTIONAL children of the demo guardian.
final parentChildrenProvider = Provider<List<LinkedChild>>((ref) {
  if (ref.watch(appConfigProvider).authMode.requiresSignIn) {
    return ref.watch(
      sessionProvider.select(
        (s) => s.account?.guardianChildren ?? const <LinkedChild>[],
      ),
    );
  }
  // The demo build has no consent step: its children carry no consent
  // state.
  return [
    for (final c
        in FakeAuthRepository.demoAccounts()
            .firstWhere((a) => a.roles.contains(AdultRole.guardian))
            .guardianChildren)
      LinkedChild(
        childRef: c.childRef,
        displayName: c.displayName,
        gender: c.gender,
      ),
  ];
});

/// The child chosen in the switcher (null = the first).
final selectedParentChildRefProvider =
    NotifierProvider<SelectedParentChild, String?>(SelectedParentChild.new);

class SelectedParentChild extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String childRef) => state = childRef;
}

/// The child the parent area shows, or null when none is linked.
final parentChildProvider = Provider<LinkedChild?>((ref) {
  final children = ref.watch(parentChildrenProvider);
  if (children.isEmpty) return null;
  final selected = ref.watch(selectedParentChildRefProvider);
  return children.firstWhere(
    (c) => c.childRef == selected,
    orElse: () => children.first,
  );
});

/// How many past weeks P03 goes back (BK-128) [Suggestion].
const int parentWeeksBack = 8;

/// The week [weeksBack] weeks ago of [childRef] (0 = this week): done and
/// not done only, the same read as this week's.
final parentWeekProvider = FutureProvider.autoDispose
    .family<ParentOverview, ({String childRef, int weeksBack})>((ref, week) {
      if (week.weeksBack == 0) {
        return ref.watch(parentOverviewProvider(week.childRef).future);
      }
      final now = ref.watch(clockProvider)();
      final day = DateTime(now.year, now.month, now.day - 7 * week.weeksBack);
      return ref
          .watch(parentRepositoryProvider)
          .overview(week.childRef, from: weekStart(day), to: weekEnd(day));
    }, retry: (_, _) => null);

/// This week (Saturday – Friday) of [childRef].
final parentOverviewProvider = FutureProvider.autoDispose
    .family<ParentOverview, String>(
      (ref, childRef) {
        final now = ref.watch(clockProvider)();
        return ref
            .watch(parentRepositoryProvider)
            .overview(childRef, from: weekStart(now), to: weekEnd(now));
      },
      // No automatic retry: the page shows the calm error with "try
      // again" (or the copy on this phone) at once.
      retry: (_, _) => null,
    );
