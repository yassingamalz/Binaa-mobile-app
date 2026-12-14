import 'dart:io';
import 'dart:math';

import 'package:benaa_data/benaa_data.dart';
import 'package:benaa_data/testing.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  group('DatabaseKeyProvider', () {
    test('creates a 256-bit hex key once and reuses it', () async {
      final store = MemoryKeyStore();
      final keys = DatabaseKeyProvider(store, random: Random(1));
      final k1 = await keys.obtainKey();
      expect(DatabaseKeyProvider.isValidKey(k1), isTrue);
      expect(store.values[DatabaseKeyProvider.keyName], k1);
      expect(await DatabaseKeyProvider(store).obtainKey(), k1);
    });

    test('refuses a malformed stored key instead of replacing it', () async {
      final store = MemoryKeyStore()
        ..values[DatabaseKeyProvider.keyName] = 'not-a-key';
      await expectLater(
        DatabaseKeyProvider(store).obtainKey(),
        throwsA(isA<DatabaseKeyException>()),
      );
      expect(store.values[DatabaseKeyProvider.keyName], 'not-a-key');
    });
  });

  group('EncryptedDatabaseOpener', () {
    final cipher = _libraryHasCipher();
    const key =
        'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';

    test('fails closed when the SQLite library has no cipher', () async {
      final dir = await Directory.systemTemp.createTemp('benaa_enc_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/local.sqlite');
      final db = LocalDatabase(
        EncryptedDatabaseOpener(
          file: file,
          keys: DatabaseKeyProvider(MemoryKeyStore()),
          inBackground: false,
        ).open(),
      );
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(isA<EncryptionUnavailableException>()),
      );
      await db.close();
    }, skip: cipher ? 'SQLite library has a cipher' : false);

    test('rejects a malformed key before touching the file', () {
      final raw = sqlite.sqlite3.openInMemory();
      addTearDown(raw.close);
      expect(
        () =>
            EncryptedDatabaseOpener.applyKey(raw, "x'; DROP TABLE outbox; --"),
        throwsA(isA<DatabaseKeyException>()),
      );
    });

    test(
      'drift round trip through the encrypted opener (background isolate)',
      () async {
        final dir = await Directory.systemTemp.createTemp('benaa_enc_');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/local.sqlite');
        final keys = DatabaseKeyProvider(MemoryKeyStore());
        LocalDatabase open() => LocalDatabase(
          EncryptedDatabaseOpener(file: file, keys: keys).open(),
        );

        final db1 = open();
        await Outbox(db1).enqueue(trialEvent(1));
        await db1.close();

        final db2 = open();
        addTearDown(db2.close);
        expect(await Outbox(db2).count(), 1);
      },
      skip: cipher ? false : 'Needs a cipher build of SQLite (see below)',
    );

    test(
      'encrypts the file; a wrong key cannot open it',
      () async {
        final dir = await Directory.systemTemp.createTemp('benaa_enc_');
        addTearDown(() => dir.delete(recursive: true));
        final path = '${dir.path}/local.sqlite';
        final raw = sqlite.sqlite3.open(path);
        EncryptedDatabaseOpener.applyKey(raw, key);
        raw.execute('CREATE TABLE t (x TEXT); INSERT INTO t VALUES (\'ok\');');
        raw.close();
        // No plain SQLite header on disk.
        final header = File(path).readAsBytesSync().take(15).toList();
        expect(String.fromCharCodes(header), isNot('SQLite format 3'));
        final wrong = sqlite.sqlite3.open(path);
        addTearDown(wrong.close);
        expect(
          () => EncryptedDatabaseOpener.applyKey(wrong, 'f' * 64),
          throwsA(isA<DatabaseKeyException>()),
        );
      },
      skip: cipher
          ? false
          : 'Needs a cipher build of SQLite (hooks.user_defines.sqlite3.source '
                ': sqlcipher or sqlite3mc in the workspace pubspec)',
    );
  });
}

bool _libraryHasCipher() {
  final db = sqlite.sqlite3.openInMemory();
  try {
    return EncryptedDatabaseOpener.hasCipher(db);
  } finally {
    db.close();
  }
}
