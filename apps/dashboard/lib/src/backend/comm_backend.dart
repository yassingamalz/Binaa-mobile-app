import 'package:binaa_core_models/binaa_core_models.dart';

import 'comm_models.dart';
import 'models.dart';

/// Contact with families (W12, BK-030, D81). The rules live in the
/// database: admins address all families or any child, specialists only
/// their assigned children; whatever is bound to a child needs an active
/// consent.
abstract interface class CommBackend {
  Future<StaffComm> commOverview();

  /// Unread messages of the assigned children (badge of the menu).
  Future<int> commUnread();

  /// Conversations of the center in which the family wrote last (badge of
  /// the menu for admins, D83): a number only.
  Future<int> commWaiting();

  /// The conversation of a child; marks it as read for an assigned
  /// specialist. Admins must give a [purpose] (D41).
  Future<StaffThread> commThread(String childId, {AccessPurpose? purpose});

  /// Assigned specialists, and admins as the administration of the center
  /// (D83). [id] is made once per message, so sending again stores it once.
  Future<void> sendCommMessage(
    String childId, {
    required String id,
    required String body,
  });

  /// Creates ([id] null) or changes a draft; a withdrawn announcement
  /// becomes a draft again. Empty [childIds] = all families. Answers the id.
  Future<String> saveAnnouncement({
    String? id,
    required LocalizedText title,
    required LocalizedText body,
    required List<String> childIds,
  });

  Future<void> publishAnnouncement(String id);

  Future<void> withdrawAnnouncement(String id);

  /// Proposes an appointment, or with [replacing] a new time for it.
  Future<void> proposeAppointment(
    String childId, {
    CommAppointment? replacing,
    required DateTime startsAt,
    required int durationMin,
    required AppointmentPlace place,
    required AppointmentPurpose purpose,
    String? note,
  });

  Future<void> cancelAppointment(String id);

  /// Uploads [file] and shares it with the family of [childId] (null = all).
  Future<void> shareDocument({
    String? childId,
    required LocalizedText title,
    required PickedFile file,
  });

  Future<void> withdrawDocument(String id);

  /// A short-lived link to the file; null when there is none (demo).
  Future<Uri?> documentLink(StaffDocument document);

  /// Creates ([id] null) or changes a draft form. Answers the id.
  Future<String> saveForm({
    String? id,
    String? childId,
    required LocalizedText title,
    LocalizedText? intro,
    required List<CommQuestion> questions,
  });

  /// Afterwards the questions cannot be changed.
  Future<void> publishForm(String id);

  Future<void> withdrawForm(String id);

  /// Answers about the assigned children; admins need a [purpose] (D41).
  Future<List<StaffFormAnswers>> formAnswers(
    String formId, {
    AccessPurpose? purpose,
  });
}
