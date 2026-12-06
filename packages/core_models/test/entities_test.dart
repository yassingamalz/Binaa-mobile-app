import 'dart:convert';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:test/test.dart';

// Fictional data only (CLAUDE.md section 2).
const _center = 'c0000000-0000-4000-8000-000000000001';
const _child = 'c1000000-0000-4000-8000-000000000002';
const _specialist = '5a000000-0000-4000-8000-000000000003';
const _guardian = '6a000000-0000-4000-8000-000000000004';
const _plan = '7a000000-0000-4000-8000-000000000005';
const _goal = '8a000000-0000-4000-8000-000000000006';
const _assignment = '9a000000-0000-4000-8000-000000000007';
const _ts = '2027-01-15T09:30:00.250Z';

Map<String, Object?> _viaJson(Map<String, Object?> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, Object?>;

/// fromJson(toJson(x)) == x, directly and through a JSON string.
void expectRoundTrip<T>(
  T model,
  Map<String, Object?> Function(T) toJson,
  T Function(Map<String, Object?>) fromJson,
) {
  final again = fromJson(_viaJson(toJson(model)));
  expect(again, model);
  expect(again.hashCode, model.hashCode);
  expect(fromJson(toJson(model)), model);
}

void expectInvalid(void Function() build, String field) {
  expect(
    build,
    throwsA(
      isA<ModelValidationException>().having((e) => e.field, 'field', field),
    ),
  );
}

Map<String, Object?> childRow() => {
  'id': _child,
  'center_id': _center,
  'display_name': 'ZZ_TEST_NAME',
  'birth_year': 2020,
  'birth_month': 5,
  'content_locale': 'ar',
  'status': 'active',
  'admin_note': 'ZZ_TEST_NOTE',
  'created_by': _specialist,
  'created_at': _ts,
  'deactivated_at': null,
};

Map<String, Object?> assignmentRow() => {
  'id': _assignment,
  'center_id': _center,
  'child_id': _child,
  'plan_id': _plan,
  'goal_id': _goal,
  'skill_id': null,
  'kind': 'activity',
  'activity_id': 'ACT-MEM-0001',
  'activity_version': 3,
  'place': 'both',
  'frequency_per_week': 3,
  'days': [1, 3, 5],
  'order_index': 2,
  'overrides': {
    'engineParams': {'pairCount': 4},
  },
  'difficulty_mode': 'recommend',
  'difficulty_bounds': {
    'pairCount': [2, 6],
  },
  'difficulty_locked': false,
  'parent_guidance': {'ar': 'نص تجريبي', 'en': 'Sample guidance'},
  'status': 'active',
  'row_version': 1,
  'created_by': _specialist,
  'created_at': _ts,
  'updated_at': _ts,
};

void main() {
  group('Child', () {
    test('round trip and childRef', () {
      final child = Child.fromJson(childRow());
      expect(child.childRef, _child);
      expect(child.createdAt, DateTime.utc(2027, 1, 15, 9, 30, 0, 250));
      expectRoundTrip(child, (c) => c.toJson(), Child.fromJson);
    });

    test('DDL defaults apply when columns are absent', () {
      final child = Child.fromJson(
        childRow()
          ..remove('content_locale')
          ..remove('status'),
      );
      expect(child.contentLocale, ContentLocale.ar);
      expect(child.status, ChildStatus.active);
    });

    test('toString never contains the name or note', () {
      final text = Child.fromJson(childRow()).toString();
      expect(text, isNot(contains('ZZ_TEST_NAME')));
      expect(text, isNot(contains('ZZ_TEST_NOTE')));
    });

    test('validation errors do not echo free text', () {
      try {
        Child.fromJson(childRow()..['display_name'] = 42);
        fail('expected an exception');
      } on ModelValidationException catch (e) {
        expect(e.field, 'display_name');
      }
      expectInvalid(
        () => Child.fromJson(childRow()..['display_name'] = '  '),
        'display_name',
      );
      expectInvalid(
        () => Child.fromJson(childRow()..['birth_month'] = 13),
        'birth_month',
      );
      expectInvalid(
        () => Child.fromJson(childRow()..['content_locale'] = 'fr'),
        'content_locale',
      );
      expectInvalid(() => Child.fromJson(childRow()..['id'] = 'child-1'), 'id');
      expectInvalid(
        () => Child.fromJson(childRow()..remove('created_at')),
        'created_at',
      );
    });

    test('copyWith', () {
      final child = Child.fromJson(childRow());
      final changed = child.copyWith(status: ChildStatus.deactivated);
      expect(changed.status, ChildStatus.deactivated);
      expect(changed.id, child.id);
      expect(changed, isNot(child));
    });
  });

  group('Child settings', () {
    test('comfort settings: defaults, round trip, copyWith, range', () {
      final settings = ChildComfortSettings.fromJson({
        'child_id': _child,
        'center_id': _center,
        'updated_at': _ts,
      });
      expect(settings.soundOn, isTrue);
      expect(settings.soundVolume, 70);
      expect(settings.lowStimulation, isFalse);
      expectRoundTrip(
        settings.copyWith(lowStimulation: true, soundVolume: 40),
        (s) => s.toJson(),
        ChildComfortSettings.fromJson,
      );
      expectInvalid(() => settings.copyWith(soundVolume: 101), 'sound_volume');
    });

    test('accommodations round trip and numeral style', () {
      final acc = ChildAccommodations.fromJson({
        'child_id': _child,
        'center_id': _center,
        'tap_to_place': true,
        'numeral_style': 'eastern_arabic',
        'hint_defaults': {
          'levels': [1, 2, 4],
        },
        'updated_at': _ts,
      });
      expect(acc.numeralStyle, NumeralStyle.easternArabic);
      expectRoundTrip(acc, (a) => a.toJson(), ChildAccommodations.fromJson);
      expectInvalid(
        () => ChildAccommodations.fromJson({
          'child_id': _child,
          'center_id': _center,
          'updated_at': _ts,
        }),
        'numeral_style',
      );
    });
  });

  group('Membership', () {
    test('round trip, role and active state', () {
      final m = Membership.fromJson({
        'id': 'aa000000-0000-4000-8000-000000000008',
        'center_id': _center,
        'user_id': _guardian,
        'role': 'guardian',
        'granted_by': _specialist,
        'granted_at': _ts,
      });
      expect(m.role, AppRole.guardian);
      expect(m.isActive, isTrue);
      expectRoundTrip(m, (x) => x.toJson(), Membership.fromJson);
      expectInvalid(
        () => Membership.fromJson({...m.toJson(), 'role': 'child_on_device'}),
        'role',
      );
    });
  });

  group('Content', () {
    test('Skill round trip and consistency checks', () {
      final skill = Skill.fromJson({
        'id': 'COG.MEM.01',
        'domain_code': 'COG',
        'parent_skill_id': 'COG.MEM',
        'display_order': 1,
      });
      expect(skill.status, SkillStatus.active);
      expectRoundTrip(skill, (s) => s.toJson(), Skill.fromJson);
      expectInvalid(
        () => Skill.fromJson({
          'id': 'COG.MEM',
          'domain_code': 'VIS',
          'display_order': 1,
        }),
        'domain_code',
      );
      expectInvalid(
        () => Skill.fromJson({
          'id': 'COG.MEM.01',
          'domain_code': 'COG',
          'parent_skill_id': 'COG.LOG',
          'display_order': 1,
        }),
        'parent_skill_id',
      );
      expectInvalid(
        () => Skill.fromJson({
          'id': 'cog.mem',
          'domain_code': 'COG',
          'display_order': 1,
        }),
        'id',
      );
    });

    Map<String, Object?> versionRow() => {
      'activity_id': 'ACT-MEM-0001',
      'version': 3,
      'center_id': null,
      'schema_version': 1,
      'engine_id': 'ENG.MEMORY_CARDS',
      'domain_code': 'VIS',
      'developmental_level_id': 'VIS.MEM:L1',
      'difficulty_label': 'D2',
      'locales': ['ar', 'en'],
      'content_set_id': 'CS-ANIMALS-01',
      'content_set_version': 1,
      'config': {
        'schemaVersion': 1,
        'activityId': 'ACT-MEM-0001',
        'engineParams': {'pairCount': 4, 'flipBackDelayMs': 1200},
        'timeLimit': null,
      },
      'config_sha256': 'a' * 64,
      'review_status': 'published',
      'approved_by': _specialist,
      'approved_at': _ts,
      'published_by': _specialist,
      'published_at': _ts,
    };

    test('ActivityVersion round trip and published flag', () {
      final v = ActivityVersion.fromJson(versionRow());
      expect(v.isPublished, isTrue);
      expect(v.locales, [ContentLocale.ar, ContentLocale.en]);
      expectRoundTrip(v, (x) => x.toJson(), ActivityVersion.fromJson);
      expect(() => v.config['x'] = 1, throwsUnsupportedError);
    });

    test('ActivityVersion invariants from the DDL', () {
      expectInvalid(
        () => ActivityVersion.fromJson(versionRow()..remove('approved_by')),
        'approved_by',
      );
      expectInvalid(
        () => ActivityVersion.fromJson(versionRow()..['locales'] = <String>[]),
        'locales',
      );
      expectInvalid(
        () => ActivityVersion.fromJson(
          versionRow()..remove('content_set_version'),
        ),
        'content_set_version',
      );
      expectInvalid(
        () => ActivityVersion.fromJson(versionRow()..['engine_id'] = 'MEMORY'),
        'engine_id',
      );
      expectInvalid(
        () => ActivityVersion.fromJson(versionRow()..['config_sha256'] = 'x'),
        'config_sha256',
      );
    });

    test('ActivityVersionSkill round trip', () {
      final row = ActivityVersionSkill.fromJson({
        'activity_id': 'ACT-MEM-0001',
        'version': 3,
        'skill_id': 'ATT.VIS',
        'role': 'secondary',
      });
      expect(row.role, SkillRole.secondary);
      expectRoundTrip(row, (x) => x.toJson(), ActivityVersionSkill.fromJson);
    });
  });

  group('Plans', () {
    test('Plan round trip with a calendar date', () {
      final plan = Plan.fromJson({
        'id': _plan,
        'center_id': _center,
        'child_id': _child,
        'status': 'active',
        'review_date': '2027-03-01',
        'created_by': _specialist,
        'created_at': _ts,
        'updated_at': _ts,
      });
      expect(plan.reviewDate, DateTime.utc(2027, 3, 1));
      expect(plan.toJson()['review_date'], '2027-03-01');
      expectRoundTrip(plan, (x) => x.toJson(), Plan.fromJson);
      expectInvalid(
        () => Plan.fromJson({...plan.toJson(), 'review_date': '2027-02-30'}),
        'review_date',
      );
      expect(
        plan.copyWith(status: PlanStatus.closed).status,
        PlanStatus.closed,
      );
    });

    test('Goal round trip, parent text per locale, redacted toString', () {
      final goal = Goal.fromJson({
        'id': _goal,
        'center_id': _center,
        'plan_id': _plan,
        'child_id': _child,
        'skill_id': 'VIS.MEM',
        'clinical_text': 'ZZ_CLINICAL',
        'parent_text': {'ar': 'هدف تجريبي', 'en': 'Sample goal'},
        'created_by': _specialist,
        'created_at': _ts,
        'updated_at': _ts,
      });
      expect(goal.criteriaState, GoalCriteriaState.notSet);
      expect(goal.masteryCriteria, isNull);
      expect(goal.parentText![ContentLocale.en], 'Sample goal');
      expect(goal.toString(), isNot(contains('ZZ_CLINICAL')));
      expectRoundTrip(goal, (x) => x.toJson(), Goal.fromJson);
      expectInvalid(
        () => Goal.fromJson({
          ...goal.toJson(),
          'parent_text': {'fr': 'x'},
        }),
        'parent_text.fr',
      );
    });

    test('Assignment round trip and copyWith', () {
      final a = Assignment.fromJson(assignmentRow());
      expect(a.place, AssignmentPlace.both);
      expect(a.difficultyMode, DifficultyMode.recommend);
      expectRoundTrip(a, (x) => x.toJson(), Assignment.fromJson);
      final paused = a.copyWith(status: AssignmentStatus.paused);
      expect(paused.status, AssignmentStatus.paused);
      expect(paused, isNot(a));
    });

    test('Off-screen task without a goal uses a skill (D19)', () {
      final task = Assignment.fromJson(
        assignmentRow()
          ..['goal_id'] = null
          ..['skill_id'] = 'DLS.DRS'
          ..['kind'] = 'offscreen_task'
          ..['activity_id'] = null
          ..['activity_version'] = null
          ..['task_text'] = {'ar': 'مهمة تجريبية', 'en': 'Sample task'}
          ..['place'] = 'home',
      );
      expect(task.kind, AssignmentKind.offscreenTask);
      expectRoundTrip(task, (x) => x.toJson(), Assignment.fromJson);
    });

    test('Assignment invariants from the DDL', () {
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['goal_id'] = null),
        'skill_id',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['activity_version'] = null),
        'activity_id',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['kind'] = 'offscreen_task'),
        'task_text',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['days'] = [0]),
        'days',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['frequency_per_week'] = 15),
        'frequency_per_week',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..['place'] = 'school'),
        'place',
      );
      expectInvalid(
        () => Assignment.fromJson(assignmentRow()..remove('place')),
        'place',
      );
    });
  });

  group('Evidence from other sources', () {
    test('ParentReport round trip; source and context are fixed', () {
      final report = ParentReport.fromJson({
        'id': 'ba000000-0000-4000-8000-000000000009',
        'center_id': _center,
        'child_id': _child,
        'assignment_id': _assignment,
        'outcome': 'not_done',
        'reported_for_date': '2027-01-14',
        'reported_by': _guardian,
        'device_time': '2027-01-14T20:00:00+02:00',
      });
      expect(report.source, ResultSource.parentReport);
      expect(report.context, PlayContext.home);
      expect(report.deviceTime, DateTime.utc(2027, 1, 14, 18));
      expectRoundTrip(report, (x) => x.toJson(), ParentReport.fromJson);
      expectInvalid(
        () => ParentReport.fromJson({...report.toJson(), 'source': 'game'}),
        'source',
      );
      expectInvalid(
        () => ParentReport.fromJson({
          ...report.toJson(),
          'context': 'center_session',
        }),
        'context',
      );
    });

    test('Observation round trip; other context allowed; redacted', () {
      final obs = Observation.fromJson({
        'id': 'ca000000-0000-4000-8000-00000000000a',
        'center_id': _center,
        'child_id': _child,
        'skill_id': 'SOC.TRN',
        'context': 'other',
        'observed_on': '2027-01-15',
        'body': 'ZZ_OBSERVATION_BODY',
        'author_id': _specialist,
        'created_at': _ts,
      });
      expect(obs.source, ResultSource.specialistObservation);
      expect(obs.visibility, ObservationVisibility.private);
      expect(obs.toString(), isNot(contains('ZZ_OBSERVATION_BODY')));
      expectRoundTrip(obs, (x) => x.toJson(), Observation.fromJson);
      expectInvalid(
        () => Observation.fromJson({...obs.toJson(), 'source': 'game'}),
        'source',
      );
    });
  });
}
