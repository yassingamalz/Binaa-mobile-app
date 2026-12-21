import '../db/local_database.dart';

/// Key–value cache in the local (encrypted) database, table `cache`
/// (BK-050, FR-SY-01, NFR-OFF-01). Values are JSON text written by the
/// callers (e.g. `ChildPlanStore`); nothing is logged.
class LocalCache {
  LocalCache(this._db, {int Function()? nowMs})
    : _now = nowMs ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final LocalDatabase _db;
  final int Function() _now;

  /// The value stored under [key], or null.
  Future<String?> read(String key) async {
    final row = await (_db.select(
      _db.cacheEntries,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Stores [value] under [key] (replaces an existing value).
  Future<void> write(String key, String value) => _db
      .into(_db.cacheEntries)
      .insertOnConflictUpdate(
        CacheEntriesCompanion.insert(
          key: key,
          value: value,
          updatedAtMs: _now(),
        ),
      );

  /// Removes [key] (no-op when absent).
  Future<void> delete(String key) =>
      (_db.delete(_db.cacheEntries)..where((t) => t.key.equals(key))).go();

  /// Removes every key that starts with [prefix].
  Future<void> deletePrefix(String prefix) async {
    final rows = await _db.select(_db.cacheEntries).get();
    final keys = [
      for (final r in rows)
        if (r.key.startsWith(prefix)) r.key,
    ];
    if (keys.isEmpty) return;
    await (_db.delete(_db.cacheEntries)..where((t) => t.key.isIn(keys))).go();
  }

  /// Removes everything (sign-out purge, FR-ID-10, NFR-OFF-10).
  Future<void> clear() => _db.delete(_db.cacheEntries).go();
}
