import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:test/test.dart';

/// Wire values copied from docs/11-database-model.md (Postgres enums and
/// check constraints). A failing test here means the Dart enum and the
/// database no longer agree.
void main() {
  void expectWire<T extends WireEnum>(
    List<T> values,
    List<String> expected,
    T Function(Object?) fromWire,
  ) {
    expect(values.map((v) => v.wire).toList(), expected);
    for (final v in values) {
      expect(fromWire(v.wire), v);
    }
    expect(
      () => fromWire('not_a_value'),
      throwsA(isA<ModelValidationException>()),
    );
    expect(() => fromWire(null), throwsA(isA<ModelValidationException>()));
  }

  test('source (result_source)', () {
    expectWire(ResultSource.values, [
      'game',
      'specialist_observation',
      'parent_report',
    ], ResultSource.fromWire);
  });

  test('context (play_context)', () {
    expectWire(PlayContext.values, [
      'home',
      'center_session',
    ], PlayContext.fromWire);
  });

  test('observation context', () {
    expectWire(ObservationContext.values, [
      'center_session',
      'home',
      'other',
    ], ObservationContext.fromWire);
  });

  test('app_role', () {
    expectWire(AppRole.values, [
      'admin',
      'specialist',
      'guardian',
    ], AppRole.fromWire);
  });

  test('activity topic (BK-143)', () {
    expectWire(ActivityTopic.values, [
      'animals',
      'animal_life',
      'birds',
      'transport',
      'home',
      'food',
      'colours_shapes',
      'relations',
      'around_us',
    ], ActivityTopic.fromWire);
    expect(ActivityTopic.tryFromWire('birds'), ActivityTopic.birds);
    expect(ActivityTopic.tryFromWire('from_later'), isNull);
    expect(ActivityTopic.tryFromWire(null), isNull);
  });

  test('review_status', () {
    expectWire(ReviewStatus.values, [
      'draft',
      'in_review',
      'changes_requested',
      'approved',
      'published',
      'retired',
    ], ReviewStatus.fromWire);
  });

  test('assignment_place, assignment_status, kind, difficulty_mode', () {
    expectWire(AssignmentPlace.values, [
      'center',
      'home',
      'both',
    ], AssignmentPlace.fromWire);
    expectWire(AssignmentStatus.values, [
      'active',
      'paused',
      'ended',
      'replaced',
    ], AssignmentStatus.fromWire);
    expectWire(AssignmentKind.values, [
      'activity',
      'offscreen_task',
    ], AssignmentKind.fromWire);
    expectWire(DifficultyMode.values, [
      'fixed',
      'recommend',
      'auto_within_bounds',
    ], DifficultyMode.fromWire);
  });

  test('plan and goal states', () {
    expectWire(PlanStatus.values, [
      'draft',
      'active',
      'closed',
    ], PlanStatus.fromWire);
    expectWire(GoalCriteriaState.values, [
      'not_set',
      'set',
    ], GoalCriteriaState.fromWire);
    expectWire(GoalStatus.values, [
      'active',
      'criteria_met_pending_review',
      'closed',
    ], GoalStatus.fromWire);
  });

  test('child, locale, numerals, skills', () {
    expectWire(ChildStatus.values, [
      'active',
      'deactivated',
      'deletion_pending',
      'anonymised',
    ], ChildStatus.fromWire);
    expectWire(ContentLocale.values, ['ar', 'en'], ContentLocale.fromWire);
    expectWire(NumeralStyle.values, [
      'western',
      'eastern_arabic',
    ], NumeralStyle.fromWire);
    expectWire(SkillStatus.values, [
      'active',
      'deprecated',
    ], SkillStatus.fromWire);
    expectWire(SkillRole.values, ['primary', 'secondary'], SkillRole.fromWire);
  });

  test('events, trials, parent reports, observations', () {
    expectWire(ResultEventType.values, [
      'activity_started',
      'trial_result',
      'hint_shown',
      'adult_assist',
      'difficulty_recommendation',
      'activity_ended',
    ], ResultEventType.fromWire);
    expectWire(TrialOutcome.values, [
      'correct',
      'incorrect',
      'timed_out',
      'modelled',
    ], TrialOutcome.fromWire);
    expectWire(ParentReportOutcome.values, [
      'done',
      'not_done',
    ], ParentReportOutcome.fromWire);
    expectWire(HomeFeedbackAnswer.values, [
      'liked',
      'tired',
      'too_easy',
      'too_difficult',
      'needed_help',
    ], HomeFeedbackAnswer.fromWire);
    expect(
      HomeFeedbackAnswer.parseAll(['needed_help', 'liked', 'from_later']),
      {HomeFeedbackAnswer.liked, HomeFeedbackAnswer.neededHelp},
    );
    expect(HomeFeedbackAnswer.parseAll(null), isEmpty);
    expectWire(ObservationVisibility.values, [
      'private',
      'releasable',
    ], ObservationVisibility.fromWire);
  });

  group('ClientRole', () {
    test('four roles, child on device is not a database principal', () {
      expect(ClientRole.values.map((r) => r.wire).toList(), [
        'admin',
        'specialist',
        'guardian',
        'child_on_device',
      ]);
      expect(ClientRole.childOnDevice.appRole, isNull);
      expect(ClientRole.childOnDevice.isDatabasePrincipal, isFalse);
      for (final role in AppRole.values) {
        final client = ClientRole.fromAppRole(role);
        expect(client.appRole, role);
        expect(client.wire, role.wire);
        expect(ClientRole.fromWire(client.wire), client);
      }
      expect(() => ClientRole.fromWire('child'), throwsFormatException);
    });
  });
}
