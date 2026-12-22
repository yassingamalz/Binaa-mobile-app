import 'dart:math';

import 'package:binaa_core_models/binaa_core_models.dart';

/// Fictional test data only (CLAUDE.md section 2): random UUIDs, no names.
const childA = '11111111-1111-4111-8111-111111111111';
const assignmentA = '22222222-2222-4222-8222-222222222222';
const sessionA = '33333333-3333-4333-8333-333333333333';

/// Deterministic UUID v4 for event number [n].
String eventIdFor(int n) {
  final hex = n.toRadixString(16).padLeft(12, '0');
  return 'aaaaaaaa-aaaa-4aaa-8aaa-$hex';
}

/// A valid `trial_result` event.
ResultEvent trialEvent(int n, {String childRef = childA}) => ResultEvent(
  eventId: eventIdFor(n),
  eventType: ResultEventType.trialResult,
  childRef: childRef,
  sessionId: sessionA,
  assignmentId: assignmentA,
  activityId: ActivityId('ACT-VIS-0001'),
  activityVersion: 1,
  engineId: EngineId('ENG.CHOICE'),
  skillIds: TargetSkills(primary: SkillId('VIS.DIS')),
  context: PlayContext.home,
  deviceTime: DateTime.utc(2027, 1, 20, 15, 42, n % 60),
  deviceTzOffsetMin: 120,
  appVersion: '0.1.0',
  payload: TrialResultPayload(
    trialIndex: n,
    itemId: 'item-$n',
    outcome: TrialOutcome.correct,
    attempts: 1,
    responseTimeMs: ResponseTimes(first: 1200, last: 1200),
    hintsUsed: 0,
    highestHintLevel: 0,
    assisted: false,
    independent: true,
  ).toJson(),
);

/// Settable clock for backoff tests.
class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime.utc(2027, 1, 20, 16);

  DateTime now;

  DateTime call() => now;

  void advance(Duration d) => now = now.add(d);
}

/// Random that always returns the same values (no jitter surprises).
class FixedRandom implements Random {
  FixedRandom(this.value);

  final double value;

  @override
  bool nextBool() => value >= 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => (value * max).floor();
}
