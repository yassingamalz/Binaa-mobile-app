import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:test/test.dart';

void main() {
  test('a missing language shows the other one', () {
    final ar = commTextFrom(ar: ' نص ', en: '')!;
    expect(commText(ar, 'en'), 'نص');
    expect(commText(ar, 'ar'), 'نص');
    expect(commTextFrom(ar: ' ', en: ''), isNull);
  });

  test('questions: round trip and accepted answers', () {
    final json = {
      'id': 'q1',
      'kind': 'one_choice',
      'text': {'en': 'When?'},
      'required': true,
      'options': [
        {
          'id': 'a',
          'text': {'en': 'A'},
        },
        {
          'id': 'b',
          'text': {'en': 'B'},
        },
      ],
    };
    final q = CommQuestion.fromJson(json);
    expect(q.toJson(), json);
    expect(q.accepts('a'), isTrue);
    expect(q.accepts('z'), isFalse);
    expect(q.accepts(null), isFalse);
    final text = CommQuestion(
      id: 'q2',
      kind: CommQuestionKind.shortText,
      text: q.text,
      required: false,
    );
    expect(text.accepts(null), isTrue);
    expect(text.accepts(' '), isFalse);
    expect(text.accepts('x' * 501), isFalse);
    expect(
      () => CommQuestion.fromJson({...json, 'kind': 'photo'}),
      throwsA(isA<ModelValidationException>()),
    );
  });

  test('appointments: round trip, upcoming, no text in toString', () {
    final a = CommAppointment(
      id: 'a1',
      version: 2,
      startsAt: DateTime.utc(2027, 2, 10, 9),
      durationMin: 45,
      place: AppointmentPlace.center,
      purpose: AppointmentPurpose.followUp,
      status: AppointmentStatus.changeRequested,
      note: 'Fictional',
      changeReason: AppointmentChangeReason.otherDay,
    );
    expect(CommAppointment.fromJson(a.toJson()).toJson(), a.toJson());
    expect(a.isUpcoming(DateTime.utc(2027, 2, 9)), isTrue);
    expect(a.isUpcoming(DateTime.utc(2027, 2, 11)), isFalse);
    expect('$a', isNot(contains('Fictional')));
  });
}
