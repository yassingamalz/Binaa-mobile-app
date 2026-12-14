import 'dart:convert';
import 'dart:typed_data';

/// A JSON record in a collection of the local store.
typedef StoreRecord = Map<String, Object?>;

/// One change in an atomic [LocalStore.write].
sealed class StoreOp {
  const StoreOp(this.collection);

  /// Puts [value] under [key] (replaces an existing record).
  const factory StoreOp.put(String collection, String key, StoreRecord value) =
      PutOp;

  /// Deletes [key] (no-op if missing).
  const factory StoreOp.delete(String collection, String key) = DeleteOp;

  /// Deletes every record of [collection].
  const factory StoreOp.clear(String collection) = ClearOp;

  /// Collection name: lower-case letters, digits and `_`.
  final String collection;
}

/// See [StoreOp.put].
final class PutOp extends StoreOp {
  /// Creates the op.
  const PutOp(super.collection, this.key, this.value);

  /// Record key.
  final String key;

  /// Record value (JSON-encodable).
  final StoreRecord value;
}

/// See [StoreOp.delete].
final class DeleteOp extends StoreOp {
  /// Creates the op.
  const DeleteOp(super.collection, this.key);

  /// Record key.
  final String key;
}

/// See [StoreOp.clear].
final class ClearOp extends StoreOp {
  /// Creates the op.
  const ClearOp(super.collection);
}

/// Device-local storage of the data layer (FR-SY-01, NFR-OFF-01, -02).
///
/// Collections of JSON records plus binary blobs (cached media). Every
/// [write] is atomic: after a crash or a kill either all of its ops are
/// stored or none. Implementations: [InMemoryLocalStore] (tests) and
/// `FileLocalStore` (encrypted files). Records returned are copies; changing
/// them does not change the store.
abstract interface class LocalStore {
  /// The record under [key], or null.
  Future<StoreRecord?> get(String collection, String key);

  /// All records of [collection] by key.
  Future<Map<String, StoreRecord>> getAll(String collection);

  /// Applies [ops] atomically, in order.
  Future<void> write(List<StoreOp> ops);

  /// The blob under [key], or null.
  Future<Uint8List?> readBlob(String key);

  /// Stores a blob (replaces an existing one).
  Future<void> writeBlob(String key, Uint8List bytes);

  /// Deletes a blob (no-op if missing).
  Future<void> deleteBlob(String key);

  /// Keys of all stored blobs.
  Future<Set<String>> blobKeys();

  /// Deletes everything (logout purge, NFR-OFF-10).
  Future<void> clear();

  /// Releases resources. The store cannot be used afterwards.
  Future<void> close();
}

final RegExp _collectionPattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// Throws if [name] is not a valid collection name.
void checkCollectionName(String name) {
  if (!_collectionPattern.hasMatch(name)) {
    throw ArgumentError.value(name, 'collection', 'invalid collection name');
  }
}

/// A deep copy through JSON; also checks the value is JSON-encodable.
StoreRecord copyRecord(StoreRecord value) =>
    (jsonDecode(jsonEncode(value)) as Map).cast<String, Object?>();

/// Applies [ops] to [collections] (a working copy) and returns the names of
/// the collections that changed.
Set<String> applyOps(
  Map<String, Map<String, StoreRecord>> collections,
  List<StoreOp> ops,
) {
  final touched = <String>{};
  for (final op in ops) {
    checkCollectionName(op.collection);
    final c = collections.putIfAbsent(op.collection, () => {});
    touched.add(op.collection);
    switch (op) {
      case PutOp(:final key, :final value):
        c[key] = copyRecord(value);
      case DeleteOp(:final key):
        c.remove(key);
      case ClearOp():
        c.clear();
    }
  }
  return touched;
}

/// In-memory [LocalStore] for tests and previews. Not persistent.
///
/// [snapshot]/[InMemoryLocalStore.fromSnapshot] let a test "kill" the app
/// and start again with what was stored.
final class InMemoryLocalStore implements LocalStore {
  /// An empty store.
  InMemoryLocalStore();

  /// A store holding the data of [snapshot].
  InMemoryLocalStore.fromSnapshot(InMemoryStoreSnapshot snapshot) {
    applyOps(_data, [
      for (final c in snapshot.collections.entries)
        for (final r in c.value.entries) StoreOp.put(c.key, r.key, r.value),
    ]);
    _blobs.addAll(snapshot.blobs);
  }

  final Map<String, Map<String, StoreRecord>> _data = {};
  final Map<String, Uint8List> _blobs = {};
  bool _closed = false;

  /// Number of [write] calls that failed because of [failNextWrite].
  int failedWrites = 0;

  /// When true, the next [write] throws before changing anything (to test
  /// atomicity of callers).
  bool failNextWrite = false;

  void _open() {
    if (_closed) throw StateError('store is closed');
  }

  /// A copy of the stored data.
  InMemoryStoreSnapshot snapshot() => InMemoryStoreSnapshot(
    {
      for (final c in _data.entries)
        c.key: {for (final r in c.value.entries) r.key: copyRecord(r.value)},
    },
    {for (final b in _blobs.entries) b.key: Uint8List.fromList(b.value)},
  );

  @override
  Future<StoreRecord?> get(String collection, String key) async {
    _open();
    final v = _data[collection]?[key];
    return v == null ? null : copyRecord(v);
  }

  @override
  Future<Map<String, StoreRecord>> getAll(String collection) async {
    _open();
    return {
      for (final e in (_data[collection] ?? const {}).entries)
        e.key: copyRecord(e.value),
    };
  }

  @override
  Future<void> write(List<StoreOp> ops) async {
    _open();
    if (failNextWrite) {
      failNextWrite = false;
      failedWrites++;
      throw StateError('simulated write failure');
    }
    final work = {for (final c in _data.entries) c.key: Map.of(c.value)};
    applyOps(work, ops);
    _data
      ..clear()
      ..addAll(work);
  }

  @override
  Future<Uint8List?> readBlob(String key) async {
    _open();
    final b = _blobs[key];
    return b == null ? null : Uint8List.fromList(b);
  }

  @override
  Future<void> writeBlob(String key, Uint8List bytes) async {
    _open();
    _blobs[key] = Uint8List.fromList(bytes);
  }

  @override
  Future<void> deleteBlob(String key) async {
    _open();
    _blobs.remove(key);
  }

  @override
  Future<Set<String>> blobKeys() async {
    _open();
    return _blobs.keys.toSet();
  }

  @override
  Future<void> clear() async {
    _open();
    _data.clear();
    _blobs.clear();
  }

  @override
  Future<void> close() async => _closed = true;
}

/// Stored data of an [InMemoryLocalStore].
final class InMemoryStoreSnapshot {
  /// Creates a snapshot.
  const InMemoryStoreSnapshot(this.collections, this.blobs);

  /// Records by collection and key.
  final Map<String, Map<String, StoreRecord>> collections;

  /// Blobs by key.
  final Map<String, Uint8List> blobs;
}
