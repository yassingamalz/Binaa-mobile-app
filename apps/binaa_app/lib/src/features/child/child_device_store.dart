import 'dart:convert';

import 'package:binaa_data/binaa_data.dart';

/// One small value per child, kept only on this device: in the encrypted
/// cache under `<prefix>:<childRef>`, so the sign-out purge removes it with
/// the rest of the child's data (FR-ID-10). When the device cannot store,
/// the value stays in memory for the session.
class ChildDeviceStore<T extends Object> {
  ChildDeviceStore(
    this._cache, {
    required this.prefix,
    required this.fromJson,
    required this.toJson,
  });

  final LocalCache? _cache;
  final String prefix;
  final T Function(Object? json) fromJson;
  final Object? Function(T value) toJson;
  final Map<String, T> _memory = {};

  String keyOf(String childRef) => '$prefix:$childRef';

  Future<T?> load(String childRef) async {
    final kept = _memory[childRef];
    if (kept != null) return kept;
    try {
      final text = await _cache?.read(keyOf(childRef));
      if (text == null) return null;
      return _memory[childRef] ??= fromJson(jsonDecode(text));
    } on Object {
      return null;
    }
  }

  Future<void> save(String childRef, T value) async {
    _memory[childRef] = value;
    try {
      await _cache?.write(keyOf(childRef), jsonEncode(toJson(value)));
    } on Object {
      // Not stored on this device: kept for the session only.
    }
  }
}
