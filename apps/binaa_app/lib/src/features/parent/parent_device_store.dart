/// Small choices of the parent area kept on this device only (BK-135,
/// BK-136): favourite ideas and the reminder. Not data about the child;
/// nothing leaves the device and nothing is logged.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A text per key on the device.
abstract interface class ParentDeviceStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// In memory only (tests; the default when the app gets no store).
class MemoryParentDeviceStore implements ParentDeviceStore {
  MemoryParentDeviceStore([Map<String, String>? values])
    : values = values ?? {};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// In the app's preferences (`shared_preferences`).
class PreferencesParentDeviceStore implements ParentDeviceStore {
  PreferencesParentDeviceStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  static const String prefix = 'binaa.parent.';

  @override
  Future<String?> read(String key) async {
    try {
      return await _preferences.getString('$prefix$key');
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _preferences.setString('$prefix$key', value);
    } on Object {
      // The choice still holds for this session.
    }
  }
}

/// In memory unless the app gets one (bootstrap.dart).
final parentDeviceStoreProvider = Provider<ParentDeviceStore>(
  (ref) => MemoryParentDeviceStore(),
);

/// IDs of the favourite ideas (P07), kept on this device.
final favouriteIdeasProvider = NotifierProvider<FavouriteIdeas, Set<String>>(
  FavouriteIdeas.new,
);

class FavouriteIdeas extends Notifier<Set<String>> {
  static const String key = 'favourite_ideas';

  /// Changes made before the stored list was read.
  final Map<String, bool> _early = {};
  bool _read = false;

  @override
  Set<String> build() {
    unawaited(_load());
    return const {};
  }

  Future<void> _load() async {
    final stored = <String>{};
    try {
      final raw = await ref.read(parentDeviceStoreProvider).read(key);
      if (raw != null) {
        stored.addAll([for (final id in jsonDecode(raw) as List) '$id']);
      }
    } on Object {
      // Unreadable: starts empty.
    }
    if (!ref.mounted) return;
    _read = true;
    for (final e in _early.entries) {
      e.value ? stored.add(e.key) : stored.remove(e.key);
    }
    state = stored;
    if (_early.isNotEmpty) await _save();
  }

  Future<void> _save() => ref
      .read(parentDeviceStoreProvider)
      .write(key, jsonEncode(state.toList()..sort()));

  void toggle(String ideaId) {
    final keep = !state.contains(ideaId);
    state = keep ? {...state, ideaId} : ({...state}..remove(ideaId));
    if (_read) {
      unawaited(_save());
    } else {
      _early[ideaId] = keep;
    }
  }
}
