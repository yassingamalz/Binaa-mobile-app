/// Where P06 reads and writes (BK-030, D81).
///
/// - [SupabaseCommRepository]: the RPCs `guardian_comm_*` (migration
///   20261222220000) and signed links of the private bucket
///   `family-documents`, as the signed-in guardian **[Assumption – pending
///   D7]**.
/// - `FakeCommRepository` (fake_comm_repository.dart): FICTIONAL content.
/// - [CachedCommRepository]: keeps the last content per child in the
///   encrypted store of the parent area, so everything can be read without
///   a connection. Sending always needs one.
library;

import 'dart:convert';
import 'dart:math';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_data/binaa_data.dart';

import '../parent/parent_repository.dart' show ParentCacheStore;
import 'comm_models.dart';

enum CommFailure {
  offline,
  notAllowed,

  /// No active consent for the child.
  consent,

  /// Nobody would read the message.
  noSpecialist,

  /// The center changed it meanwhile, or it was already answered.
  changed,
  server,
}

class CommException implements Exception {
  const CommException(this.failure);

  final CommFailure failure;

  @override
  String toString() => 'CommException(${failure.name})';
}

abstract interface class CommRepository {
  Future<CommOverview> overview(String childRef);

  Future<void> markRead(String childRef, CommReadKind kind, List<String> ids);

  /// [id] is made once per message ([newCommId]): sending the same message
  /// again after a lost answer stores it once.
  Future<void> sendMessage(
    String childRef, {
    required String id,
    required String body,
  });

  /// Confirms [appointment], or with [reason] asks for another time.
  Future<void> answerAppointment(
    String childRef,
    CommAppointment appointment, {
    AppointmentChangeReason? reason,
    String? note,
  });

  Future<void> submitForm(
    String childRef, {
    required String id,
    required String formId,
    required Map<String, Object> answers,
  });

  /// A short-lived link to the file; null when there is no file (demo).
  Future<Uri?> documentLink(CommDocument document);
}

/// The RPCs of the backend.
class SupabaseCommRepository implements CommRepository {
  SupabaseCommRepository({
    required this._transport,
    required this._links,
    required this._tokens,
  });

  final RpcTransport _transport;
  final StorageLinks _links;
  final SessionTokens _tokens;

  static const String bucket = 'family-documents';

  /// Runs [send] with the token, once more after a refresh.
  Future<Object?> _run(Future<RpcResponse> Function(String token) send) async {
    try {
      var token = await _tokens.accessToken();
      if (token == null) throw const CommException(CommFailure.notAllowed);
      var response = await send(token);
      if (response.statusCode == 401) {
        token = await _tokens.refresh();
        if (token == null) throw const CommException(CommFailure.notAllowed);
        response = await send(token);
      }
      if (response.isSuccess) return response.body;
      final body = response.body;
      throw CommException(switch (body is Map ? body['code'] : null) {
        'BNM01' => CommFailure.consent,
        'BNM02' => CommFailure.noSpecialist,
        '40001' || '55000' => CommFailure.changed,
        '42501' => CommFailure.notAllowed,
        _ when response.statusCode == 401 || response.statusCode == 403 =>
          CommFailure.notAllowed,
        _ => CommFailure.server,
      });
    } on RpcTransportException {
      throw const CommException(CommFailure.offline);
    }
  }

  Future<Object?> _call(String function, Map<String, Object?> params) =>
      _run((t) => _transport.call(function, params, accessToken: t));

  @override
  Future<CommOverview> overview(String childRef) async {
    final body = await _call('guardian_comm_overview', {'p_child': childRef});
    try {
      return CommOverview.fromJson(body! as Map<String, Object?>);
    } on Object {
      throw const CommException(CommFailure.server);
    }
  }

  @override
  Future<void> markRead(String childRef, CommReadKind kind, List<String> ids) =>
      _call('guardian_comm_mark_read', {
        'p_child': childRef,
        'p_kind': kind.wire,
        'p_ids': ids,
      });

  @override
  Future<void> sendMessage(
    String childRef, {
    required String id,
    required String body,
  }) => _call('guardian_comm_send_message', {
    'p_id': id,
    'p_child': childRef,
    'p_body': body,
  });

  @override
  Future<void> answerAppointment(
    String childRef,
    CommAppointment appointment, {
    AppointmentChangeReason? reason,
    String? note,
  }) => _call('guardian_comm_answer_appointment', {
    'p_id': appointment.id,
    'p_version': appointment.version,
    'p_confirm': reason == null,
    'p_reason': reason?.wire,
    'p_note': note,
  });

  @override
  Future<void> submitForm(
    String childRef, {
    required String id,
    required String formId,
    required Map<String, Object> answers,
  }) => _call('guardian_comm_submit_form', {
    'p_id': id,
    'p_form': formId,
    'p_child': childRef,
    'p_answers': answers,
  });

  @override
  Future<Uri?> documentLink(CommDocument document) async {
    final link = await _run(
      (t) => _links.sign(bucket, document.filePath, accessToken: t),
    );
    if (link is! Uri) throw const CommException(CommFailure.server);
    return link;
  }
}

/// Reads from [inner]; without a connection the last content of the child
/// from [store] (emptied at sign-out with the other child data).
class CachedCommRepository implements CommRepository {
  CachedCommRepository(this.inner, this.store);

  final CommRepository inner;
  final ParentCacheStore store;

  static String _key(String childRef) => 'comm.$childRef';

  @override
  Future<CommOverview> overview(String childRef) async {
    final clears = store.clears;
    try {
      final fresh = await inner.overview(childRef);
      // Signed out while the answer was on its way: do not keep it.
      if (store.clears == clears) {
        await store.write(_key(childRef), jsonEncode(fresh.json));
      }
      return fresh;
    } on CommException catch (e) {
      if (e.failure != CommFailure.offline && e.failure != CommFailure.server) {
        rethrow;
      }
      final kept = await store.read(_key(childRef));
      if (kept == null) rethrow;
      try {
        return CommOverview.fromJson(
          jsonDecode(kept) as Map<String, Object?>,
          fromCache: true,
        );
      } on Object {
        throw e;
      }
    }
  }

  @override
  Future<void> markRead(String childRef, CommReadKind kind, List<String> ids) =>
      inner.markRead(childRef, kind, ids);

  @override
  Future<void> sendMessage(
    String childRef, {
    required String id,
    required String body,
  }) => inner.sendMessage(childRef, id: id, body: body);

  @override
  Future<void> answerAppointment(
    String childRef,
    CommAppointment appointment, {
    AppointmentChangeReason? reason,
    String? note,
  }) => inner.answerAppointment(
    childRef,
    appointment,
    reason: reason,
    note: note,
  );

  @override
  Future<void> submitForm(
    String childRef, {
    required String id,
    required String formId,
    required Map<String, Object> answers,
  }) => inner.submitForm(childRef, id: id, formId: formId, answers: answers);

  @override
  Future<Uri?> documentLink(CommDocument document) =>
      inner.documentLink(document);
}

/// A random (version 4) UUID made on the device.
String newCommId() {
  final r = Random.secure();
  String hex(int n) =>
      List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
  final variant = (8 + r.nextInt(4)).toRadixString(16);
  return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
}
