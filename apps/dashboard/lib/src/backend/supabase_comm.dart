part of 'supabase_backend.dart';

// Contact with families on Supabase (BK-030): the RPCs staff_comm_* of
// 20261222220000_communication.sql and
// 20261223110000_admin_answers_families.sql, and the private bucket
// `family-documents`. Every right is checked by the database.
//
// [Unverified] Not run against a live project yet (no project until D7).
// The SQL is covered by backend/supabase/tests/sql/99_communication.sql.

mixin _SupabaseComm on _SupabaseSpecialist {
  String get _center;

  static const _bucket = 'family-documents';

  Future<Object?> _rpc(String function, Map<String, Object?> params) =>
      _call(() async {
        try {
          return await _db.rpc<dynamic>(function, params: params);
        } on PostgrestException catch (e) {
          // The item is not in the state the page showed any more.
          if (e.code == '55000') {
            throw BackendException(BackendErrorKind.conflict, e.code);
          }
          rethrow;
        }
      });

  static Map<String, Object?> _object(Object? v) =>
      (v! as Map).cast<String, Object?>();

  Future<StaffComm> commOverview() async => StaffComm.fromJson(
    _object(await _rpc('staff_comm_overview', {'p_center': _center})),
  );

  Future<int> commUnread() async =>
      (await _rpc('staff_comm_unread', {}) as num? ?? 0).toInt();

  Future<int> commWaiting() async =>
      (await _rpc('staff_comm_waiting', {'p_center': _center}) as num? ?? 0)
          .toInt();

  Future<StaffThread> commThread(
    String childId, {
    AccessPurpose? purpose,
  }) async => StaffThread.fromJson(
    _object(
      await _rpc('staff_comm_thread', {
        'p_child': childId,
        'p_purpose': purpose?.purpose.code,
        'p_purpose_note': purpose?.note,
      }),
    ),
  );

  Future<void> sendCommMessage(
    String childId, {
    required String id,
    required String body,
  }) => _rpc('staff_comm_send_message', {
    'p_id': id,
    'p_child': childId,
    'p_body': body,
  });

  Future<String> saveAnnouncement({
    String? id,
    required LocalizedText title,
    required LocalizedText body,
    required List<String> childIds,
  }) async =>
      (await _rpc('staff_comm_save_announcement', {
            'p_center': _center,
            'p_id': id,
            'p_title': title.toJson(),
            'p_body': body.toJson(),
            'p_children': childIds,
          }))!
          as String;

  Future<void> publishAnnouncement(String id) =>
      _rpc('staff_comm_publish_announcement', {'p_id': id});

  Future<void> withdrawAnnouncement(String id) =>
      _rpc('staff_comm_withdraw_announcement', {'p_id': id});

  Future<void> proposeAppointment(
    String childId, {
    CommAppointment? replacing,
    required DateTime startsAt,
    required int durationMin,
    required AppointmentPlace place,
    required AppointmentPurpose purpose,
    String? note,
  }) => _rpc('staff_comm_propose_appointment', {
    'p_id': replacing?.id,
    'p_version': replacing?.version,
    'p_child': childId,
    'p_starts_at': startsAt.toUtc().toIso8601String(),
    'p_duration': durationMin,
    'p_place': place.wire,
    'p_purpose': purpose.wire,
    'p_note': note,
  });

  Future<void> cancelAppointment(String id) =>
      _rpc('staff_comm_cancel_appointment', {'p_id': id});

  Future<void> shareDocument({
    String? childId,
    required LocalizedText title,
    required PickedFile file,
  }) async {
    final announced = _object(
      await _rpc('staff_comm_new_document', {
        'p_center': _center,
        'p_child': childId,
        'p_title': title.toJson(),
        'p_mime_type': file.mimeType,
        'p_size': file.bytes.length,
      }),
    );
    await _call(
      () => _db.storage
          .from(_bucket)
          .uploadBinary(
            announced['path']! as String,
            file.bytes,
            fileOptions: FileOptions(contentType: file.mimeType),
          ),
    );
    await _rpc('staff_comm_confirm_document', {'p_id': announced['id']});
  }

  Future<void> withdrawDocument(String id) =>
      _rpc('staff_comm_withdraw_document', {'p_id': id});

  Future<Uri?> documentLink(StaffDocument document) => _call(
    () async => Uri.parse(
      await _db.storage.from(_bucket).createSignedUrl(document.filePath, 60),
    ),
  );

  Future<String> saveForm({
    String? id,
    String? childId,
    required LocalizedText title,
    LocalizedText? intro,
    required List<CommQuestion> questions,
  }) async =>
      (await _rpc('staff_comm_save_form', {
            'p_center': _center,
            'p_id': id,
            'p_child': childId,
            'p_title': title.toJson(),
            'p_intro': intro?.toJson(),
            'p_questions': [for (final q in questions) q.toJson()],
          }))!
          as String;

  Future<void> publishForm(String id) =>
      _rpc('staff_comm_publish_form', {'p_id': id});

  Future<void> withdrawForm(String id) =>
      _rpc('staff_comm_withdraw_form', {'p_id': id});

  Future<List<StaffFormAnswers>> formAnswers(
    String formId, {
    AccessPurpose? purpose,
  }) async => [
    for (final a
        in (await _rpc('staff_comm_form_answers', {
              'p_form': formId,
              'p_purpose': purpose?.purpose.code,
              'p_purpose_note': purpose?.note,
            }))!
            as List<Object?>)
      StaffFormAnswers.fromJson(_object(a)),
  ];
}
