import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Who plays: a boy or a girl (BK-110, D66 C, D70). It picks how the app
/// speaks to the child: Arabic «يا بطل» / «يا بطلة» and the masculine or
/// feminine imperative; English does not change.
///
/// Asked on the choice screen A-GENDER each time Skill Building opens,
/// with the last choice marked (D70 "Every time, last marked"). Kept only
/// on this device until the child profile exists; later the value comes
/// from the profile set by the parent or specialist (D66 C). Never logged
/// (CLAUDE.md section 10).
enum ChildGender { boy, girl }

/// Where the last choice is kept on the device.
abstract class ChildGenderStore {
  /// The last choice on this device, or null if none yet.
  Future<ChildGender?> load();

  /// Keeps [gender] as the last choice.
  Future<void> save(ChildGender gender);

  /// Forgets the last choice (child switched or signed out, NFR-SEC-06,
  /// FR-ID-10).
  Future<void> clear();
}

/// Kept in memory only (tests; the default when the app gets no store).
class MemoryChildGenderStore implements ChildGenderStore {
  MemoryChildGenderStore([this._value]);

  ChildGender? _value;

  @override
  Future<ChildGender?> load() async => _value;

  @override
  Future<void> save(ChildGender gender) async => _value = gender;

  @override
  Future<void> clear() async => _value = null;
}

/// Kept in the app's preferences on the device (`shared_preferences`):
/// one word, "boy" or "girl", under [key]. Nothing leaves the device.
class DeviceChildGenderStore implements ChildGenderStore {
  DeviceChildGenderStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  /// Preference key.
  static const String key = 'benaa.child_gender';

  @override
  Future<ChildGender?> load() async {
    try {
      final name = await _preferences.getString(key);
      for (final gender in ChildGender.values) {
        if (gender.name == name) return gender;
      }
    } on Object {
      // No stored value can be read: nothing is marked.
    }
    return null;
  }

  @override
  Future<void> save(ChildGender gender) async {
    try {
      await _preferences.setString(key, gender.name);
    } on Object {
      // The choice still holds for this session.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _preferences.remove(key);
    } on Object {
      // Nothing stored or nothing readable: nothing to forget.
    }
  }
}

/// The store of the app; in memory unless [BenaaApp] gets one (the real
/// app passes [DeviceChildGenderStore]).
final childGenderStoreProvider = Provider<ChildGenderStore>(
  (ref) => MemoryChildGenderStore(),
);

/// The current choice: null until the child chose or the stored value is
/// read.
final childGenderProvider =
    NotifierProvider<ChildGenderController, ChildGender?>(
      ChildGenderController.new,
    );

class ChildGenderController extends Notifier<ChildGender?> {
  bool _chosen = false;

  @override
  ChildGender? build() {
    final store = ref.read(childGenderStoreProvider);
    store.load().then((stored) {
      // A choice made meanwhile wins over the stored one.
      if (!_chosen && ref.mounted) state = stored;
    });
    return null;
  }

  /// The child chose [gender]: kept for the session and on the device.
  void choose(ChildGender gender) {
    _chosen = true;
    state = gender;
    ref.read(childGenderStoreProvider).save(gender);
  }
}
