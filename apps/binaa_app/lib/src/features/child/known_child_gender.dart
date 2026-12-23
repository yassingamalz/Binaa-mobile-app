/// Boy or girl of a child the parent opens (D66, BK-147): the question
/// "who plays?" is asked once per child, then the app knows.
///
/// From the account when it says it, else from the encrypted cache of this
/// device, written by the first answer of the choice screen or by the
/// parent on the child's settings page. Nothing leaves the device and the
/// sign-out purge removes it (FR-ID-10). Never logged.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../choice/child_gender.dart';
import '../auth/session.dart';
import '../parent/parent_providers.dart';
import 'child_data.dart';
import 'child_device_store.dart';

final knownChildGenderStoreProvider = Provider<ChildDeviceStore<ChildGender>>(
  (ref) => ChildDeviceStore(
    ref.watch(optionalCacheProvider),
    prefix: 'child_gender',
    fromJson: (json) => ChildGender.values.byName(json! as String),
    toJson: (gender) => gender.name,
  ),
);

final _accountGenderProvider = Provider.family<ChildGender?, String>((
  ref,
  childRef,
) {
  for (final c in ref.watch(parentChildrenProvider)) {
    if (c.childRef == childRef) return c.gender;
  }
  return null;
});

/// The same for a picture: what the account says while the device cache is
/// still being read, so the picture does not jump.
final childGenderNowProvider = Provider.family<ChildGender?, String>((
  ref,
  childRef,
) {
  final known = ref.watch(childGenderOfProvider(childRef));
  return known.value ?? ref.watch(_accountGenderProvider(childRef));
});

/// Boy or girl of one child, null while nobody said it.
final childGenderOfProvider =
    AsyncNotifierProvider.family<KnownChildGender, ChildGender?, String>(
      KnownChildGender.new,
    );

class KnownChildGender extends AsyncNotifier<ChildGender?> {
  KnownChildGender(this.childRef);

  final String childRef;

  @override
  Future<ChildGender?> build() async {
    final kept = await ref.watch(knownChildGenderStoreProvider).load(childRef);
    if (kept != null) return kept;
    return ref.watch(_accountGenderProvider(childRef));
  }

  /// The parent or the first answer says it: also the games follow, when
  /// this child is playing.
  void remember(ChildGender gender) {
    unawaited(ref.read(knownChildGenderStoreProvider).save(childRef, gender));
    state = AsyncData(gender);
    if (ref.read(sessionProvider).activeChild != null &&
        ref.read(currentChildProvider).childRef == childRef) {
      ref.read(childGenderProvider.notifier).choose(gender);
    }
  }
}
