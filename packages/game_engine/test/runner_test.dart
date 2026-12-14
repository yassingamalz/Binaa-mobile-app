import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/demo_engine.dart';

class _Policy implements DifficultyPolicy {
  int calls = 0;

  @override
  DifficultyRecommendation? recommend(
    DifficultySettings current,
    List<TrialResultPayload> trials,
  ) {
    calls++;
    return const DifficultyRecommendation(
      recommended: {'options': 4},
      reasonCode: 'demo_rule',
    );
  }
}

class _Observer implements ScoringObserver {
  final scored = <int>[];
  bool? completed;

  @override
  void onTrialScored(TrialResultPayload trial, ActivityTotals totals) =>
      scored.add(totals.trials);

  @override
  void onActivityEnded(ActivityTotals totals, {required bool completed}) =>
      this.completed = completed;
}

typedef _Run = ({
  ActivityRunner runner,
  RecordingResultSink sink,
  FakeEngineClock clock,
});

_Run _runner(
  ResolvedActivity activity, {
  DifficultyPolicy policy = const FixedDifficultyPolicy(),
  List<ScoringObserver> observers = const [],
  PlaySession? session,
}) {
  final sink = RecordingResultSink();
  final clock = FakeEngineClock();
  final runner = ActivityRunner(
    preset: DemoTapPreset(),
    activity: activity,
    session: session ?? fictionalPlaySession(),
    sink: sink,
    clock: clock,
    difficultyPolicy: policy,
    observers: observers,
    uuid: seededUuid(),
  );
  return (runner: runner, sink: sink, clock: clock);
}

Future<void> _toPlay(ActivityRunner r) async {
  await r.start();
  await r.proceed();
  await r.proceed();
}

TrialAttempt _right(int trial) =>
    TrialAttempt(itemId: demoItemId(trial), correct: true);

TrialAttempt _wrong(int trial) => TrialAttempt(
  itemId: demoItemId(trial),
  correct: false,
  chosenOptionId: 'opt-x',
  errorType: 'wrong_option',
);

Future<void> _playAllCorrect(ActivityRunner r) async {
  for (var i = 0; i < r.trialCount; i++) {
    await r.reportAttempt(_right(i));
    await r.proceed();
  }
}

List<TrialResultPayload> _trials(RecordingResultSink sink) => [
  for (final e in sink.ofType(ResultEventType.trialResult))
    TrialResultPayload.fromJson(e.payload),
];

void main() {
  test('rejects an activity of another engine or a newer schema', () {
    expect(
      () => ActivityRunner(
        preset: DemoTapPreset(),
        activity: ResolvedActivity(
          activityId: ActivityId('ACT-DEMO-0002'),
          activityVersion: 1,
          schemaVersion: 1,
          engineId: EngineId('ENG.OTHER'),
          skills: TargetSkills(primary: SkillId('VIS.DIS')),
          questionCount: 1,
        ),
        session: fictionalPlaySession(),
        sink: RecordingResultSink(),
      ),
      throwsArgumentError,
    );
    expect(
      () => ActivityRunner(
        preset: DemoTapPreset(),
        activity: ResolvedActivity(
          activityId: ActivityId('ACT-DEMO-0002'),
          activityVersion: 1,
          schemaVersion: 2,
          engineId: EngineId('ENG.DEMO_TAP'),
          skills: TargetSkills(primary: SkillId('VIS.DIS')),
          questionCount: 1,
        ),
        session: fictionalPlaySession(),
        sink: RecordingResultSink(),
      ),
      throwsArgumentError,
    );
  });

  test('full run: events in order, summary, valid stream', () async {
    final o = _Observer();
    final t = _runner(demoActivity(), observers: [o]);
    await _toPlay(t.runner);
    expect(t.runner.phase, ActivityPhase.play);
    await _playAllCorrect(t.runner);
    expect(t.runner.phase, ActivityPhase.endReward);
    await t.runner.proceed();
    expect(t.runner.phase, ActivityPhase.summary);
    expect(t.sink.types, [
      ResultEventType.activityStarted,
      ResultEventType.trialResult,
      ResultEventType.trialResult,
      ResultEventType.trialResult,
      ResultEventType.activityEnded,
    ]);
    expectValidEventStream(
      t.sink.events,
      activity: demoActivity(),
      session: fictionalPlaySession(),
      completed: true,
    );
    expect(o.scored, [1, 2, 3]);
    expect(o.completed, isTrue);
    expect(t.sink.events.first.payload['difficulty'], {
      'mode': 'fixed',
      'label': 'D1',
      'values': {'options': 3},
      'locked': false,
    });
  });

  test('try again keeps the trial open; hint makes it assisted', () async {
    final t = _runner(demoActivity());
    await _toPlay(t.runner);
    t.clock.advance(const Duration(milliseconds: 1500));
    await t.runner.reportAttempt(_wrong(0));
    expect(t.runner.phase, ActivityPhase.feedbackTryAgain);
    expect(t.runner.trials, isEmpty);
    await t.runner.proceed();
    expect(t.runner.phase, ActivityPhase.play);
    final step = await t.runner.requestHint();
    expect(step, const HintStep(level: 1, trigger: HintTrigger.button));
    expect(t.runner.phase, ActivityPhase.hint);
    final second = await t.runner.requestHint();
    expect(second?.level, 2);
    t.clock.advance(const Duration(milliseconds: 1000));
    await t.runner.reportAttempt(_right(0));
    final trial = _trials(t.sink).single;
    expect(trial.attempts, 2);
    expect(trial.hintsUsed, 2);
    expect(trial.highestHintLevel, 2);
    expect(trial.assisted, isTrue);
    expect(trial.independent, isFalse);
    expect(trial.responseTimeMs.first, 1500);
    expect(trial.responseTimeMs.last, 2500);
    final hints = t.sink.ofType(ResultEventType.hintShown);
    expect(hints.map((e) => e.payload['trigger']), ['button', 'button']);
  });

  test('hint ladder resets per trial and runs out', () async {
    final t = _runner(demoActivity(hints: const HintConfig(levels: [4])));
    await _toPlay(t.runner);
    expect(await t.runner.requestHint(), isNotNull);
    expect(await t.runner.requestHint(), isNull);
    await t.runner.reportAttempt(_right(0));
    await t.runner.proceed();
    expect(await t.runner.requestHint(), isNotNull);
  });

  test('hints off: requestHint returns null, no event', () async {
    final t = _runner(demoActivity(hints: const HintConfig()));
    await _toPlay(t.runner);
    expect(await t.runner.requestHint(), isNull);
    expect(t.sink.ofType(ResultEventType.hintShown), isEmpty);
    expect(t.runner.phase, ActivityPhase.play);
  });

  test('automatic hint after N wrong attempts', () async {
    final t = _runner(
      demoActivity(
        hints: const HintConfig(levels: [1, 2], autoAfterWrongAttempts: 2),
      ),
    );
    await _toPlay(t.runner);
    await t.runner.reportAttempt(_wrong(0));
    await t.runner.proceed();
    expect(t.runner.phase, ActivityPhase.play);
    await t.runner.reportAttempt(_wrong(0));
    await t.runner.proceed();
    expect(t.runner.phase, ActivityPhase.hint);
    expect(
      t.sink.ofType(ResultEventType.hintShown).single.payload['trigger'],
      'auto_after_errors',
    );
  });

  test('model after max attempts: outcome modelled, assisted', () async {
    final t = _runner(demoActivity(maxAttemptsBeforeModel: 2));
    await _toPlay(t.runner);
    await t.runner.reportAttempt(_wrong(0));
    expect(t.runner.modelPending, isFalse);
    await t.runner.proceed();
    await t.runner.reportAttempt(_wrong(0));
    expect(t.runner.modelPending, isTrue);
    await t.runner.proceed();
    await t.runner.reportModelled(demoItemId(0));
    expect(t.runner.phase, ActivityPhase.play);
    expect(t.runner.trialIndex, 1);
    final trial = _trials(t.sink).single;
    expect(trial.outcome, TrialOutcome.modelled);
    expect(trial.attempts, 2);
    expect(trial.assisted, isTrue);
    expect(trial.errorType, 'wrong_option');
  });

  test('timeout: recorded as timed_out, gentle move-on', () async {
    final t = _runner(demoActivity(questionCount: 2));
    await _toPlay(t.runner);
    await t.runner.reportTimeout(demoItemId(0));
    expect(t.runner.phase, ActivityPhase.timeout);
    expect(_trials(t.sink).single.outcome, TrialOutcome.timedOut);
    await t.runner.proceed();
    expect(t.runner.phase, ActivityPhase.play);
    expect(t.runner.trialIndex, 1);
  });

  test('adult assist: event and assisted trial', () async {
    final t = _runner(demoActivity());
    await _toPlay(t.runner);
    await t.runner.recordAdultAssist();
    await t.runner.reportAttempt(_right(0));
    expect(t.sink.ofType(ResultEventType.adultAssist), hasLength(1));
    expect(_trials(t.sink).single.assisted, isTrue);
  });

  test('reports outside play are ignored (double taps, pause)', () async {
    final t = _runner(demoActivity());
    await t.runner.reportAttempt(_right(0));
    await t.runner.start();
    await t.runner.reportAttempt(_right(0));
    await t.runner.proceed();
    await t.runner.proceed();
    await t.runner.reportAttempt(_right(0));
    await t.runner.reportAttempt(_right(0)); // second tap during feedback
    expect(_trials(t.sink), hasLength(1));
    await t.runner.proceed();
    await t.runner.pause();
    await t.runner.reportAttempt(_right(1));
    expect(_trials(t.sink), hasLength(1));
    await t.runner.resume();
    expect(t.runner.phase, ActivityPhase.play);
  });

  test('pause time is not counted in the duration', () async {
    final t = _runner(demoActivity(questionCount: 2));
    await _toPlay(t.runner);
    t.clock.advance(const Duration(seconds: 10));
    await t.runner.pause();
    t.clock.advance(const Duration(minutes: 5));
    await t.runner.resume();
    t.clock.advance(const Duration(seconds: 5));
    await _playAllCorrect(t.runner);
    expect(t.sink.events.last.payload['durationMs'], 15000);
  });

  test('exit early keeps partial results, no penalty fields', () async {
    final o = _Observer();
    final t = _runner(demoActivity(), observers: [o]);
    await _toPlay(t.runner);
    await t.runner.reportAttempt(_right(0));
    await t.runner.proceed();
    await t.runner.reportAttempt(_wrong(1));
    await t.runner.exitEarly();
    expect(t.runner.phase, ActivityPhase.exitedEarly);
    final ended = t.sink.events.last;
    expect(ended.eventType, ResultEventType.activityEnded);
    expect(ended.payload['completed'], isFalse);
    expect(ended.payload['trialsDone'], 1);
    expect(o.completed, isFalse);
    await t.runner.exitEarly();
    expect(t.sink.ofType(ResultEventType.activityEnded), hasLength(1));
  });

  test('exit from loading writes nothing', () async {
    final t = _runner(demoActivity());
    await t.runner.exitEarly();
    expect(t.runner.phase, ActivityPhase.exitedEarly);
    expect(t.sink.events, isEmpty);
  });

  test('exit after completion moves on to the summary only', () async {
    final t = _runner(demoActivity(questionCount: 2));
    await _toPlay(t.runner);
    await _playAllCorrect(t.runner);
    await t.runner.exitEarly();
    expect(t.runner.phase, ActivityPhase.summary);
    expect(t.sink.ofType(ResultEventType.activityEnded), hasLength(1));
  });

  group('difficulty hook (FR-AS-05)', () {
    Future<_Run> run(DifficultySettings d, _Policy p) async {
      final t = _runner(
        demoActivity(questionCount: 2, difficulty: d),
        policy: p,
      );
      await _toPlay(t.runner);
      await _playAllCorrect(t.runner);
      return t;
    }

    test('fixed (MVP default): policy not consulted, no event', () async {
      final p = _Policy();
      final t = await run(const DifficultySettings(), p);
      expect(p.calls, 0);
      expect(t.sink.ofType(ResultEventType.difficultyRecommendation), isEmpty);
    });

    test('recommend: logged, never applied', () async {
      final t = await run(
        const DifficultySettings(mode: DifficultyMode.recommend),
        _Policy(),
      );
      final e = t.sink.ofType(ResultEventType.difficultyRecommendation).single;
      expect(e.payload['applied'], isFalse);
      expect(e.payload['reasonCode'], 'demo_rule');
      expect(t.sink.types.last, ResultEventType.activityEnded);
    });

    test('locked: never applied, even in auto_within_bounds', () async {
      final t = await run(
        const DifficultySettings(
          mode: DifficultyMode.autoWithinBounds,
          bounds: {'options': DifficultyBounds(min: 2, max: 4)},
          locked: true,
        ),
        _Policy(),
      );
      final e = t.sink.ofType(ResultEventType.difficultyRecommendation).single;
      expect(e.payload['applied'], isFalse);
      expect(e.payload['locked'], isTrue);
    });

    test('canApply: only unlocked auto mode inside bounds', () {
      const rec = DifficultyRecommendation(
        recommended: {'options': 4},
        reasonCode: 'r',
      );
      const auto = DifficultySettings(
        mode: DifficultyMode.autoWithinBounds,
        bounds: {'options': DifficultyBounds(min: 2, max: 4)},
      );
      expect(auto.canApply(rec), isTrue);
      expect(
        const DifficultySettings(
          mode: DifficultyMode.autoWithinBounds,
          bounds: {'options': DifficultyBounds(min: 2, max: 3)},
        ).canApply(rec),
        isFalse,
      );
      expect(const DifficultySettings().canApply(rec), isFalse);
    });
  });

  test('free practice: no assignment, events still valid', () async {
    final session = fictionalPlaySession(isFreePractice: true);
    final t = _runner(demoActivity(questionCount: 2), session: session);
    await _toPlay(t.runner);
    await _playAllCorrect(t.runner);
    expect(t.sink.events.every((e) => e.isFreePractice), isTrue);
    expectValidEventStream(
      t.sink.events,
      activity: demoActivity(questionCount: 2),
      session: session,
      completed: true,
    );
  });

  test('DiscardingResultSink records nothing (preview W05)', () async {
    final runner = ActivityRunner(
      preset: DemoTapPreset(),
      activity: demoActivity(questionCount: 1),
      session: fictionalPlaySession(),
      sink: const DiscardingResultSink(),
    );
    await _toPlay(runner);
    await runner.reportAttempt(_right(0));
    await runner.proceed();
    expect(runner.phase, ActivityPhase.endReward);
  });
}
