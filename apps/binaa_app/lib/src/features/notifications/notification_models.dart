/// Guardian notifications A08 (BK-087; docs/08 FR-NT-02 – FR-NT-04).
///
/// A notification holds codes and IDs only: kind, child reference, target.
/// The words come from ARB keys in the app, so neither the list nor a phone
/// preview can carry a child's name or a result (FR-NT-03). Notifications
/// go to guardians only, never to the child, and are never engagement
/// nudges (FR-NT-04). The `toString` methods print no names (NFR-PRIV-04).
library;

import 'package:flutter/foundation.dart';

/// What happened (the server writes the same codes, see
/// `20261221800002_guardian_notifications.sql` and
/// `20261222220001_communication_notify_retention.sql`).
enum NotificationKind {
  /// A new home activity was assigned (opens P02).
  homeActivity('home_activity'),

  /// The active plan has a new version (opens P02).
  planChanged('plan_changed'),

  /// A recommendation or a note was released (opens P04).
  noteShared('note_shared'),

  /// A skill summary or goal progress was released (opens P03).
  progressShared('progress_shared'),

  /// The center published an announcement (opens P06 announcements, BK-030).
  announcement('announcement'),

  /// A message of the child's specialist (opens P06 messages).
  message('message'),

  /// An appointment was proposed, moved or cancelled (P06 appointments).
  appointment('appointment'),

  /// A document or a form was shared (P06 documents).
  document('document');

  const NotificationKind(this.wire);

  final String wire;

  static NotificationKind? fromWire(Object? value) {
    for (final k in values) {
      if (k.wire == value) return k;
    }
    return null;
  }
}

/// One notification of the guardian's list.
@immutable
class GuardianNotification {
  const GuardianNotification({
    required this.id,
    required this.childRef,
    required this.kind,
    required this.createdAt,
    this.targetId,
    this.read = false,
  });

  static GuardianNotification? fromJson(Object? json) {
    if (json is! Map || json['id'] is! String || json['childRef'] is! String) {
      return null;
    }
    final kind = NotificationKind.fromWire(json['kind']);
    final at = DateTime.tryParse('${json['createdAt']}');
    if (kind == null || at == null) return null;
    return GuardianNotification(
      id: json['id'] as String,
      childRef: json['childRef'] as String,
      kind: kind,
      createdAt: at,
      targetId: json['targetId'] as String?,
      read: json['read'] == true,
    );
  }

  final String id;
  final String childRef;
  final NotificationKind kind;
  final DateTime createdAt;
  final String? targetId;
  final bool read;

  GuardianNotification markedRead() => GuardianNotification(
    id: id,
    childRef: childRef,
    kind: kind,
    createdAt: createdAt,
    targetId: targetId,
    read: true,
  );

  @override
  String toString() => 'GuardianNotification($id, ${kind.wire}, read: $read)';
}

/// A time of day in minutes after midnight (local time of the phone).
@immutable
class DayTime {
  const DayTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Reads `HH:MM`; null for anything else.
  static DayTime? parse(Object? value) {
    final m = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch('$value');
    if (m == null) return null;
    return DayTime(int.parse(m.group(1)!), int.parse(m.group(2)!));
  }

  final int hour;
  final int minute;

  int get minutes => hour * 60 + minute;

  /// `HH:MM`, western digits.
  String get wire =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is DayTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => wire;
}

/// What a guardian wants to hear about, phone alerts and quiet hours.
/// Defaults **[Assumption – pending D30/D7]**: every kind on, phone alerts
/// off, quiet hours 20:00 – 08:00.
@immutable
class NotificationPrefs {
  const NotificationPrefs({
    this.homeActivities = true,
    this.planChanges = true,
    this.notesShared = true,
    this.progressShared = true,
    this.centerContact = true,
    this.pushEnabled = false,
    this.quietEnabled = true,
    this.quietStart = const DayTime(20, 0),
    this.quietEnd = const DayTime(8, 0),
  });

  static NotificationPrefs fromJson(Map<Object?, Object?> json) {
    const d = NotificationPrefs();
    bool b(String key, bool fallback) =>
        json[key] is bool ? json[key]! as bool : fallback;
    return NotificationPrefs(
      homeActivities: b('homeActivities', d.homeActivities),
      planChanges: b('planChanges', d.planChanges),
      notesShared: b('notesShared', d.notesShared),
      progressShared: b('progressShared', d.progressShared),
      centerContact: b('centerContact', d.centerContact),
      pushEnabled: b('pushEnabled', d.pushEnabled),
      quietEnabled: b('quietEnabled', d.quietEnabled),
      quietStart: DayTime.parse(json['quietStart']) ?? d.quietStart,
      quietEnd: DayTime.parse(json['quietEnd']) ?? d.quietEnd,
    );
  }

  final bool homeActivities;
  final bool planChanges;
  final bool notesShared;
  final bool progressShared;

  /// Announcements, messages, appointments and documents (BK-030).
  final bool centerContact;

  /// Phone alerts wanted (delivery waits for D30/D7).
  final bool pushEnabled;
  final bool quietEnabled;
  final DayTime quietStart;
  final DayTime quietEnd;

  /// Whether the guardian wants to hear about [kind].
  bool wants(NotificationKind kind) => switch (kind) {
    NotificationKind.homeActivity => homeActivities,
    NotificationKind.planChanged => planChanges,
    NotificationKind.noteShared => notesShared,
    NotificationKind.progressShared => progressShared,
    NotificationKind.announcement ||
    NotificationKind.message ||
    NotificationKind.appointment ||
    NotificationKind.document => centerContact,
  };

  /// Whether [local] (phone time) falls in the quiet hours. Hours may
  /// cross midnight (20:00 – 08:00).
  bool isQuiet(DateTime local) {
    if (!quietEnabled || quietStart == quietEnd) return false;
    final m = local.hour * 60 + local.minute;
    final s = quietStart.minutes;
    final e = quietEnd.minutes;
    return s < e ? (m >= s && m < e) : (m >= s || m < e);
  }

  /// End of the quiet hours that contain [local].
  DateTime quietEndAfter(DateTime local) {
    var end = DateTime(
      local.year,
      local.month,
      local.day,
      quietEnd.hour,
      quietEnd.minute,
    );
    if (!end.isAfter(local)) end = end.add(const Duration(days: 1));
    return end;
  }

  bool get validQuietHours => quietStart != quietEnd;

  NotificationPrefs copyWith({
    bool? homeActivities,
    bool? planChanges,
    bool? notesShared,
    bool? progressShared,
    bool? centerContact,
    bool? pushEnabled,
    bool? quietEnabled,
    DayTime? quietStart,
    DayTime? quietEnd,
  }) => NotificationPrefs(
    homeActivities: homeActivities ?? this.homeActivities,
    planChanges: planChanges ?? this.planChanges,
    notesShared: notesShared ?? this.notesShared,
    progressShared: progressShared ?? this.progressShared,
    centerContact: centerContact ?? this.centerContact,
    pushEnabled: pushEnabled ?? this.pushEnabled,
    quietEnabled: quietEnabled ?? this.quietEnabled,
    quietStart: quietStart ?? this.quietStart,
    quietEnd: quietEnd ?? this.quietEnd,
  );

  Map<String, Object?> toJson() => {
    'homeActivities': homeActivities,
    'planChanges': planChanges,
    'notesShared': notesShared,
    'progressShared': progressShared,
    'centerContact': centerContact,
    'pushEnabled': pushEnabled,
    'quietEnabled': quietEnabled,
    'quietStart': quietStart.wire,
    'quietEnd': quietEnd.wire,
  };

  @override
  bool operator ==(Object other) =>
      other is NotificationPrefs && mapEquals(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);
}
