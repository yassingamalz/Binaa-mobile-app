import 'dart:convert';
import 'dart:typed_data';

import 'package:benaa_data/benaa_data.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the 32-byte key of the encrypted local store (BK-110,
/// docs/12-architecture.md §7.3: "Device DB encryption key … stored in
/// Keychain / Keystore"). Tests use [InMemoryStoreKeyVault].
///
/// The key is never logged and never stored next to the data.
abstract interface class StoreKeyVault {
  /// The stored key, or null when none exists yet (first run, or the key
  /// was lost: reinstall, restore to a new device).
  Future<Uint8List?> read();

  /// Stores [key], replacing any earlier key.
  Future<void> write(Uint8List key);
}

/// The store key, and whether it was created just now.
typedef StoreKey = ({Uint8List key, bool created});

/// Reads the key from [vault], or creates and stores a new one
/// (`AesGcmStoreCipher.generateKey`). A stored value that is not a valid
/// 32-byte key counts as lost and is replaced **[Assumption – pending
/// D64]**.
Future<StoreKey> loadOrCreateStoreKey(StoreKeyVault vault) async {
  final existing = await vault.read();
  if (existing != null && existing.length == 32) {
    return (key: existing, created: false);
  }
  final key = AesGcmStoreCipher.generateKey();
  await vault.write(key);
  return (key: key, created: true);
}

/// [StoreKeyVault] on `flutter_secure_storage`: iOS Keychain and Android
/// Keystore-backed storage **[Assumption – pending D64]**.
///
/// iOS: `first_unlock_this_device`, so the key never moves to another
/// device through a backup (the data it opens stays on this device; D64
/// decides what the adult sees when the key is lost).
class SecureStorageKeyVault implements StoreKeyVault {
  /// Creates the vault. [storage] is replaceable for tests.
  SecureStorageKeyVault({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  /// Name of the entry (not secret).
  static const String entryName = 'benaa.store_key.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<Uint8List?> read() async {
    final value = await _storage.read(key: entryName);
    if (value == null) return null;
    try {
      return base64Decode(value);
    } on FormatException {
      return null; // unreadable: treated as lost
    }
  }

  @override
  Future<void> write(Uint8List key) =>
      _storage.write(key: entryName, value: base64Encode(key));
}

/// [StoreKeyVault] in memory (tests, previews).
class InMemoryStoreKeyVault implements StoreKeyVault {
  /// Creates the vault, optionally with a [key] already stored.
  InMemoryStoreKeyVault([this.key]);

  /// The stored key.
  Uint8List? key;

  /// Number of [write] calls.
  int writes = 0;

  @override
  Future<Uint8List?> read() async => key;

  @override
  Future<void> write(Uint8List key) async {
    this.key = Uint8List.fromList(key);
    writes++;
  }
}
