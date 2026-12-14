import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Thrown when stored data cannot be decrypted: wrong key, corrupted or
/// tampered file. The message never contains stored content.
final class StoreCorruptedException implements Exception {
  /// Creates the exception.
  const StoreCorruptedException(this.message);

  /// What failed (no stored content).
  final String message;

  @override
  String toString() => 'StoreCorruptedException: $message';
}

/// Encryption hook of the local store (NFR-OFF-02, NFR-SEC: data at rest).
///
/// [associatedData] binds a ciphertext to its place in the store (e.g. the
/// collection name), so files cannot be swapped without detection.
abstract interface class StoreCipher {
  /// Encrypts [plain].
  Future<Uint8List> encrypt(Uint8List plain, {required String associatedData});

  /// Decrypts [sealed]. Throws [StoreCorruptedException] if it fails.
  Future<Uint8List> decrypt(Uint8List sealed, {required String associatedData});
}

/// AES-256-GCM cipher (package `cryptography`, pure Dart; works in
/// `flutter test` on Linux without native libraries).
///
/// File format: `BNA1` magic, 12-byte nonce, ciphertext, 16-byte MAC.
///
/// The 32-byte key is created once per install with [generateKey] and kept
/// by the app in the platform's secure storage (Keychain / Android Keystore)
/// [Suggestion]; it is never stored next to the data and never logged.
final class AesGcmStoreCipher implements StoreCipher {
  /// Creates a cipher from a 32-byte key.
  AesGcmStoreCipher(List<int> key)
    : _key = SecretKey(List<int>.unmodifiable(key)) {
    if (key.length != 32) {
      throw ArgumentError.value(key.length, 'key', 'must be 32 bytes');
    }
  }

  /// A new random 32-byte key.
  static Uint8List generateKey([Random? random]) {
    final r = random ?? Random.secure();
    return Uint8List.fromList(List<int>.generate(32, (_) => r.nextInt(256)));
  }

  static final List<int> _magic = ascii.encode('BNA1');
  static const int _nonceLength = 12;
  static const int _macLength = 16;

  final SecretKey _key;
  final AesGcm _algorithm = AesGcm.with256bits();

  @override
  Future<Uint8List> encrypt(
    Uint8List plain, {
    required String associatedData,
  }) async {
    final box = await _algorithm.encrypt(
      plain,
      secretKey: _key,
      aad: utf8.encode(associatedData),
    );
    return Uint8List.fromList([
      ..._magic,
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  @override
  Future<Uint8List> decrypt(
    Uint8List sealed, {
    required String associatedData,
  }) async {
    final header = _magic.length + _nonceLength;
    if (sealed.length < header + _macLength) {
      throw const StoreCorruptedException('file too short');
    }
    for (var i = 0; i < _magic.length; i++) {
      if (sealed[i] != _magic[i]) {
        throw const StoreCorruptedException('unknown file format');
      }
    }
    final box = SecretBox(
      sealed.sublist(header, sealed.length - _macLength),
      nonce: sealed.sublist(_magic.length, header),
      mac: Mac(sealed.sublist(sealed.length - _macLength)),
    );
    try {
      final plain = await _algorithm.decrypt(
        box,
        secretKey: _key,
        aad: utf8.encode(associatedData),
      );
      return Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw const StoreCorruptedException(
        'authentication failed (wrong key or modified file)',
      );
    }
  }
}
