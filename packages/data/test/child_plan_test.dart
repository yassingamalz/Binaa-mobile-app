import 'dart:convert';

import 'package:benaa_data/benaa_data.dart';
import 'package:test/test.dart';

import 'support/plan_fixtures.dart';

void main() {
  group('ChildPlanSnapshot JSON', () {
    test('parses the RPC reply', () {
      final s = planSnapshot();
      expect(s.childId, planChild);
      expect(s.fetchedAt, DateTime.utc(2027, 2, 1, 8));
      expect(s.plan, const PlanRef(id: planId, versionNo: 2));
      expect(s.assignments, hasLength(2));
      expect(s.assignments.first.days, [1, 3, 5]);
      expect(s.assignments.first.frequencyPerWeek, 3);
      expect(s.assignments.last.days, isNull);
      expect(s.activities.single.engineId, 'ENG.MEMORY_CARDS');
      expect(s.activities.single.config, {
        'engineParams': {'pairs': 3},
      });
      expect(s.activityFor(s.assignments.first), s.activities.single);
      expect(s.comfort.rowVersion, 1);
      expect(s.accommodations.tapToPlace, isTrue);
      expect(s.accommodations.easternArabicNumerals, isTrue);
      expect(s.freePractice.allowedDomains, ['COG']);
      expect(s.avatar, {'hair': 'AV-HAIR-01'});
      expect(s.starsTotal, 5);
      expect(s.journeyStage, 1);
      expect(s.unlockedRewards, ['RWD-STAR-FIRST']);
    });

    test('round trip through JSON text keeps the snapshot equal', () {
      final s = planSnapshot();
      final again = ChildPlanSnapshot.fromJson(
        jsonDecode(jsonEncode(s.toJson())),
      );
      expect(again, s);
      expect(again.hashCode, s.hashCode);
      expect(again.toJson(), s.toJson());
    });

    test('toJson has the RPC shape', () {
      final j = planSnapshot().toJson();
      expect(j.keys, containsAll(planJson().keys));
      expect(j['progress'], {'starsTotal': 5, 'journeyStage': 1});
      expect((j['comfort']! as Map)['rowVersion'], 1);
    });

    test('motor-access accommodations (BK-094): parsed, off by default', () {
      expect(const PlanAccommodations().motorAccessOn, isFalse);
      final a = PlanAccommodations.fromJson({
        'tapToPlace': false,
        'numeralStyle': 'western',
        'ignoreRepeatMs': 900,
        'wholeHandTaps': true,
        'switchScan': 'auto',
        'scanIntervalMs': 2500,
      });
      expect(a.ignoreRepeatMs, 900);
      expect(a.wholeHandTaps, isTrue);
      expect(a.switchScan, 'auto');
      expect(a.scanIntervalMs, 2500);
      expect(a.motorAccessOn, isTrue);
      expect(PlanAccommodations.fromJson(a.toJson()), a);
      final bad = PlanAccommodations.fromJson({
        'ignoreRepeatMs': -5,
        'switchScan': 'joystick',
        'scanIntervalMs': 0,
      });
      expect(bad.ignoreRepeatMs, 0);
      expect(bad.switchScan, 'off');
      expect(bad.scanIntervalMs, isNull);
      expect(bad.motorAccessOn, isFalse);
    });

    test('missing optional parts get defaults', () {
      final s = ChildPlanSnapshot.fromJson({'childId': planChild});
      expect(s.plan, isNull);
      expect(s.assignments, isEmpty);
      expect(s.activities, isEmpty);
      expect(s.comfort, const PlanComfortSettings());
      expect(s.comfort.soundVolume, 70);
      expect(s.comfort.rowVersion, 0);
      expect(s.accommodations, const PlanAccommodations());
      expect(s.accommodations.numeralStyle, 'western');
      expect(s.freePractice, const FreePractice());
      expect(s.avatar, isEmpty);
      expect(s.starsTotal, 0);
      expect(s.unlockedRewards, isEmpty);
    });

    test('unknown keys are ignored, malformed entries are skipped', () {
      final j = planJson()
        ..['somethingNew'] = {'x': 1}
        ..['assignments'] = [
          ...(planJson()['assignments']! as List),
          {'assignmentId': 'broken'},
          'not a map',
          {
            'assignmentId': 'x',
            'activityId': 'ACT-MEM-0001',
            'activityVersion': '1',
            'place': 'home',
          },
        ]
        ..['activities'] = [
          ...(planJson()['activities']! as List),
          {'activityId': 'ACT-X'},
        ]
        ..['avatar'] = {'hair': 'AV-HAIR-01', 'bad': 3}
        ..['plan'] = {'id': 7};
      final s = ChildPlanSnapshot.fromJson(j);
      expect(s.assignments, hasLength(2));
      expect(s.activities, hasLength(1));
      expect(s.avatar, {'hair': 'AV-HAIR-01'});
      expect(s.plan, isNull);
    });

    test('a reply without childId is a FormatException', () {
      expect(
        () => ChildPlanSnapshot.fromJson({'plan': null}),
        throwsFormatException,
      );
      expect(() => ChildPlanSnapshot.fromJson('x'), throwsFormatException);
    });

    test('copyWith replaces comfort and avatar only', () {
      final s = planSnapshot();
      final c = s.copyWith(
        comfort: s.comfort.copyWith(soundOn: false),
        avatar: {'hair': 'AV-HAIR-02'},
      );
      expect(c.comfort.soundOn, isFalse);
      expect(c.comfort.rowVersion, 1);
      expect(c.avatar, {'hair': 'AV-HAIR-02'});
      expect(c.assignments, s.assignments);
      expect(c.plan, s.plan);
    });

    test('comfort settingsJson has only the editable keys', () {
      expect(const PlanComfortSettings(rowVersion: 4).settingsJson().keys, {
        'soundOn',
        'soundVolume',
        'animationOn',
        'lowStimulation',
        'highContrast',
      });
    });
  });

  group('PlanAssignment', () {
    PlanAssignment a({List<int>? days, String place = 'home'}) =>
        PlanAssignment(
          assignmentId: homeAssignment,
          activityId: 'ACT-MEM-0001',
          activityVersion: 1,
          place: place,
          days: days,
        );

    test('isDueOn: null or empty days = every day', () {
      for (var d = 1; d <= 7; d++) {
        final day = DateTime(2027, 2, d); // 2027-02-01 is a Monday
        expect(a().isDueOn(day), isTrue);
        expect(a(days: []).isDueOn(day), isTrue);
      }
    });

    test('isDueOn uses ISO weekdays (1 = Monday, 7 = Sunday)', () {
      final x = a(days: [1, 7]);
      expect(x.isDueOn(DateTime(2027, 2, 1)), isTrue); // Monday
      expect(x.isDueOn(DateTime(2027, 2, 2)), isFalse); // Tuesday
      expect(x.isDueOn(DateTime(2027, 2, 7)), isTrue); // Sunday
    });

    test('playableIn by place', () {
      expect(a(place: 'home').playableIn('home'), isTrue);
      expect(a(place: 'home').playableIn('center_session'), isFalse);
      expect(a(place: 'center').playableIn('home'), isFalse);
      expect(a(place: 'center').playableIn('center_session'), isTrue);
      expect(a(place: 'both').playableIn('home'), isTrue);
      expect(a(place: 'both').playableIn('center_session'), isTrue);
      expect(a(place: 'both').playableIn('other'), isFalse);
    });

    test('days out of range are dropped when parsing', () {
      final p = PlanAssignment.tryFromJson({
        'assignmentId': homeAssignment,
        'activityId': 'ACT-MEM-0001',
        'activityVersion': 1,
        'place': 'home',
        'days': [0, 2, 8, 'x'],
      });
      expect(p!.days, [2]);
      expect(p.orderIndex, 0);
      expect(p.status, 'active');
    });
  });
}
