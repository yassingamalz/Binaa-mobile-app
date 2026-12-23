/// What P06 shows for one child (BK-030, D81): the answer of the RPC
/// `guardian_comm_overview`. The `toString` methods print no text and no
/// name (NFR-PRIV-04).
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// Why the parent cannot send anything about the child now.
enum CommBlocked {
  /// No active consent (not given, or withdrawn).
  consent,

  /// The child is not active at the center.
  inactive;

  static CommBlocked? fromWire(Object? v) => switch (v) {
    'consent' => consent,
    'inactive' => inactive,
    _ => null,
  };
}

/// What can be marked as read.
enum CommReadKind {
  announcement('announcement'),
  message('message'),
  appointment('appointment'),
  document('document');

  const CommReadKind(this.wire);

  final String wire;
}

@immutable
class CommMessage {
  const CommMessage({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.mine,
    required this.fromStaff,
    required this.read,
    this.fromAdministration = false,
    this.sender,
  });

  factory CommMessage.fromJson(Map<String, Object?> json) => CommMessage(
    id: json['id']! as String,
    body: json['body']! as String,
    createdAt: DateTime.parse(json['createdAt']! as String).toUtc(),
    mine: json['mine'] == true,
    fromStaff: json['fromStaff'] == true,
    fromAdministration: json['fromAdministration'] == true,
    read: json['read'] == true,
    sender: json['sender'] as String?,
  );

  final String id;
  final String body;
  final DateTime createdAt;
  final bool mine;
  final bool fromStaff;
  final bool read;

  /// Answer of the administration of the center (D83); [sender] is null.
  final bool fromAdministration;

  /// Name of the specialist; null for another guardian.
  final String? sender;

  @override
  String toString() => 'CommMessage($id)';
}

@immutable
class CommAnnouncement {
  const CommAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.publishedAt,
    required this.read,
  });

  factory CommAnnouncement.fromJson(Map<String, Object?> json) =>
      CommAnnouncement(
        id: json['id']! as String,
        title: LocalizedText.fromJson(json['title']),
        body: LocalizedText.fromJson(json['body']),
        publishedAt: DateTime.parse(json['publishedAt']! as String).toUtc(),
        read: json['read'] == true,
      );

  final String id;
  final LocalizedText title;
  final LocalizedText body;
  final DateTime publishedAt;
  final bool read;

  @override
  String toString() => 'CommAnnouncement($id)';
}

@immutable
class CommDocument {
  const CommDocument({
    required this.id,
    required this.title,
    required this.mimeType,
    required this.sizeBytes,
    required this.filePath,
    required this.sharedAt,
    required this.read,
  });

  factory CommDocument.fromJson(Map<String, Object?> json) => CommDocument(
    id: json['id']! as String,
    title: LocalizedText.fromJson(json['title']),
    mimeType: json['mimeType']! as String,
    sizeBytes: (json['sizeBytes']! as num).toInt(),
    filePath: json['filePath']! as String,
    sharedAt: DateTime.parse(json['sharedAt']! as String).toUtc(),
    read: json['read'] == true,
  );

  final String id;
  final LocalizedText title;
  final String mimeType;
  final int sizeBytes;
  final String filePath;
  final DateTime sharedAt;
  final bool read;

  @override
  String toString() => 'CommDocument($id)';
}

@immutable
class CommForm {
  const CommForm({
    required this.id,
    required this.title,
    required this.questions,
    this.intro,
    this.answers,
    this.submittedAt,
  });

  factory CommForm.fromJson(Map<String, Object?> json) => CommForm(
    id: json['id']! as String,
    title: LocalizedText.fromJson(json['title']),
    intro: json['intro'] == null ? null : LocalizedText.fromJson(json['intro']),
    questions: CommQuestion.listFromJson(json['questions']),
    answers: (json['answers'] as Map?)?.cast<String, Object?>(),
    submittedAt: json['submittedAt'] == null
        ? null
        : DateTime.parse(json['submittedAt']! as String).toUtc(),
  );

  final String id;
  final LocalizedText title;
  final LocalizedText? intro;
  final List<CommQuestion> questions;

  /// Null while nobody of the family filled it in.
  final Map<String, Object?>? answers;
  final DateTime? submittedAt;

  bool get isOpen => submittedAt == null;

  @override
  String toString() => 'CommForm($id)';
}

@immutable
class CommOverview {
  const CommOverview({
    required this.childRef,
    required this.json,
    this.blocked,
    this.readers = const [],
    this.administration = false,
    this.otherGuardians = false,
    this.messages = const [],
    this.announcements = const [],
    this.appointments = const [],
    this.documents = const [],
    this.forms = const [],
    this.fromCache = false,
  });

  /// Throws (a type error, [FormatException] or [ModelValidationException])
  /// when the answer has another shape.
  factory CommOverview.fromJson(
    Map<String, Object?> json, {
    bool fromCache = false,
  }) {
    List<T> list<T>(String key, T Function(Map<String, Object?>) read) => [
      for (final e in json[key]! as List<Object?>)
        read(e! as Map<String, Object?>),
    ];
    return CommOverview(
      childRef: json['childRef']! as String,
      json: json,
      blocked: CommBlocked.fromWire(json['blocked']),
      readers: (json['readers']! as List<Object?>).cast<String>(),
      administration: json['administration'] == true,
      otherGuardians: json['otherGuardians'] == true,
      messages: list('messages', CommMessage.fromJson),
      announcements: list('announcements', CommAnnouncement.fromJson),
      appointments: list('appointments', CommAppointment.fromJson),
      documents: list('documents', CommDocument.fromJson),
      forms: list('forms', CommForm.fromJson),
      fromCache: fromCache,
    );
  }

  final String childRef;

  /// The answer as it came, kept (encrypted) for reading offline.
  final Map<String, Object?> json;
  final CommBlocked? blocked;

  /// Names of the assigned specialists.
  final List<String> readers;

  /// The administration of the center can answer too (D83).
  final bool administration;
  final bool otherGuardians;

  /// Newest first.
  final List<CommMessage> messages;
  final List<CommAnnouncement> announcements;

  /// By time.
  final List<CommAppointment> appointments;
  final List<CommDocument> documents;
  final List<CommForm> forms;
  final bool fromCache;

  /// Whether anybody at the center can answer a message.
  bool get canBeAnswered => readers.isNotEmpty || administration;

  int get unreadMessages => messages.where((m) => !m.read).length;
  int get unreadAnnouncements => announcements.where((a) => !a.read).length;

  /// Unread documents and forms still to fill in.
  int get openDocuments =>
      documents.where((d) => !d.read).length +
      forms.where((f) => f.isOpen).length;

  /// Proposed appointments the family has not answered.
  int waitingAppointments(DateTime now) => appointments
      .where((a) => a.status == AppointmentStatus.proposed && a.isUpcoming(now))
      .length;

  CommForm? form(String id) {
    for (final f in forms) {
      if (f.id == id) return f;
    }
    return null;
  }

  @override
  String toString() => 'CommOverview($childRef)';
}
