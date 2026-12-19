import 'dart:async';
import 'dart:io';

import 'package:benaa_data/benaa_data.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// The key of the local database, kept by the platform (Android Keystore,
/// iOS Keychain) (BK-050, D72).
class SecureKeyStore implements KeyStore {
  const SecureKeyStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _storage.write(key: name, value: value);
}

/// The encrypted local database (SQLCipher, D72). Opened on first use.
final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final db = LocalDatabase(
    EncryptedDatabaseOpener.lazy(
      resolveFile: () async {
        final dir = await getApplicationSupportDirectory();
        return File('${dir.path}${Platform.pathSeparator}benaa_local.sqlite');
      },
      keys: DatabaseKeyProvider(const SecureKeyStore(FlutterSecureStorage())),
    ).open(),
  );
  // A database that never opened (no cipher or key storage) fails again
  // on close: nothing to close then, and nothing is logged (§10).
  ref.onDispose(
    () => unawaited(db.close().then<void>((_) {}, onError: (Object _) {})),
  );
  return db;
});

/// The result outbox on the device (BK-050). Nothing is sent yet: the
/// server side waits for D7, so no sync worker runs.
final outboxProvider = Provider<Outbox>(
  (ref) => Outbox(ref.watch(localDatabaseProvider)),
);

/// Writes each result event of the player into the outbox. The runner
/// does not wait; if the device cannot store the event (no cipher, no
/// key storage) the event stays in memory for this session only and
/// nothing is logged (CLAUDE.md §10, NFR-PRIV).
class OutboxResultSink implements ResultSink {
  OutboxResultSink(this._store);

  final OutboxResultStore _store;

  /// Events that could not be stored (kept until the app closes).
  final List<ResultEvent> unsaved = [];

  @override
  void add(ResultEvent event) {
    unawaited(
      _store
          .enqueue(event)
          .then<void>((_) {}, onError: (Object _) => unsaved.add(event)),
    );
  }
}

/// The device clock (BK-064: "played today" uses the device's local date).
/// Tests fix the date with an override.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Reads the result events of a child stored on the device, queued at or
/// after a time, oldest first.
typedef StoredResultsReader = Future<List<ResultEvent>> Function(
  String childRef,
  DateTime since,
);

/// The stored results: the outbox on the device (BK-050). Read-only.
final storedResultsReaderProvider = Provider<StoredResultsReader>((ref) {
  final outbox = ref.watch(outboxProvider);
  return outbox.eventsSince;
});
