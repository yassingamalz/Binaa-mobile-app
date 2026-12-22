/// Where the parent area reads its data (BK-075 – BK-077).
///
/// - [SupabaseParentRepository]: the RPCs `guardian_overview` and
///   `guardian_report_task` (BK-071 migration) as the signed-in guardian,
///   through the backend of the runtime configuration
///   **[Assumption – pending D7]**.
/// - `FakeParentRepository` (fake_parent_repository.dart): FICTIONAL data
///   for the demo build, tests and goldens.
/// - [CachedParentRepository]: keeps the last answer per child so P01 – P04
///   still open without a connection (NFR-OFF; FR-SY-04 "last synced").
library;

import 'dart:convert';
import 'dart:math';

import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;
import 'package:binaa_data/binaa_data.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'parent_models.dart';

/// Why the parent data could not be read.
enum ParentDataFailure { offline, notAllowed, server }

class ParentDataException implements Exception {
  const ParentDataException(this.failure);

  final ParentDataFailure failure;

  @override
  String toString() => 'ParentDataException(${failure.name})';
}

/// The guardian's read of the parent area. Guardians never write plans,
/// goals, assignments or difficulty (FR-PA-09): they only write the
/// done / not-done mark of an off-screen task (FR-PA-07) and the ready
/// answers after a home activity (D82, FR-PA-17).
abstract interface class ParentRepository {
  /// Home assignments, completion and released items of [childRef] for
  /// the days [from] – [to].
  Future<ParentOverview> overview(
    String childRef, {
    required DateTime from,
    required DateTime to,
  });

  /// Marks the off-screen task [assignmentId] done or not done on [day].
  Future<void> reportTask({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required bool done,
  });

  /// Replaces the ready [answers] about [assignmentId] on [day] (the same
  /// day only); an empty set takes them back.
  Future<void> saveFeedback({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required Set<HomeFeedbackAnswer> answers,
  });
}

/// The parent RPCs of the backend.
class SupabaseParentRepository implements ParentRepository {
  SupabaseParentRepository({
    required this._transport,
    required this._tokens,
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? _uuidV4;

  final RpcTransport _transport;
  final SessionTokens _tokens;
  final DateTime Function() _now;
  final String Function() _newId;

  Future<RpcResponse> _call(
    String function,
    Map<String, Object?> params,
  ) async {
    var token = await _tokens.accessToken();
    if (token == null) {
      throw const ParentDataException(ParentDataFailure.notAllowed);
    }
    try {
      var response = await _transport.call(
        function,
        params,
        accessToken: token,
      );
      if (response.statusCode == 401) {
        token = await _tokens.refresh();
        if (token == null) {
          throw const ParentDataException(ParentDataFailure.notAllowed);
        }
        response = await _transport.call(function, params, accessToken: token);
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ParentDataException(ParentDataFailure.notAllowed);
      }
      if (!response.isSuccess) {
        // PostgREST maps "not allowed" (42501) to 403 or 400 with a code.
        final body = response.body;
        if (body is Map && body['code'] == '42501') {
          throw const ParentDataException(ParentDataFailure.notAllowed);
        }
        throw const ParentDataException(ParentDataFailure.server);
      }
      return response;
    } on RpcTransportException {
      throw const ParentDataException(ParentDataFailure.offline);
    }
  }

  @override
  Future<ParentOverview> overview(
    String childRef, {
    required DateTime from,
    required DateTime to,
  }) async {
    final response = await _call('guardian_overview', {
      'p_child': childRef,
      'p_from': isoDate(from),
      'p_to': isoDate(to),
    });
    final body = response.body;
    if (body is! Map<String, Object?>) {
      throw const ParentDataException(ParentDataFailure.server);
    }
    try {
      return ParentOverview.fromJson(body, fetchedAt: _now().toUtc());
    } on FormatException {
      throw const ParentDataException(ParentDataFailure.server);
    }
  }

  @override
  Future<void> reportTask({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required bool done,
  }) async {
    await _call('guardian_report_task', {
      'p_id': _newId(),
      'p_child': childRef,
      'p_assignment': assignmentId,
      'p_outcome': done ? 'done' : 'not_done',
      'p_day': isoDate(day),
      'p_device_time': _now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> saveFeedback({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required Set<HomeFeedbackAnswer> answers,
  }) async {
    await _call('guardian_home_feedback', {
      'p_child': childRef,
      'p_assignment': assignmentId,
      'p_answers': [for (final a in answers) a.wire],
      'p_day': isoDate(day),
      'p_device_time': _now().toUtc().toIso8601String(),
    });
  }
}

/// A store for the last overview of each child (JSON text).
abstract interface class ParentCacheStore {
  /// How often [clear] ran: an answer asked for before a sign-out is not
  /// stored after it (FR-ID-10).
  int get clears;

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> clear();
}

/// In memory only (demo build, tests).
class MemoryParentCacheStore implements ParentCacheStore {
  final Map<String, String> values = {};

  @override
  int clears = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> clear() async {
    clears++;
    values.clear();
  }
}

/// The platform's secure storage: child data stays encrypted at rest
/// (NFR-PRIV); removed at sign-out with the other child data.
class SecureParentCacheStore implements ParentCacheStore {
  SecureParentCacheStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  int clears = 0;

  static const String prefix = 'binaa.parent.overview.v1.';

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: '$prefix$key');
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: '$prefix$key', value: value);
    } on Object {
      // Not kept: the next start without a connection shows the error.
    }
  }

  @override
  Future<void> clear() async {
    clears++;
    try {
      final all = await _storage.readAll();
      for (final key in all.keys) {
        if (key.startsWith(prefix)) await _storage.delete(key: key);
      }
    } on Object {
      // Nothing stored.
    }
  }
}

/// Answers from [inner]; when [inner] cannot be reached, the last answer
/// for the same child and week from [store], marked `fromCache`.
class CachedParentRepository implements ParentRepository {
  CachedParentRepository(this.inner, this.store);

  final ParentRepository inner;
  final ParentCacheStore store;

  static String _key(String childRef, DateTime from) =>
      '$childRef.${isoDate(from)}';

  @override
  Future<ParentOverview> overview(
    String childRef, {
    required DateTime from,
    required DateTime to,
  }) async {
    final clears = store.clears;
    try {
      final fresh = await inner.overview(childRef, from: from, to: to);
      // Signed out while the answer was on its way: do not keep it.
      if (store.clears == clears) {
        await store.write(
          _key(childRef, from),
          jsonEncode({
            'fetchedAt': fresh.fetchedAt.toUtc().toIso8601String(),
            'overview': fresh.toJson(),
          }),
        );
      }
      return fresh;
    } on ParentDataException catch (e) {
      if (e.failure == ParentDataFailure.notAllowed) rethrow;
      final cached = await store.read(_key(childRef, from));
      if (cached == null) rethrow;
      try {
        final json = jsonDecode(cached) as Map<String, Object?>;
        return ParentOverview.fromJson(
          json['overview']! as Map<String, Object?>,
          fetchedAt: DateTime.parse(json['fetchedAt']! as String),
          fromCache: true,
        );
      } on Object {
        rethrow;
      }
    }
  }

  @override
  Future<void> reportTask({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required bool done,
  }) => inner.reportTask(
    childRef: childRef,
    assignmentId: assignmentId,
    day: day,
    done: done,
  );

  @override
  Future<void> saveFeedback({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required Set<HomeFeedbackAnswer> answers,
  }) => inner.saveFeedback(
    childRef: childRef,
    assignmentId: assignmentId,
    day: day,
    answers: answers,
  );
}

/// A random (version 4) UUID: the client key that makes a resent report
/// idempotent on the server.
String _uuidV4() {
  final r = Random.secure();
  String hex(int n) =>
      List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
  final variant = (8 + r.nextInt(4)).toRadixString(16);
  return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
}
