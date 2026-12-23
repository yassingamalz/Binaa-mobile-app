import 'dart:math';

import 'enums.dart';
import 'exceptions.dart';
import 'localized_text.dart';

/// Shared values of the communication module (BK-030, D81): the parent area
/// P06 and the dashboard page W12 read the same answers of the RPCs of
/// `20261222220000_communication.sql` and
/// `20261223110000_admin_answers_families.sql`. No `toString` prints a text.

/// Limits checked by the server; the forms use them to help while typing.
abstract final class CommLimits {
  static const int message = 2000;
  static const int title = 120;
  static const int announcement = 4000;
  static const int formIntro = 1000;
  static const int question = 300;
  static const int option = 120;
  static const int answer = 500;
  static const int note = 300;
  static const int questions = 20;
  static const int minOptions = 2;
  static const int maxOptions = 8;

  /// 10 MB **[Suggestion]**.
  static const int fileBytes = 10485760;

  /// File types a family can open: MIME type by file extension.
  static const Map<String, String> fileTypes = {
    'pdf': 'application/pdf',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
  };
}

T _parse<T extends WireEnum>(List<T> values, Object? wire, String type) {
  for (final v in values) {
    if (v.wire == wire) return v;
  }
  throw ModelValidationException(type, 'value', 'unknown value');
}

DateTime _time(Object? v, String field) {
  final t = v is String ? DateTime.tryParse(v) : null;
  if (t == null) {
    throw ModelValidationException('communication', field, 'expected a time');
  }
  return t.toUtc();
}

/// [text] in [languageCode], else in the other language: families and staff
/// always see something (D81).
String commText(LocalizedText text, String languageCode) {
  final wanted =
      text[languageCode == 'en' ? ContentLocale.en : ContentLocale.ar];
  return wanted ?? text.values.values.first;
}

/// The two typed texts as a [LocalizedText]; null when both are empty.
LocalizedText? commTextFrom({required String ar, required String en}) {
  final values = {
    if (ar.trim().isNotEmpty) ContentLocale.ar: ar.trim(),
    if (en.trim().isNotEmpty) ContentLocale.en: en.trim(),
  };
  return values.isEmpty ? null : LocalizedText(values);
}

/// Life of an announcement or a form.
enum CommPublishStatus implements WireEnum {
  draft('draft'),
  published('published'),
  withdrawn('withdrawn');

  const CommPublishStatus(this.wire);

  @override
  final String wire;

  static CommPublishStatus fromWire(Object? v) =>
      _parse(values, v, 'CommPublishStatus');
}

enum AppointmentStatus implements WireEnum {
  proposed('proposed'),
  confirmed('confirmed'),
  changeRequested('change_requested'),
  cancelled('cancelled');

  const AppointmentStatus(this.wire);

  @override
  final String wire;
}

enum AppointmentPlace implements WireEnum {
  center('center'),
  phone('phone'),
  video('video');

  const AppointmentPlace(this.wire);

  @override
  final String wire;
}

enum AppointmentPurpose implements WireEnum {
  session('session'),
  followUp('follow_up'),
  assessment('assessment'),
  parentMeeting('parent_meeting'),
  other('other');

  const AppointmentPurpose(this.wire);

  @override
  final String wire;
}

/// Why a family asks for another time (fixed choices).
enum AppointmentChangeReason implements WireEnum {
  otherDay('other_day'),
  otherTime('other_time'),
  otherPlace('other_place'),
  notNeeded('not_needed');

  const AppointmentChangeReason(this.wire);

  @override
  final String wire;
}

/// One appointment of a child.
final class CommAppointment {
  const CommAppointment({
    required this.id,
    required this.version,
    required this.startsAt,
    required this.durationMin,
    required this.place,
    required this.purpose,
    required this.status,
    this.note,
    this.changeReason,
    this.changeNote,
  });

  factory CommAppointment.fromJson(Map<String, Object?> json) =>
      CommAppointment(
        id: json['id']! as String,
        version: (json['version']! as num).toInt(),
        startsAt: _time(json['startsAt'], 'startsAt'),
        durationMin: (json['durationMin']! as num).toInt(),
        place: _parse(AppointmentPlace.values, json['place'], 'place'),
        purpose: _parse(AppointmentPurpose.values, json['purpose'], 'purpose'),
        status: _parse(AppointmentStatus.values, json['status'], 'status'),
        note: json['note'] as String?,
        changeReason: json['changeReason'] == null
            ? null
            : _parse(
                AppointmentChangeReason.values,
                json['changeReason'],
                'changeReason',
              ),
        changeNote: json['changeNote'] as String?,
      );

  final String id;

  /// Grows with every change; an answer names the version it is for.
  final int version;

  /// UTC.
  final DateTime startsAt;
  final int durationMin;
  final AppointmentPlace place;
  final AppointmentPurpose purpose;
  final AppointmentStatus status;
  final String? note;
  final AppointmentChangeReason? changeReason;
  final String? changeNote;

  /// Still to come and not cancelled.
  bool isUpcoming(DateTime now) =>
      status != AppointmentStatus.cancelled && startsAt.isAfter(now);

  Map<String, Object?> toJson() => {
    'id': id,
    'version': version,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'durationMin': durationMin,
    'place': place.wire,
    'purpose': purpose.wire,
    'status': status.wire,
    'note': note,
    'changeReason': changeReason?.wire,
    'changeNote': changeNote,
  };

  @override
  String toString() => 'CommAppointment($id, ${status.wire})';
}

/// The fixed kinds of form questions (D81).
enum CommQuestionKind implements WireEnum {
  yesNo('yes_no'),
  oneChoice('one_choice'),
  shortText('short_text');

  const CommQuestionKind(this.wire);

  @override
  final String wire;
}

final class CommOption {
  const CommOption({required this.id, required this.text});

  final String id;
  final LocalizedText text;

  Map<String, Object?> toJson() => {'id': id, 'text': text.toJson()};
}

final class CommQuestion {
  const CommQuestion({
    required this.id,
    required this.kind,
    required this.text,
    this.required = true,
    this.options = const [],
  });

  factory CommQuestion.fromJson(Map<String, Object?> json) => CommQuestion(
    id: json['id']! as String,
    kind: _parse(CommQuestionKind.values, json['kind'], 'kind'),
    text: LocalizedText.fromJson(json['text']),
    required: json['required'] == true,
    options: [
      for (final o in (json['options'] as List<Object?>?) ?? const [])
        CommOption(
          id: (o! as Map<String, Object?>)['id']! as String,
          text: LocalizedText.fromJson((o as Map<String, Object?>)['text']),
        ),
    ],
  );

  static List<CommQuestion> listFromJson(Object? json) => [
    for (final q in json! as List<Object?>)
      CommQuestion.fromJson(q! as Map<String, Object?>),
  ];

  final String id;
  final CommQuestionKind kind;
  final LocalizedText text;
  final bool required;

  /// Only for [CommQuestionKind.oneChoice].
  final List<CommOption> options;

  /// Whether [answer] (true / false, an option id or a text) fits.
  bool accepts(Object? answer) => switch (kind) {
    _ when answer == null => !required,
    CommQuestionKind.yesNo => answer is bool,
    CommQuestionKind.oneChoice => options.any((o) => o.id == answer),
    CommQuestionKind.shortText =>
      answer is String &&
          answer.trim().isNotEmpty &&
          answer.length <= CommLimits.answer,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.wire,
    'text': text.toJson(),
    'required': required,
    if (kind == CommQuestionKind.oneChoice)
      'options': [for (final o in options) o.toJson()],
  };
}

/// A random (version 4) UUID made on the device.
String newCommId() {
  final r = Random.secure();
  String hex(int n) =>
      List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
  final variant = (8 + r.nextInt(4)).toRadixString(16);
  return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
}
