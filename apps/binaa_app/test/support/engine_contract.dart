// Shared helpers of the engine contract suite (BK-052) and the G3 test
// (BK-060): the app's engine registry, a wrong option of a trial and a
// full play-through with the activity runner. No goldens, no widgets.
import 'dart:math';

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_engine_bubbles/binaa_engine_bubbles.dart';
import 'package:binaa_engine_build_steps/binaa_engine_build_steps.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_engine_coloring/binaa_engine_coloring.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:binaa_engine_recall/binaa_engine_recall.dart';
import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_engine_story/binaa_engine_story.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Seed of every planned session in these tests.
const int contractSeed = 20261221;

/// Fictional pseudonymous child (no real child data, CLAUDE.md §10).
const String contractChildRef = '00000000-0000-4000-8000-0000000c0a7e';

/// An option no preset offers: never a right answer.
const String notAnOption = '__contract_not_an_option__';

/// The child app's registry, exactly as [engineRegistryProvider] builds it.
EngineRegistry appEngineRegistry() {
  final container = ProviderContainer();
  try {
    return container.read(engineRegistryProvider);
  } finally {
    container.dispose();
  }
}

/// The registry of the dashboard preview (apps/dashboard
/// preview_player.dart): all families with the gap drafts (BK-086).
EngineRegistry previewEngineRegistry() {
  final registry = EngineRegistry();
  registerChoiceFamily(registry, gapDrafts: true);
  registerPairingFamily(registry);
  registerSlotsFamily(registry, gapDrafts: true);
  registerRecallFamily(registry);
  registerSceneFamily(registry);
  registerStoryFamily(registry);
  registerPathFamily(registry);
  // BK-130: games with another gesture (catalog §4.3).
  registerBubblesFamily(registry);
  registerColoringFamily(registry);
  registerBuildFamily(registry);
  return registry;
}

/// Real wrong options of [trial] (cards, bins, places … that are not the
/// answer), or empty when the preset has none (e.g. every card fits, or
/// a path drawn on a canvas). [notAnOption] is checked separately.
List<String> wrongOptionsOf(Trial trial) {
  List<String> except(Iterable<String> all, Set<String> right) => [
    for (final o in all)
      if (!right.contains(o)) o,
  ];
  return switch (trial) {
    ChoiceBoardTrial t => except(
      t.options.map((o) => o.optionId),
      t.acceptedOptionIds,
    ),
    StoryTrial t => wrongOptionsOf(t.question),
    OddOneOutTrial t => except(t.options.map((o) => o.optionId), {
      t.oddOptionId,
    }),
    EmotionFacesTrial t => except(t.options.map((o) => o.optionId), {
      t.answerOptionId,
    }),
    SoundPictureTrial t => except(t.options.map((o) => o.optionId), {
      t.answerOptionId,
    }),
    MatchIdenticalTrial t => except(t.options.map((o) => o.optionId), {
      t.matchOptionId,
    }),
    CategorySortTrial t => except(t.bins.map((b) => b.optionId), {
      t.rightOptionId,
    }),
    HiddenObjectsTrial t => except(
      t.scene.placements.map((p) => p.placementId),
      {t.targetPlacementId},
    ),
    AudioInstructionTrial t => except(t.placements.map((p) => p.placementId), {
      t.targetPlacementId,
    }),
    SpotDifferenceTrial t => [
      for (final p in t.board.original)
        if (!t.board.isDifference(p.placementId)) p.placementId,
    ],
    MemoryCardsTrial t => _memoryMismatch(t),
    OrderedSlotsTrial t => _reversedRow(t),
    DragPuzzleTrial _ => const ['1>0>2>3'],
    RepeatSequenceTrial t => _reversedSequence(t.answerOptionId),
    BubblesTrial t => except(t.bubbles.map((b) => b.bubbleId), t.targetIds),
    ColoringTrial(mode: ColoringMode.model) && final ColoringTrial t => [
      // Everything in the colour of the first part.
      ColoringPreset.optionOf(t, {
        for (final p in t.drawing.active)
          p.partId: t.drawing.active.first.color,
      }),
    ],
    BuildStepsTrial t => [
      ...t.extras,
      if (!t.anyOrder) BuildStepsTrial.optionOf(t.steps.reversed),
    ],
    _ => const [],
  };
}

List<String> _memoryMismatch(MemoryCardsTrial t) {
  final cards = t.board.cards;
  for (final a in cards) {
    for (final b in cards) {
      if (a.itemId != b.itemId) {
        return [MemoryCardsPreset.pairOption(a.cardId, b.cardId)];
      }
    }
  }
  return const [];
}

List<String> _reversedRow(OrderedSlotsTrial t) {
  final reversed = t.acceptedOrders.first.reversed.toList();
  final accepted = t.acceptedOrders.map(OrderedSlotsTrial.optionOf).toSet();
  final option = OrderedSlotsTrial.optionOf(reversed);
  return accepted.contains(option) ? const [] : [option];
}

/// The sequence reversed, or with one tap too many when that is the same.
List<String> _reversedSequence(String answer) {
  final steps = answer.split('>');
  final reversed = steps.reversed.join('>');
  return [reversed == answer ? '$answer>${steps.first}' : reversed];
}

/// Plans [config] with [contractSeed] and checks the engine contract on
/// fresh trials: one trial per question, the modelled answer is right,
/// [notAnOption] and the real wrong options are not.
void checkTrialContract(
  EnginePreset<Trial> preset,
  ActivityConfig config,
  ContentSet content,
) {
  final id = config.activityId.value;
  final trials = preset.planTrials(config, content, Random(contractSeed));
  expect(trials, hasLength(config.questionCount), reason: '$id trials');
  final again = preset.planTrials(config, content, Random(contractSeed));
  expect(
    [for (final t in again) t.itemId],
    [for (final t in trials) t.itemId],
    reason: '$id: same seed, same plan',
  );
  for (var i = 0; i < trials.length; i++) {
    final trial = trials[i];
    expect(trial.itemId, isNotEmpty, reason: '$id trial $i itemId');
    // Wrong options first: boards that remember found pairs (memory,
    // spot the difference) only change on a right answer.
    for (final wrong in [notAnOption, ...wrongOptionsOf(trial)]) {
      final r = preset.evaluate(trial, wrong);
      expect(r.correct, isFalse, reason: '$id trial $i: "$wrong" is wrong');
      expect(r.errorType, isNotNull, reason: '$id trial $i errorType');
    }
    final answer = preset.answerOf(trial);
    expect(
      preset.evaluate(trial, answer).correct,
      isTrue,
      reason: '$id trial $i: answerOf is right',
    );
  }
}

/// Fixed clock: each call is 700 ms after the previous one.
class _StepClock implements PlayClock {
  DateTime _t = DateTime.utc(2026, 12, 21, 9);

  @override
  DateTime now() => _t = _t.add(const Duration(milliseconds: 700));
}

/// Plays [config] from start to end through [ActivityRunner] into a
/// [MemoryResultSink]: one wrong attempt on the first trial where the
/// preset has a wrong option, then the right answer on every trial.
/// Returns the events.
List<ResultEvent> playThrough(
  EnginePreset<Trial> preset,
  ActivityConfig config,
  ContentSet content,
) {
  final sink = MemoryResultSink();
  final runner = ActivityRunner(
    config: config,
    preset: preset,
    trials: preset.planTrials(config, content, Random(contractSeed)),
    sink: sink,
    session: const PlaySessionInfo(
      childRef: contractChildRef,
      appVersion: binaaAppVersion,
    ),
    clock: _StepClock(),
    idRandom: Random(contractSeed),
  )..start();
  final id = config.activityId.value;
  expect(runner.phase, RunnerPhase.play, reason: '$id starts');
  var tried = false;
  while (!runner.isOver) {
    final index = runner.trialIndex;
    if (!tried) {
      final wrong = wrongOptionsOf(runner.trial);
      if (wrong.isNotEmpty) {
        tried = true;
        runner.choose(wrong.first);
        expect(runner.phase, isNot(RunnerPhase.feedbackCorrect), reason: id);
        runner.continueAfterFeedback();
        expect(runner.trialIndex, index, reason: '$id: same trial reopens');
      }
    }
    runner.choose(preset.answerOf(runner.trial));
    expect(
      runner.phase,
      RunnerPhase.feedbackCorrect,
      reason: '$id trial $index: answer accepted',
    );
    runner.continueAfterFeedback();
  }
  expect(runner.phase, RunnerPhase.ended, reason: id);
  runner.dispose();
  return sink.events;
}

/// Checks the FR-RA-01 order of [events] for [config]: `activity_started`,
/// one `trial_result` per question (`hint_shown` may come between), then
/// `activity_ended` with `completed: true`; every event carries the
/// activity, version, engine and session.
void checkEvents(ActivityConfig config, List<ResultEvent> events) {
  final id = config.activityId.value;
  final types = [
    for (final e in events)
      if (e.eventType != ResultEventType.hintShown) e.eventType,
  ];
  expect(types, [
    ResultEventType.activityStarted,
    for (var i = 0; i < config.questionCount; i++) ResultEventType.trialResult,
    ResultEventType.activityEnded,
  ], reason: '$id event order');
  expect(events.first.eventType, ResultEventType.activityStarted);
  expect(events.last.eventType, ResultEventType.activityEnded);
  final trials = events.where(
    (e) => e.eventType == ResultEventType.trialResult,
  );
  expect(
    [for (final e in trials) e.payload['trialIndex']],
    [for (var i = 0; i < config.questionCount; i++) i],
    reason: '$id trial indexes',
  );
  expect(events.last.payload['completed'], isTrue, reason: id);
  expect(events.last.payload['trialsDone'], config.questionCount);
  final sessions = {for (final e in events) e.sessionId};
  expect(sessions, hasLength(1), reason: '$id one session');
  for (final e in events) {
    expect(e.activityId, config.activityId, reason: id);
    expect(e.activityVersion, config.version, reason: id);
    expect(e.engineId, config.engineId, reason: id);
    expect(e.childRef, contractChildRef, reason: id);
  }
}
