import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:benaa_data/benaa_data.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  final key = AesGcmStoreCipher.generateKey();

  group('AesGcmStoreCipher', () {
    test(
      'round trip; tampering, wrong key and wrong place are detected',
      () async {
        final cipher = AesGcmStoreCipher(key);
        final plain = Uint8List.fromList(utf8.encode(piiMarker));
        final sealed = await cipher.encrypt(plain, associatedData: 'a');
        expect(
          utf8.decode(sealed, allowMalformed: true),
          isNot(contains(piiMarker)),
        );
        expect(await cipher.decrypt(sealed, associatedData: 'a'), plain);

        final tampered = Uint8List.fromList(sealed)..[20] ^= 1;
        await expectLater(
          cipher.decrypt(tampered, associatedData: 'a'),
          throwsA(isA<StoreCorruptedException>()),
        );
        await expectLater(
          cipher.decrypt(sealed, associatedData: 'b'),
          throwsA(isA<StoreCorruptedException>()),
        );
        await expectLater(
          AesGcmStoreCipher(AesGcmStoreCipher.generateKey())
              .decrypt(sealed, associatedData: 'a'),
          throwsA(isA<StoreCorruptedException>()),
        );
      },
    );

    test('rejects keys that are not 32 bytes', () {
      expect(() => AesGcmStoreCipher([1, 2, 3]), throwsArgumentError);
    });
  });

  void contract(String name, Future<LocalStore> Function() open) {
    group('$name contract', () {
      late LocalStore store;
      setUp(() async => store = await open());
      tearDown(() async => store.close());

      test('put, get, getAll, delete, clear collection', () async {
        await store.write([
          const StoreOp.put('things', 'a', {'n': 1}),
          const StoreOp.put('things', 'b', {'n': 2}),
          const StoreOp.put('other', 'x', {'ok': true}),
        ]);
        expect(await store.get('things', 'a'), {'n': 1});
        expect(
          (await store.getAll('things')).keys,
          unorderedEquals(['a', 'b']),
        );
        await store.write([const StoreOp.delete('things', 'a')]);
        expect(await store.get('things', 'a'), isNull);
        await store.write([const StoreOp.clear('things')]);
        expect(await store.getAll('things'), isEmpty);
        expect(await store.get('other', 'x'), {'ok': true});
      });

      test('returned records are copies', () async {
        await store.write([
          const StoreOp.put('things', 'a', {
            'list': [1],
          }),
        ]);
        final r = await store.get('things', 'a');
        (r!['list']! as List).add(2);
        expect(await store.get('things', 'a'), {
          'list': [1],
        });
      });

      test('blobs', () async {
        await store.writeBlob('media:1', Uint8List.fromList([1, 2, 3]));
        expect(await store.readBlob('media:1'), [1, 2, 3]);
        expect(await store.blobKeys(), {'media:1'});
        await store.deleteBlob('media:1');
        expect(await store.readBlob('media:1'), isNull);
        expect(await store.blobKeys(), isEmpty);
      });

      test('clear removes everything', () async {
        await store.write([const StoreOp.put('things', 'a', {})]);
        await store.writeBlob('k', Uint8List(1));
        await store.clear();
        expect(await store.getAll('things'), isEmpty);
        expect(await store.blobKeys(), isEmpty);
      });

      test('invalid collection names are refused', () async {
        await expectLater(
          store.write([const StoreOp.put('../x', 'a', {})]),
          throwsArgumentError,
        );
      });
    });
  }

  contract('InMemoryLocalStore', () async => InMemoryLocalStore());

  group('FileLocalStore', () {
    late Directory dir;
    setUp(
      () async => dir = await Directory.systemTemp.createTemp('benaa_store'),
    );
    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    contract('FileLocalStore', () async {
      final d = await Directory.systemTemp.createTemp('benaa_contract');
      addTearDown(() => d.delete(recursive: true));
      return FileLocalStore.open(d, AesGcmStoreCipher(key));
    });

    Future<FileLocalStore> openStore([List<int>? k]) =>
        FileLocalStore.open(dir, AesGcmStoreCipher(k ?? key));

    Future<String> allFileText() async {
      final buffer = StringBuffer();
      await for (final f in dir.list()) {
        if (f is File) {
          buffer.write(f.uri.pathSegments.last);
          buffer.write(latin1.decode(await f.readAsBytes()));
        }
      }
      return buffer.toString();
    }

    test('data survives reopening and is encrypted at rest', () async {
      final store = await openStore();
      await store.write([
        const StoreOp.put('cache_children', 'c1', {'display_name': piiMarker}),
      ]);
      await store.writeBlob(
        'media:$piiMarker',
        Uint8List.fromList(utf8.encode(piiMarker)),
      );
      await store.close();

      expect(await allFileText(), isNot(contains(piiMarker)));

      final again = await openStore();
      expect(await again.get('cache_children', 'c1'), {
        'display_name': piiMarker,
      });
      expect(
        utf8.decode((await again.readBlob('media:$piiMarker'))!),
        piiMarker,
      );
      await again.close();
    });

    test('a wrong key cannot read the data', () async {
      final store = await openStore();
      await store.write([
        const StoreOp.put('things', 'a', {'n': 1}),
      ]);
      await store.close();
      final other = await openStore(AesGcmStoreCipher.generateKey());
      await expectLater(
        other.get('things', 'a'),
        throwsA(isA<StoreCorruptedException>()),
      );
    });

    test(
      'kill before commit: temp files of an unfinished write are dropped',
      () async {
        final store = await openStore();
        await store.write([
          const StoreOp.put('things', 'a', {'n': 1}),
        ]);
        await store.close();
        // A write was killed after writing its temp file, before the rename.
        final cipher = AesGcmStoreCipher(key);
        final sealed = await cipher.encrypt(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'a': {'n': 99},
              }),
            ),
          ),
          associatedData: 'collection:things',
        );
        await File('${dir.path}/c_things.bin.tmp').writeAsBytes(sealed);

        final again = await openStore();
        expect(await again.get('things', 'a'), {'n': 1});
        expect(await File('${dir.path}/c_things.bin.tmp').exists(), isFalse);
      },
    );

    test(
      'kill during a multi-collection commit: the journal is replayed',
      () async {
        final store = await openStore();
        await store.write([
          const StoreOp.put('one', 'k', {'v': 1}),
          const StoreOp.put('two', 'k', {'v': 1}),
        ]);
        await store.close();
        // Simulate: temp files and journal written, only 'one' renamed.
        final cipher = AesGcmStoreCipher(key);
        Future<List<int>> seal(String c) => cipher.encrypt(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'k': {'v': 2},
              }),
            ),
          ),
          associatedData: 'collection:$c',
        );
        await File('${dir.path}/c_one.bin').writeAsBytes(await seal('one'));
        await File('${dir.path}/c_two.bin.tmp').writeAsBytes(await seal('two'));
        await File('${dir.path}/journal.json')
            .writeAsString(jsonEncode(['c_one.bin', 'c_two.bin']));

        final again = await openStore();
        expect(await again.get('one', 'k'), {'v': 2});
        expect(await again.get('two', 'k'), {'v': 2});
        expect(await File('${dir.path}/journal.json').exists(), isFalse);
      },
    );

    test(
      'orphan blob files from an interrupted writeBlob are removed',
      () async {
        final store = await openStore();
        await store.writeBlob('kept', Uint8List.fromList([1]));
        await store.close();
        await File('${dir.path}/b_orphan.bin').writeAsBytes([1, 2, 3]);
        final again = await openStore();
        expect(await File('${dir.path}/b_orphan.bin').exists(), isFalse);
        expect(await again.readBlob('kept'), [1]);
      },
    );
  });
}
