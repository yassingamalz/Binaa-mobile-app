import 'dart:convert';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:test/test.dart';

// Fictional IDs only (CLAUDE.md section 2).
const _eventId = '6f1c2a9e-1d3b-4b7a-9a51-0c2f6a1e7b44';
const _childRef = '0b8d7c3e-5f21-4a6b-8c9d-1e2f3a4b5c6d';
const _sessionId = '9a8b7c6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d';
const _assignmentId = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';
const _planVersionId = '2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e';
const _recorder = '3c4d5e6f-7a8b-4c9d-8e1f-2a3b4c5d6e7f';

/// The docs/04 2.10 trial example, with UUIDs as docs/11 requires and the
/// type-specific fields moved into `payload` (docs/11 10.2).
Map<String, Object?> trialJson() => {
  'eventId': _eventId,
  'eventType': 'trial_result',
  'childRef': _childRef,
  'sessionId': _sessionId,
  'assignmentId': _assignmentId,
  'planVersionId': _planVersionId,
  'activityId': 'ACT-MEM-0001',
  'activityVersion': 3,
  'engineId': 'ENG.MEMORY_CARDS',
  'skillIds': {
    'primary': 'VIS.MEM',
    'secondary': ['ATT.VIS'],
  },
  'source': 'game',
  'context': 'home',
  'isFreePractice': false,
  'deviceTimestamp': '2027-01-20T17:42:05+02:00',
  'deviceTzOffsetMin': 120,
  'queuedOffline': true,
  'appVersion': '0.1.0',
  'recordedByUserId': _recorder,
  'payload': {
    'trialIndex': 2,
    'itemId': 'animal_cat',
    'outcome': 'correct',
    'attempts': 2,
    'responseTimeMs': {'first': 3400, 'final': 7900},
    'hintsUsed': 1,
    'highestHintLevel': 1,
    'assisted': true,
    'independent': false,
    'chosenOptionId': 'animal_cat',
    'errorType': 'repeat_mismatch',
    'difficulty': {'label': 'D2', 'pairCount': 4},
  },
};

ResultEvent startedEvent({Map<String, Object?> payload = const {}}) =>
    ResultEvent(
      eventId: '7e2d3b0f-2e4c-4c8b-8b62-1d3f7b2f8c55',
      eventType: ResultEventType.activityStarted,
      childRef: _childRef,
      sessionId: _sessionId,
      assignmentId: _assignmentId,
      activityId: ActivityId('ACT-MEM-0001'),
      activityVersion: 3,
      engineId: EngineId('ENG.MEMORY_CARDS'),
      skillIds: TargetSkills(primary: SkillId('VIS.MEM')),
      context: PlayContext.centerSession,
      deviceTime: DateTime.utc(2027, 1, 20, 8, 0, 0, 123),
      deviceTzOffsetMin: 120,
      appVersion: '0.1.0',
      payload: payload,
    );

void expectInvalid(void Function() build, String field) {
  expect(
    build,
    throwsA(
      isA<ModelValidationException>().having((e) => e.field, 'field', field),
    ),
  );
}

void main() {
  group('ResultEvent parsing', () {
    test('parses the docs/04 trial example', () {
      final event = ResultEvent.fromJson(trialJson());
      expect(event.eventId, _eventId);
      expect(event.eventType, ResultEventType.trialResult);
      expect(event.childRef, _childRef);
      expect(event.activityId, ActivityId('ACT-MEM-0001'));
      expect(event.activityVersion, 3);
      expect(event.skillIds.primary, SkillId('VIS.MEM'));
      expect(event.skillIds.secondary, [SkillId('ATT.VIS')]);
      expect(event.source, ResultSource.game);
      expect(event.context, PlayContext.home);
      expect(event.deviceTime, DateTime.utc(2027, 1, 20, 15, 42, 5));
      expect(event.deviceTzOffsetMin, 120);
      expect(event.deviceTimestamp, '2027-01-20T17:42:05+02:00');
      expect(event.appVersion, '0.1.0');
      expect(event.queuedOffline, isTrue);
      expect(event.recordedByUserId, _recorder);
    });

    test('typed trial payload', () {
      final trial = ResultEvent.fromJson(trialJson()).trialResult!;
      expect(trial.trialIndex, 2);
      expect(trial.outcome, TrialOutcome.correct);
      expect(trial.responseTimeMs.first, 3400);
      expect(trial.responseTimeMs.last, 7900);
      expect(trial.assisted, isTrue);
      expect(trial.independent, isFalse);
      expect(TrialResultPayload.fromJson(trial.toJson()), trial);
      expect(trial.errorDetail, isNull);
      expect(trial.toJson().containsKey('errorDetail'), isFalse);
      expect(startedEvent().trialResult, isNull);
    });

    test('errorDetail (e.g. the emotion chosen) round-trips', () {
      final json = trialJson();
      (json['payload']! as Map<String, Object?>)
        ..['errorType'] = 'confused_with'
        ..['errorDetail'] = 'sad';
      final trial = ResultEvent.fromJson(json).trialResult!;
      expect(trial.errorDetail, 'sad');
      expect(trial.toJson()['errorDetail'], 'sad');
      expect(TrialResultPayload.fromJson(trial.toJson()), trial);
    });

    test('derives the offset from deviceTimestamp when not given', () {
      final json = trialJson()..remove('deviceTzOffsetMin');
      json['deviceTimestamp'] = '2027-01-20T10:12:05-05:30';
      final event = ResultEvent.fromJson(json);
      expect(event.deviceTzOffsetMin, -330);
      expect(event.deviceTime, DateTime.utc(2027, 1, 20, 15, 42, 5));
      expect(event.deviceTimestamp, '2027-01-20T10:12:05-05:30');
    });

    test('accepts a UTC timestamp with a separate offset', () {
      final json = trialJson()..['deviceTimestamp'] = '2027-01-20T15:42:05Z';
      final event = ResultEvent.fromJson(json);
      expect(event.deviceTzOffsetMin, 120);
      expect(event.deviceTimestamp, '2027-01-20T17:42:05+02:00');
    });

    test('free practice needs no assignment', () {
      final json = trialJson()
        ..remove('assignmentId')
        ..['isFreePractice'] = true;
      expect(ResultEvent.fromJson(json).assignmentId, isNull);
    });

    test('normalises UUIDs to lower case', () {
      final json = trialJson()..['eventId'] = _eventId.toUpperCase();
      expect(ResultEvent.fromJson(json).eventId, _eventId);
    });
  });

  group('ResultEvent round trip', () {
    test('fromJson(toJson()) is equal, also through jsonEncode', () {
      final event = ResultEvent.fromJson(trialJson());
      expect(ResultEvent.fromJson(event.toJson()), event);
      final decoded =
          jsonDecode(jsonEncode(event.toJson())) as Map<String, Object?>;
      expect(ResultEvent.fromJson(decoded), event);
      expect(decoded['eventId'], _eventId);
      expect(decoded['source'], 'game');
      expect(decoded['context'], 'home');
    });

    test('keeps milliseconds and every event type', () {
      for (final type in ResultEventType.values) {
        if (type == ResultEventType.trialResult) continue;
        final event = ResultEvent.fromJson(
          startedEvent().toJson()..['eventType'] = type.wire,
        );
        final again = ResultEvent.fromJson(
          jsonDecode(jsonEncode(event.toJson())) as Map<String, Object?>,
        );
        expect(again, event);
        expect(again.eventType, type);
        expect(again.deviceTime.millisecond, 123);
      }
      expect(startedEvent().deviceTimestamp, '2027-01-20T10:00:00.123+02:00');
    });

    test('payload is deep and immutable; equality is deep', () {
      final a = startedEvent(
        payload: {
          'difficulty': {'label': 'D1'},
          'accessibility': ['tapToPlace'],
        },
      );
      final b = startedEvent(
        payload: {
          'accessibility': ['tapToPlace'],
          'difficulty': {'label': 'D1'},
        },
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(() => a.payload['x'] = 1, throwsUnsupportedError);
      expect(
        () => (a.payload['difficulty']! as Map<String, Object?>)['label'] = '',
        throwsUnsupportedError,
      );
      expect(a.copyWith(queuedOffline: true), isNot(a));
      expect(a.copyWith(queuedOffline: true).queuedOffline, isTrue);
    });
  });

  group('ResultEvent validation', () {
    test('eventId must be a UUID', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['eventId'] = 'evt-1'),
        'eventId',
      );
    });

    test('childRef must be a UUID, not a name or code', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['childRef'] = 'CH-7Q2K9'),
        'childRef',
      );
    });

    test('source must be game', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['source'] = 'parent_report'),
        'source',
      );
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['source'] = 'app'),
        'source',
      );
    });

    test('context must be home or center_session', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['context'] = 'other'),
        'context',
      );
    });

    test('unknown event type is rejected', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['eventType'] = 'score'),
        'eventType',
      );
    });

    test('skill IDs follow the taxonomy', () {
      expectInvalid(
        () => ResultEvent.fromJson(
          trialJson()..['skillIds'] = {'primary': 'memory'},
        ),
        'skillIds.primary',
      );
      expectInvalid(
        () => ResultEvent.fromJson(
          trialJson()
            ..['skillIds'] = {
              'primary': 'VIS.MEM',
              'secondary': ['VIS.MEM'],
            },
        ),
        'skillIds.secondary',
      );
    });

    test('device time needs an offset and a valid range', () {
      expectInvalid(
        () => ResultEvent.fromJson(
          trialJson()..['deviceTimestamp'] = '2027-01-20T17:42:05',
        ),
        'deviceTimestamp',
      );
      expectInvalid(
        () => ResultEvent.fromJson(
          trialJson()..['deviceTimestamp'] = 'yesterday',
        ),
        'deviceTimestamp',
      );
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['deviceTzOffsetMin'] = 60),
        'deviceTzOffsetMin',
      );
      expectInvalid(
        () => ResultEvent.fromJson(
          trialJson()
            ..remove('deviceTzOffsetMin')
            ..['deviceTimestamp'] = '2027-01-20T17:42:05+15:00',
        ),
        'deviceTzOffsetMin',
      );
    });

    test('assignment required unless free practice', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..remove('assignmentId')),
        'assignmentId',
      );
    });

    test('activityVersion, appVersion, required fields', () {
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['activityVersion'] = 0),
        'activityVersion',
      );
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['appVersion'] = 'latest'),
        'appVersion',
      );
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..remove('sessionId')),
        'sessionId',
      );
      expectInvalid(
        () => ResultEvent.fromJson(trialJson()..['activityVersion'] = '3'),
        'activityVersion',
      );
    });

    test('trial_result payload is validated', () {
      Map<String, Object?> withPayload(Map<String, Object?> change) {
        final json = trialJson();
        json['payload'] = {
          ...json['payload']! as Map<String, Object?>,
          ...change,
        };
        return json;
      }

      expectInvalid(
        () => ResultEvent.fromJson(withPayload({'outcome': 'wrong'})),
        'payload.outcome',
      );
      expectInvalid(
        () => ResultEvent.fromJson(withPayload({'independent': true})),
        'payload.independent',
      );
      expectInvalid(
        () => ResultEvent.fromJson(withPayload({'attempts': -1})),
        'payload.attempts',
      );
      expectInvalid(
        () => ResultEvent.fromJson(
          withPayload({
            'responseTimeMs': {'first': -5},
          }),
        ),
        'payload.responseTimeMs.first',
      );
    });

    test('payload must be JSON', () {
      expectInvalid(
        () => startedEvent(payload: {'when': DateTime(2027)}),
        'payload.when',
      );
    });
  });
}
