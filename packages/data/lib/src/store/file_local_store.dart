import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../util/serial.dart';
import 'local_store.dart';
import 'store_cipher.dart';

/// Encrypted, file-based [LocalStore] in pure Dart.
///
/// [Suggestion] Interim implementation of the encrypted local DB. D39 chose
/// drift + SQLCipher; SQLCipher needs native libraries that `flutter test`
/// on Linux does not provide, so this store keeps the same [LocalStore]
/// contract with files encrypted by a [StoreCipher] (AES-256-GCM). A drift +
/// SQLCipher implementation can replace it later without changing callers
/// (open question for the user, see the package README).
///
/// Layout in [directory]:
/// - `c_<collection>.bin`: one encrypted JSON file per collection;
/// - `b_<sha256(key)>.bin`: one encrypted file per blob; the blob keys are
///   in the encrypted index `blobs.idx` (file names reveal nothing);
/// - `journal.json`: present only while a multi-collection write commits.
///
/// Crash safety: every file is written to `*.tmp`, flushed, then renamed
/// (atomic on POSIX file systems). A write that touches several collections
/// first writes all temp files, then a journal listing them, then renames.
/// On [open] a journal is replayed (redo) and stray temp files from an
/// unfinished write are deleted, so a write is applied fully or not at all.
final class FileLocalStore implements LocalStore {
  FileLocalStore._(this.directory, this._cipher);

  /// Opens (and recovers) the store in [directory], creating it if needed.
  static Future<FileLocalStore> open(
    Directory directory,
    StoreCipher cipher,
  ) async {
    await directory.create(recursive: true);
    final store = FileLocalStore._(directory, cipher);
    await store._recover();
    return store;
  }

  /// Folder of the store (app-private storage).
  final Directory directory;
  final StoreCipher _cipher;
  final Serial _serial = Serial();
  final Map<String, Map<String, StoreRecord>> _cache = {};
  Set<String>? _blobIndex;
  bool _closed = false;

  static const _journal = 'journal.json';
  static const _blobIndexFile = 'blobs.idx';
  static const _blobIndexAad = 'blob-index';

  File _file(String name) => File('${directory.path}/$name');
  File _collectionFile(String c) => _file('c_$c.bin');
  File _blobFile(String key) =>
      _file('b_${sha256.convert(utf8.encode(key))}.bin');

  Future<void> _recover() async {
    final journal = _file(_journal);
    if (await journal.exists()) {
      final names = (jsonDecode(await journal.readAsString()) as List)
          .cast<String>();
      for (final name in names) {
        final tmp = _file('$name.tmp');
        if (await tmp.exists()) await tmp.rename(_file(name).path);
      }
      await journal.delete();
    }
    await for (final entity in directory.list()) {
      if (entity is File && entity.path.endsWith('.tmp')) {
        await entity.delete();
      }
    }
    // Blob files without an index entry come from an interrupted writeBlob.
    final index = await _loadBlobIndex();
    final known = {for (final k in index) _blobFile(k).path};
    await for (final entity in directory.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File &&
          name.startsWith('b_') &&
          !known.contains(entity.path)) {
        await entity.delete();
      }
    }
  }

  void _checkOpen() {
    if (_closed) throw StateError('store is closed');
  }

  Future<void> _writeAtomic(File target, List<int> bytes) async {
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(target.path);
  }

  Future<Map<String, StoreRecord>> _load(String collection) async {
    final cached = _cache[collection];
    if (cached != null) return cached;
    final file = _collectionFile(collection);
    final Map<String, StoreRecord> data;
    if (await file.exists()) {
      final plain = await _cipher.decrypt(
        await file.readAsBytes(),
        associatedData: 'collection:$collection',
      );
      final decoded = jsonDecode(utf8.decode(plain)) as Map<String, Object?>;
      data = {
        for (final e in decoded.entries)
          e.key: (e.value! as Map).cast<String, Object?>(),
      };
    } else {
      data = {};
    }
    return _cache[collection] = data;
  }

  Future<Uint8List> _seal(String collection, Map<String, StoreRecord> data) =>
      _cipher.encrypt(
        Uint8List.fromList(utf8.encode(jsonEncode(data))),
        associatedData: 'collection:$collection',
      );

  Future<Set<String>> _loadBlobIndex() async {
    final existing = _blobIndex;
    if (existing != null) return existing;
    final file = _file(_blobIndexFile);
    if (!await file.exists()) return _blobIndex = {};
    final plain = await _cipher.decrypt(
      await file.readAsBytes(),
      associatedData: _blobIndexAad,
    );
    return _blobIndex = (jsonDecode(utf8.decode(plain)) as List)
        .cast<String>()
        .toSet();
  }

  Future<void> _saveBlobIndex(Set<String> index) async {
    final sealed = await _cipher.encrypt(
      Uint8List.fromList(utf8.encode(jsonEncode(index.toList()..sort()))),
      associatedData: _blobIndexAad,
    );
    await _writeAtomic(_file(_blobIndexFile), sealed);
    _blobIndex = index;
  }

  @override
  Future<StoreRecord?> get(String collection, String key) =>
      _serial.run(() async {
        _checkOpen();
        checkCollectionName(collection);
        final v = (await _load(collection))[key];
        return v == null ? null : copyRecord(v);
      });

  @override
  Future<Map<String, StoreRecord>> getAll(String collection) =>
      _serial.run(() async {
        _checkOpen();
        checkCollectionName(collection);
        return {
          for (final e in (await _load(collection)).entries)
            e.key: copyRecord(e.value),
        };
      });

  @override
  Future<void> write(List<StoreOp> ops) => _serial.run(() async {
    _checkOpen();
    if (ops.isEmpty) return;
    final work = <String, Map<String, StoreRecord>>{};
    for (final op in ops) {
      checkCollectionName(op.collection);
      if (!work.containsKey(op.collection)) {
        work[op.collection] = Map.of(await _load(op.collection));
      }
    }
    final touched = applyOps(work, ops);
    final names = touched.toList()..sort();
    // 1. Temp files for every touched collection.
    for (final c in names) {
      final sealed = await _seal(c, work[c]!);
      await File('${_collectionFile(c).path}.tmp')
          .writeAsBytes(sealed, flush: true);
    }
    // 2. Commit: one rename, or a journal for several files.
    if (names.length == 1) {
      final f = _collectionFile(names.single);
      await File('${f.path}.tmp').rename(f.path);
    } else {
      final fileNames = [
        for (final c in names) _collectionFile(c).uri.pathSegments.last,
      ];
      await _writeAtomic(_file(_journal), utf8.encode(jsonEncode(fileNames)));
      for (final name in fileNames) {
        await _file('$name.tmp').rename(_file(name).path);
      }
      await _file(_journal).delete();
    }
    for (final c in names) {
      _cache[c] = work[c]!;
    }
  });

  @override
  Future<Uint8List?> readBlob(String key) => _serial.run(() async {
    _checkOpen();
    if (!(await _loadBlobIndex()).contains(key)) return null;
    final file = _blobFile(key);
    if (!await file.exists()) return null;
    return _cipher.decrypt(
      await file.readAsBytes(),
      associatedData: 'blob:$key',
    );
  });

  @override
  Future<void> writeBlob(String key, Uint8List bytes) => _serial.run(() async {
    _checkOpen();
    final sealed = await _cipher.encrypt(bytes, associatedData: 'blob:$key');
    await _writeAtomic(_blobFile(key), sealed);
    final index = await _loadBlobIndex();
    if (!index.contains(key)) await _saveBlobIndex({...index, key});
  });

  @override
  Future<void> deleteBlob(String key) => _serial.run(() async {
    _checkOpen();
    final index = await _loadBlobIndex();
    if (index.contains(key)) {
      await _saveBlobIndex(index.difference({key}));
    }
    final file = _blobFile(key);
    if (await file.exists()) await file.delete();
  });

  @override
  Future<Set<String>> blobKeys() => _serial.run(() async {
    _checkOpen();
    return Set.of(await _loadBlobIndex());
  });

  @override
  Future<void> clear() => _serial.run(() async {
    _checkOpen();
    await for (final entity in directory.list()) {
      if (entity is File) await entity.delete();
    }
    _cache.clear();
    _blobIndex = {};
  });

  @override
  Future<void> close() => _serial.run(() async {
    _closed = true;
    _cache.clear();
    _blobIndex = null;
  });
}
