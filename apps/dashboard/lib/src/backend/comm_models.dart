import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:flutter/foundation.dart';

/// Contact with families (W12, BK-030, D81): the answers of the RPCs
/// `staff_comm_*` of `20261222220000_communication.sql` and
/// `20261223110000_admin_answers_families.sql`. The `toString`
/// methods print no text and no name (NFR-PRIV-04).

/// A child whose family the signed-in person may contact.
@immutable
class CommChild {
  const CommChild({
    required this.id,
    required this.name,
    required this.assigned,
    required this.open,
  });

  factory CommChild.fromJson(Map<String, Object?> json) => CommChild(
    id: json['id']! as String,
    name: json['name']! as String,
    assigned: json['assigned'] == true,
    open: json['open'] == true,
  );

  final String id;
  final String name;

  /// Assigned to the signed-in specialist: opens the conversation without a
  /// purpose.
  final bool assigned;

  /// Active consent: without it nothing new is sent about the child.
  final bool open;
}

/// The state of a conversation, without its texts.
@immutable
class CommThreadInfo {
  const CommThreadInfo({
    required this.childId,
    required this.lastAt,
    required this.lastFromStaff,
    required this.unread,
  });

  factory CommThreadInfo.fromJson(Map<String, Object?> json) => CommThreadInfo(
    childId: json['childId']! as String,
    lastAt: _time(json['lastAt'])!,
    lastFromStaff: json['lastFromStaff'] == true,
    unread: (json['unread']! as num).toInt(),
  );

  final String childId;
  final DateTime lastAt;
  final bool lastFromStaff;
  final int unread;

  /// The family wrote last: it waits for an answer.
  bool get waiting => !lastFromStaff;
}

@immutable
class StaffMessage {
  const StaffMessage({
    required this.id,
    required this.mine,
    required this.fromStaff,
    required this.sender,
    required this.body,
    required this.createdAt,
    this.fromAdministration = false,
  });

  factory StaffMessage.fromJson(Map<String, Object?> json) => StaffMessage(
    id: json['id']! as String,
    mine: json['mine'] == true,
    fromStaff: json['fromStaff'] == true,
    fromAdministration: json['fromAdministration'] == true,
    sender: json['sender']! as String,
    body: json['body']! as String,
    createdAt: _time(json['createdAt'])!,
  );

  final String id;
  final bool mine;
  final bool fromStaff;

  /// Written by an admin who is not assigned to the child (D83).
  final bool fromAdministration;
  final String sender;
  final String body;
  final DateTime createdAt;

  @override
  String toString() => 'StaffMessage($id)';
}

/// The conversation about one child, newest first.
@immutable
class StaffThread {
  const StaffThread({required this.messages, this.blocked = false});

  factory StaffThread.fromJson(Map<String, Object?> json) => StaffThread(
    messages: _list(json['messages'], StaffMessage.fromJson),
    blocked: json['blocked'] != null,
  );

  final List<StaffMessage> messages;

  /// No consent, or the child is not active.
  final bool blocked;
}

@immutable
class StaffAnnouncement {
  const StaffAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.status,
    required this.childIds,
    required this.at,
    required this.readCount,
    required this.mayManage,
  });

  factory StaffAnnouncement.fromJson(Map<String, Object?> json) =>
      StaffAnnouncement(
        id: json['id']! as String,
        title: LocalizedText.fromJson(json['title']),
        body: LocalizedText.fromJson(json['body']),
        status: CommPublishStatus.fromWire(json['status']),
        childIds: json['audience'] == 'all'
            ? const []
            : (json['childIds']! as List<Object?>).cast<String>(),
        at: _time(json['at'])!,
        readCount: (json['readCount']! as num).toInt(),
        mayManage: json['mayManage'] == true,
      );

  final String id;
  final LocalizedText title;
  final LocalizedText body;
  final CommPublishStatus status;

  /// Empty = all families.
  final List<String> childIds;
  final DateTime at;
  final int readCount;
  final bool mayManage;

  @override
  String toString() => 'StaffAnnouncement($id)';
}

@immutable
class StaffAppointment {
  const StaffAppointment(this.childId, this.appointment);

  factory StaffAppointment.fromJson(Map<String, Object?> json) =>
      StaffAppointment(
        json['childId']! as String,
        CommAppointment.fromJson(json),
      );

  final String childId;
  final CommAppointment appointment;
}

@immutable
class StaffDocument {
  const StaffDocument({
    required this.id,
    required this.childId,
    required this.title,
    required this.mimeType,
    required this.sizeBytes,
    required this.filePath,
    required this.withdrawn,
    required this.at,
    required this.readCount,
    required this.mayManage,
  });

  factory StaffDocument.fromJson(Map<String, Object?> json) => StaffDocument(
    id: json['id']! as String,
    childId: json['childId'] as String?,
    title: LocalizedText.fromJson(json['title']),
    mimeType: json['mimeType']! as String,
    sizeBytes: (json['sizeBytes']! as num).toInt(),
    filePath: json['filePath']! as String,
    withdrawn: json['status'] == 'withdrawn',
    at: _time(json['at'])!,
    readCount: (json['readCount']! as num).toInt(),
    mayManage: json['mayManage'] == true,
  );

  final String id;

  /// Null = all families.
  final String? childId;
  final LocalizedText title;
  final String mimeType;
  final int sizeBytes;
  final String filePath;
  final bool withdrawn;
  final DateTime at;
  final int readCount;
  final bool mayManage;

  @override
  String toString() => 'StaffDocument($id)';
}

@immutable
class StaffForm {
  const StaffForm({
    required this.id,
    required this.childId,
    required this.title,
    required this.intro,
    required this.questions,
    required this.status,
    required this.at,
    required this.answerCount,
    required this.mayManage,
  });

  factory StaffForm.fromJson(Map<String, Object?> json) => StaffForm(
    id: json['id']! as String,
    childId: json['childId'] as String?,
    title: LocalizedText.fromJson(json['title']),
    intro: json['intro'] == null ? null : LocalizedText.fromJson(json['intro']),
    questions: CommQuestion.listFromJson(json['questions']),
    status: CommPublishStatus.fromWire(json['status']),
    at: _time(json['at'])!,
    answerCount: (json['answerCount']! as num).toInt(),
    mayManage: json['mayManage'] == true,
  );

  final String id;

  /// Null = all families.
  final String? childId;
  final LocalizedText title;
  final LocalizedText? intro;
  final List<CommQuestion> questions;
  final CommPublishStatus status;
  final DateTime at;
  final int answerCount;
  final bool mayManage;

  @override
  String toString() => 'StaffForm($id)';
}

/// The answers of one family.
@immutable
class StaffFormAnswers {
  const StaffFormAnswers({
    required this.childName,
    required this.answers,
    required this.submittedAt,
  });

  factory StaffFormAnswers.fromJson(Map<String, Object?> json) =>
      StaffFormAnswers(
        childName: json['childName']! as String,
        answers: (json['answers']! as Map).cast<String, Object?>(),
        submittedAt: _time(json['submittedAt'])!,
      );

  final String childName;
  final Map<String, Object?> answers;
  final DateTime submittedAt;
}

/// Everything of W12 the signed-in person may see. Messages and answers
/// are read one by one, so an admin gives a purpose first (D41).
@immutable
class StaffComm {
  const StaffComm({
    required this.children,
    required this.threads,
    required this.announcements,
    required this.appointments,
    required this.documents,
    required this.forms,
  });

  factory StaffComm.fromJson(Map<String, Object?> json) => StaffComm(
    children: _list(json['children'], CommChild.fromJson),
    threads: _list(json['threads'], CommThreadInfo.fromJson),
    announcements: _list(json['announcements'], StaffAnnouncement.fromJson),
    appointments: _list(json['appointments'], StaffAppointment.fromJson),
    documents: _list(json['documents'], StaffDocument.fromJson),
    forms: _list(json['forms'], StaffForm.fromJson),
  );

  final List<CommChild> children;
  final List<CommThreadInfo> threads;
  final List<StaffAnnouncement> announcements;
  final List<StaffAppointment> appointments;
  final List<StaffDocument> documents;
  final List<StaffForm> forms;

  /// Null for a child who is not active any more.
  String? childName(String id) {
    for (final c in children) {
      if (c.id == id) return c.name;
    }
    return null;
  }

  CommThreadInfo? thread(String childId) {
    for (final t in threads) {
      if (t.childId == childId) return t;
    }
    return null;
  }
}

/// A file picked in the browser. Its name is not sent: it may hold a
/// person's name.
@immutable
class PickedFile {
  const PickedFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
    required this.size,
  });

  final String name;
  final String mimeType;

  /// Empty when the file is too large to be read.
  final Uint8List bytes;
  final int size;

  bool get typeAllowed => CommLimits.fileTypes.containsValue(mimeType);
  bool get sizeAllowed =>
      size > 0 && size <= CommLimits.fileBytes && bytes.length == size;
}

DateTime? _time(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

List<T> _list<T>(Object? json, T Function(Map<String, Object?>) read) => [
  for (final e in json! as List<Object?>)
    read((e! as Map).cast<String, Object?>()),
];
