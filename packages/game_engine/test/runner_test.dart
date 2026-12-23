import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Minimal activity JSON (catalog §2.2) for the tests.
Map<String, Object?> activityJson({
  List<int> levels = const [1, 2, 4],
  int? afterWrong,
  int? model = 3,
  int questions = 2,
}) => {
  'schemaVersion': 1,
  'activityId': 'ACT-TEST-0001',
  'version': 2,
  'engineId': 'ENG.TEST_PICK',
  'locales': ['ar', 'en'],
  'domain': 'VIS',
  'targetSkills': {
    'primary': 'VIS.DSC',
    'secondary': ['COG.CLS'],
  },
  'difficulty': 'D1',
  'instructions': {
    'ar': {'text': 'instruction', 'audio': 'ar/a.mp3'},
    'en': {'text': 'instruction'},
  },
  'questionCount': questions,
  'hints': {
    'levels': levels,
    'trigger': {'button': true, 'afterWrongAttempts': afterWrong},
  },
  'attemptsBeforeModel': model,
  'engineParams': {},
  'contentRef': {'contentSetId': 'CS-TEST-01'},
  'review': {'status': 'draft'},
};

class _Trial extends Trial {
  const _Trial(this.itemId);
  @override
  final String itemId;
}

/// A trivial preset: option "right" is correct.
class _Pick extends EnginePreset<_Trial> {
  @override
  EngineId get engineId => EngineId('ENG.TEST_PICK');
  @override
  String get familyId => 'F_TEST';
  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.DSC')};
  @override
  void validate(ActivityConfig config, ContentSet content) {}
  @override
  List<_Trial> planTrials(ActivityConfig c, ContentSet s, Random r) => [
    for (var i = 0; i < c.questionCount; i++) _Trial('item$i'),
  ];
  @override
  TrialResponse evaluate(_Trial trial, String optionId) => optionId == 'right'
      ? const TrialResponse.correct()
      : TrialResponse.incorrect('wrong_pick', errorDetail: optionId);
  @override
  String answerOf(_Trial trial) => 'right';
  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      const SizedBox();
}

class _Clock implements PlayClock {
  DateTime t = DateTime(2026, 12, 9, 10);
  @override
  DateTime now() => t;
  void tick(int ms) => t = t.add(Duration(milliseconds: ms));
}

const _child = '6f1c2a9e-1d3b-4b7a-9a51-0c2f6a1e7b44';

void main() {
  late _Clock clock;
  late MemoryResultSink sink;

  ActivityRunner runner(Map<String, Object?> json) {
    final config = ActivityConfig.fromJson(json);
    final preset = _Pick();
    return ActivityRunner(
      config: config,
      preset: preset,
      trials: preset.planTrials(config, _content, Random(1)),
      sink: sink,
      session: const PlaySessionInfo(childRef: _child, appVersion: '0.1.0'),
      clock: clock,
      idRandom: Random(7),
    );
  }

  setUp(() {
    clock = _Clock();
    sink = MemoryResultSink();
  });

  List<String> types() => [for (final e in sink.events) e.eventType.wire];

  test('a right answer on every trial completes the activity', () {
    final r = runner(activityJson())..start();
    expect(r.phase, RunnerPhase.play);
    clock.tick(1500);
    r.choose('right');
    expect(r.phase, RunnerPhase.feedbackCorrect);
    expect(r.doneTrials, 1);
    r.continueAfterFeedback();
    expect(r.trialIndex, 1);
    r.choose('right');
    r.continueAfterFeedback();
    expect(r.phase, RunnerPhase.ended);
    expect(types(), [
      'activity_started',
      'trial_result',
      'trial_result',
      'activity_ended',
    ]);
    final first = TrialResultPayload.fromJson(sink.events[1].payload);
    expect(first.outcome, TrialOutcome.correct);
    expect(first.attempts, 1);
    expect(first.independent, isTrue);
    expect(first.responseTimeMs.first, 1500);
    expect(sink.events.last.payload['completed'], isTrue);
    // Every event carries the same session and the activity's version.
    expect({for (final e in sink.events) e.sessionId}.length, 1);
    expect(sink.events.every((e) => e.activityVersion == 2), isTrue);
    expect(sink.events.every((e) => e.isFreePractice), isTrue);
  });

  test('a wrong answer keeps the same trial open, with no penalty', () {
    final r = runner(activityJson())..start();
    r.choose('left');
    expect(r.phase, RunnerPhase.feedbackTryAgain);
    expect(r.wrongOptionId, 'left');
    expect(r.doneTrials, 0);
    r.continueAfterFeedback();
    expect(r.phase, RunnerPhase.play);
    expect(r.trialIndex, 0);
    r.choose('right');
    final p = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(p.outcome, TrialOutcome.correct);
    expect(p.attempts, 2);
    expect(p.errorType, 'wrong_pick');
    expect(p.errorDetail, 'left');
  });

  test('errorDetail follows the last wrong answer and resets per trial', () {
    final r = runner(activityJson(model: null))..start();
    r.choose('left');
    r.continueAfterFeedback();
    r.choose('up');
    r.continueAfterFeedback();
    r.choose('right');
    final first = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(first.errorDetail, 'up');
    r.continueAfterFeedback();
    r.choose('right');
    final second = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(second.errorType, isNull);
    expect(second.errorDetail, isNull);
    expect(sink.events.last.payload.containsKey('errorDetail'), isTrue);
  });

  test('after the configured attempts the answer is shown (modelled)', () {
    final r = runner(activityJson(model: 2))..start();
    r.choose('left');
    r.continueAfterFeedback();
    r.choose('left');
    expect(r.phase, RunnerPhase.modelling);
    expect(r.hintLevel, 4);
    r.choose('left'); // ignored as an answer, the answer stays shown
    expect(r.phase, RunnerPhase.modelling);
    r.choose('right');
    final p = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(p.outcome, TrialOutcome.modelled);
    expect(p.assisted, isTrue);
    expect(p.highestHintLevel, 4);
    expect(types(), contains('hint_shown'));
  });

  test('the hint button climbs the configured ladder only', () {
    final r = runner(activityJson(levels: [1, 2]))..start();
    expect(r.canHint, isTrue);
    expect(r.requestHint(), 1);
    expect(r.requestHint(), 2);
    expect(r.canHint, isFalse);
    expect(r.requestHint(), isNull);
    r.choose('right');
    final p = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(p.hintsUsed, 2);
    expect(p.assisted, isTrue);
    expect(p.independent, isFalse);
    // The next trial starts without hints.
    r.continueAfterFeedback();
    expect(r.hintLevel, 0);
  });

  test('a hint comes by itself after N wrong attempts', () {
    final r = runner(activityJson(afterWrong: 1, model: null))..start();
    r.choose('left');
    r.continueAfterFeedback();
    expect(r.hintLevel, 1);
    final hint = sink.events.last;
    expect(hint.eventType, ResultEventType.hintShown);
    expect(hint.payload['trigger'], 'auto_after_errors');
  });

  test('no hints at all when the activity has none', () {
    final r = runner(activityJson(levels: []))..start();
    expect(r.canHint, isFalse);
    expect(r.requestHint(), isNull);
  });

  test('pause blocks answers and is not counted as response time', () {
    final r = runner(activityJson())..start();
    clock.tick(1000);
    r.pause();
    r.choose('right');
    expect(r.phase, RunnerPhase.play);
    clock.tick(60000);
    r.resume();
    clock.tick(500);
    r.choose('right');
    final p = TrialResultPayload.fromJson(sink.events.last.payload);
    expect(p.responseTimeMs.first, 1500);
  });

  test('leaving early keeps the partial results', () {
    final r = runner(activityJson(questions: 3))..start();
    r.choose('right');
    r.continueAfterFeedback();
    r.exitEarly();
    expect(r.phase, RunnerPhase.exitedEarly);
    final end = sink.events.last;
    expect(end.eventType, ResultEventType.activityEnded);
    expect(end.payload['completed'], isFalse);
    expect(end.payload['trialsDone'], 1);
    expect(end.payload['trialsTotal'], 3);
    r.exitEarly();
    expect(types().where((t) => t == 'activity_ended').length, 1);
  });

  group('activity config', () {
    test('names the wrong field', () {
      ActivityDataException error(Map<String, Object?> json) {
        try {
          ActivityConfig.fromJson(json);
        } on ActivityDataException catch (e) {
          return e;
        }
        fail('no error');
      }

      expect(
        error({...activityJson(), 'questionCount': 0}).path,
        'questionCount',
      );
      expect(error({...activityJson(), 'engineId': 'odd'}).path, 'engineId');
      expect(
        error({
          ...activityJson(),
          'instructions': {
            'ar': {'text': 'x'},
          },
        }).path,
        'instructions.en',
      );
      expect(
        error({
          ...activityJson(levels: [2, 1]),
        }).path,
        'hints.levels[1]',
      );
      expect(
        error({...activityJson(), 'schemaVersion': 2}).path,
        'schemaVersion',
      );
    });

    test('topic: optional, and one of a newer app is no error (BK-143)', () {
      ActivityTopic? topic(Object? v) =>
          ActivityConfig.fromJson({...activityJson(), 'topic': v}).topic;
      expect(ActivityConfig.fromJson(activityJson()).topic, isNull);
      expect(topic('birds'), ActivityTopic.birds);
      expect(topic('from_later'), isNull);
    });

    test('reads instructions per locale', () {
      final c = ActivityConfig.fromJson(activityJson());
      expect(c.instructions[ContentLocale.ar]!.audio, 'ar/a.mp3');
      expect(c.instructions[ContentLocale.en]!.audio, isNull);
      expect(c.skillIds.map((s) => s.value), ['VIS.DSC', 'COG.CLS']);
    });
  });

  group('content', () {
    test('strings change with the child when the content says so', () {
      final s = ContentStrings.fromJson(ContentLocale.ar, {
        'instruction': {'boy': 'اختر', 'girl': 'اختاري'},
        'title': 'عنوان',
      });
      expect(s.text('instruction'), 'اختر');
      expect(s.text('instruction', addressee: Addressee.girl), 'اختاري');
      expect(s.text('title', addressee: Addressee.girl), 'عنوان');
    });

    test('rejects duplicate items and unknown shapes', () {
      expect(
        () => ContentSet.fromJson({
          'contentSetId': 'CS-TEST-01',
          'version': 1,
          'items': [_item('a'), _item('a')],
        }),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'items[1].itemId',
          ),
        ),
      );
      expect(
        () => ContentSet.fromJson({
          'contentSetId': 'CS-TEST-01',
          'version': 1,
          'items': [
            {
              ..._item('a'),
              'visual': {'kind': 'shape', 'shape': 'blob', 'color': 'blue'},
            },
          ],
        }),
        throwsA(
          isA<ActivityDataException>().having(
            (e) => e.path,
            'path',
            'items[0].visual.shape',
          ),
        ),
      );
    });
  });

  group('registry', () {
    test('refuses unknown engines and ineligible skills', () {
      final registry = EngineRegistry()..register(_Pick());
      final config = ActivityConfig.fromJson(activityJson());
      expect(registry.resolve(config, _content), isA<_Pick>());
      expect(() => registry.register(_Pick()), throwsStateError);
      final other = ActivityConfig.fromJson({
        ...activityJson(),
        'engineId': 'ENG.UNKNOWN',
      });
      expect(
        () => registry.resolve(other, _content),
        throwsA(isA<UnsupportedActivityException>()),
      );
      final skill = ActivityConfig.fromJson({
        ...activityJson(),
        'targetSkills': {'primary': 'COG.MEM'},
      });
      expect(
        () => registry.resolve(skill, _content),
        throwsA(isA<ActivityDataException>()),
      );
    });
  });

  test('random UUIDs are version 4', () {
    final id = randomUuid(Random(3));
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(id),
      isTrue,
    );
  });
}

Map<String, Object?> _item(String id) => {
  'itemId': id,
  'visual': {'kind': 'shape', 'shape': 'circle', 'color': 'blue'},
  'label': id,
  'tags': {'shape': 'circle'},
};

final _content = ContentSet.fromJson({
  'contentSetId': 'CS-TEST-01',
  'version': 1,
  'items': [_item('a')],
});
