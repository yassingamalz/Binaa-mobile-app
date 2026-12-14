import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Stores the database key in the platform's secure storage (Keychain on
/// iOS, Keystore-backed storage on Android). The app implements it, e.g.
/// with flutter_secure_storage; this package has no platform plugin.
///
/// Values are opaque strings; the key never leaves the device and is never
/// logged or sent to the server (NFR-SEC-08).
abstract interface class KeyStore {
  /// The stored value, or null if there is none.
  Future<String?> read(String name);

  /// Stores [value] under [name], replacing any earlier value.
  Future<void> write(String name, String value);
}

/// Returns the 256-bit database key, creating and storing it on first use.
class DatabaseKeyProvider {
  DatabaseKeyProvider(this._store, {Random? random})
    : _random = random ?? Random.secure();

  /// Name of the key in the [KeyStore].
  static const keyName = 'benaa.local_db.key.v1';

  final KeyStore _store;
  final Random _random;

  /// The key as 64 lower-case hex characters (32 random bytes).
  Future<String> obtainKey() async {
    final existing = await _store.read(keyName);
    if (existing != null) {
      if (!isValidKey(existing)) {
        // Never fall back to a new key silently: that would make the
        // existing (encrypted) outbox unreadable.
        throw const DatabaseKeyException('stored key has an invalid format');
      }
      return existing;
    }
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    final key = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _store.write(keyName, key);
    return key;
  }

  /// True for 64 hex characters.
  static bool isValidKey(String key) => _hexKey.hasMatch(key);

  static final RegExp _hexKey = RegExp(r'^[0-9a-f]{64}$');
}

/// The key is missing, malformed or does not open the database.
class DatabaseKeyException implements Exception {
  const DatabaseKeyException(this.message);

  /// Short reason; never contains the key.
  final String message;

  @override
  String toString() => 'DatabaseKeyException: $message';
}

/// The loaded SQLite library cannot encrypt (plain SQLite instead of
/// SQLCipher / SQLite3MultipleCiphers). Opening fails closed: child data is
/// never written to an unencrypted file (NFR-OFF-02, NFR-SEC-08).
class EncryptionUnavailableException implements Exception {
  const EncryptionUnavailableException();

  @override
  String toString() =>
      'EncryptionUnavailableException: the SQLite library has no cipher '
      '(configure hooks.user_defines.sqlite3.source, see packages/data/README.md)';
}

/// Opens the executor for a `LocalDatabase`.
///
/// Production: [EncryptedDatabaseOpener]. Tests: an in-memory
/// `NativeDatabase` passed to `LocalDatabase` directly.
abstract interface class DatabaseOpener {
  QueryExecutor open();
}

/// Opens [file] encrypted with the key from [keys] in a background isolate.
///
/// The key is applied with `PRAGMA key` as a raw 256-bit key
/// (`x'…'`, SQLCipher syntax, also understood by SQLite3MultipleCiphers),
/// before any other statement. Then the opener checks that the library
/// really is a cipher build (`cipher_version` or `cipher` pragma) and that
/// the key opens the file; otherwise it throws and nothing is written.
class EncryptedDatabaseOpener implements DatabaseOpener {
  /// Opens [file].
  EncryptedDatabaseOpener({
    required File file,
    required this.keys,
    this.inBackground = true,
  }) : _resolveFile = (() async => file);

  /// Resolves the file on first use, e.g. from path_provider's
  /// application support directory.
  EncryptedDatabaseOpener.lazy({
    required Future<File> Function() resolveFile,
    required DatabaseKeyProvider keys,
    bool inBackground = true,
  }) : this._(resolveFile, keys, inBackground);

  EncryptedDatabaseOpener._(this._resolveFile, this.keys, this.inBackground);

  final Future<File> Function() _resolveFile;
  final DatabaseKeyProvider keys;

  /// Runs SQLite in a background isolate (recommended for apps).
  final bool inBackground;

  @override
  QueryExecutor open() => LazyDatabase(() async {
    final key = await keys.obtainKey();
    final file = await _resolveFile();
    final setup = _setupFor(key);
    return inBackground
        ? NativeDatabase.createInBackground(file, setup: setup)
        : NativeDatabase(file, setup: setup);
  });

  // Built in a static method so the closure captures only the key String
  // and can be sent to the background isolate.
  static void Function(sqlite.Database) _setupFor(String key) =>
      (db) => applyKey(db, key);

  /// Applies [hexKey] to a freshly opened [db] and verifies encryption.
  /// Public for tests; [hexKey] must pass [DatabaseKeyProvider.isValidKey].
  static void applyKey(sqlite.Database db, String hexKey) {
    if (!DatabaseKeyProvider.isValidKey(hexKey)) {
      throw const DatabaseKeyException('key has an invalid format');
    }
    db.execute('PRAGMA key = "x\'$hexKey\'";');
    if (!hasCipher(db)) throw const EncryptionUnavailableException();
    try {
      // Reading the schema fails with "file is not a database" on a wrong key.
      db.select('SELECT count(*) FROM sqlite_master;');
    } on sqlite.SqliteException {
      throw const DatabaseKeyException('key does not open the database');
    }
  }

  /// True if the loaded library is SQLCipher or SQLite3MultipleCiphers.
  static bool hasCipher(sqlite.Database db) {
    for (final pragma in ['PRAGMA cipher_version;', 'PRAGMA cipher;']) {
      try {
        final rows = db.select(pragma);
        if (rows.isNotEmpty && '${rows.first.values.first}'.isNotEmpty) {
          return true;
        }
      } on sqlite.SqliteException {
        // Unknown pragma: try the next one.
      }
    }
    return false;
  }
}
