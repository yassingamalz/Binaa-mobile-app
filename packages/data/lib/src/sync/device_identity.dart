import 'dart:math';

import '../db/opener.dart' show KeyStore;

/// The random UUID of this installation (docs/11 §6.7 `devices.id`), made
/// once on the device and kept in the platform key store, so it survives
/// app restarts. It identifies the installation, not a person; sign-out
/// does not change it (the device row stays registered, D40).
class DeviceIdentity {
  DeviceIdentity(this._store, {Random? random})
    : _random = random ?? Random.secure();

  /// Name of the value in the [KeyStore].
  static const storageName = 'benaa_device_id_v1';

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  final KeyStore _store;
  final Random _random;
  Future<String>? _id;

  /// The device UUID; created and stored on first use.
  Future<String> id() => _id ??= _load().catchError((Object e) {
    _id = null; // allow a retry after a key-store failure
    throw e;
  });

  Future<String> _load() async {
    final stored = await _store.read(storageName);
    if (stored != null && _uuid.hasMatch(stored)) return stored;
    final fresh = newUuidV4(_random);
    await _store.write(storageName, fresh);
    return fresh;
  }

  /// A random UUID version 4.
  static String newUuidV4(Random random) {
    final b = List<int>.generate(16, (_) => random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }
}
