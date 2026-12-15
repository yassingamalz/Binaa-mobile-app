// BK-054: shared play components (prompt player, hint ladder UI,
// feedback without punishment, tap-to-place, play grid, direction).
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/choice_demo_engine.dart';

/// Pumps [child] in a themed, localized app with a [PlayScope].
Future<void> pumpPlay(
  WidgetTester tester,
  Widget child, {
  FakePromptAudio? audio,
  PlaySoundSettings sound = const PlaySoundSettings(),
  Locale locale = const Locale('en'),
  bool lowStimulation = false,
  bool highContrast = false,
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: BenaaTheme.resolve(
        lowStimulation: lowStimulation,
        highContrast: highContrast,
      ),
      locale: locale,
      localizationsDelegates: benaaLocalizationsDelegates,
      supportedLocales: benaaSupportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      home: Scaffold(
        body: PlayScope(
          audio: audio ?? FakePromptAudio(),
          sound: sound,
          child: Center(child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<EngineHarness> pumpChoice(
  WidgetTester tester, {
  required FakePromptAudio audio,
  ResolvedActivity? activity,
  PlaySoundSettings sound = const PlaySoundSettings(),
  Locale locale = const Locale('en'),
}) async {
  setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
  final h = await pumpEngine(
    tester,
    preset: ChoiceDemoPreset(),
    activity: activity ?? choiceActivity(),
    locale: locale,
    chromeBuilder: playChromeBuilder(
      prompt: choicePrompt,
      audio: audio,
      sound: sound,
    ),
  );
  await reachPhase(tester, h, choiceFixture(activity), ActivityPhase.play);
  return h;
}

void main() {
  group('PromptPlayer (FR-CM-06, NFR-A11Y-08)', () {
    testWidgets('autoplays once per prompt and replays on tap', (tester) async {
      final audio = FakePromptAudio();
      const a = PromptSpec(id: 'a', audioAsset: 'audio/test/a.mp3');
      await pumpPlay(
        tester,
        const PromptPlayer(prompt: a),
        audio: audio,
        sound: const PlaySoundSettings(volume: 0.5),
      );
      expect(audio.calls, [const PromptCall('audio/test/a.mp3', 0.5)]);
      await tester.pump();
      expect(audio.prompts, hasLength(1), reason: 'no second autoplay');
      await tester.tap(find.byKey(const ValueKey('play_replay_button')));
      expect(audio.prompts, ['audio/test/a.mp3', 'audio/test/a.mp3']);
      await pumpPlay(
        tester,
        const PromptPlayer(
          prompt: PromptSpec(id: 'b', audioAsset: 'audio/test/b.mp3'),
        ),
        audio: audio,
        sound: const PlaySoundSettings(volume: 0.5),
      );
      expect(audio.prompts.last, 'audio/test/b.mp3');
    });

    testWidgets('no autoplay when switched off; controller replays', (
      tester,
    ) async {
      final audio = FakePromptAudio();
      final controller = PromptPlayerController();
      addTearDown(controller.dispose);
      await pumpPlay(
        tester,
        PromptPlayer(
          controller: controller,
          prompt: const PromptSpec(
            id: 'a',
            audioAsset: 'audio/test/a.mp3',
            autoplay: false,
          ),
        ),
        audio: audio,
      );
      expect(audio.calls, isEmpty);
      controller.replay();
      expect(audio.prompts, ['audio/test/a.mp3']);
    });

    testWidgets('speech off: silent, replay control still visible', (
      tester,
    ) async {
      final audio = FakePromptAudio();
      await pumpPlay(
        tester,
        const PromptPlayer(
          prompt: PromptSpec(id: 'a', audioAsset: 'audio/test/a.mp3'),
        ),
        audio: audio,
        sound: PlaySoundSettings.muted,
      );
      await tester.tap(find.byKey(const ValueKey('play_replay_button')));
      expect(audio.calls, isEmpty);
      expect(find.byKey(const ValueKey('play_replay_button')), findsOne);
    });

    for (final locale in engineTestLocales) {
      testWidgets('replay is a 72 dp control with an ARB label '
          '(${locale.languageCode})', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpPlay(
          tester,
          const PromptPlayer(prompt: PromptSpec(id: 'a')),
          locale: locale,
        );
        final button = find.byKey(const ValueKey('play_replay_button'));
        expect(tester.getSize(button), const Size.square(72));
        final l10n = lookupAppLocalizations(locale);
        expect(find.bySemanticsLabel(l10n.playReplayLabel), findsOne);
        handle.dispose();
      });
    }
  });

  group('PlayChrome', () {
    testWidgets('replay is visible in every play phase', (tester) async {
      final audio = FakePromptAudio();
      final h = await pumpChoice(tester, audio: audio);
      final r = h.runner;
      final replay = find.byKey(const ValueKey('play_replay_button'));
      expect(replay, findsOne);
      expect(audio.prompts, ['audio/test/shape-1.mp3'], reason: 'autoplay');
      await r.requestHint();
      await settleEngine(tester);
      expect(r.phase, ActivityPhase.hint);
      expect(replay, findsOne);
      await choiceFixture().answerIncorrectly(tester, 0);
      await settleEngine(tester);
      expect(r.phase, ActivityPhase.feedbackTryAgain);
      expect(replay, findsOne);
      await tester.tap(find.byKey(const ValueKey('play_continue_button')));
      await settleEngine(tester);
      expect(r.phase, ActivityPhase.play);
      await choiceFixture().answerCorrectly(tester, 0);
      await settleEngine(tester);
      expect(r.phase, ActivityPhase.feedbackPositive);
      expect(replay, findsOne);
      await tester.tap(find.byKey(const ValueKey('play_continue_button')));
      await settleEngine(tester);
      expect(r.trialIndex, 1);
      expect(audio.prompts.last, 'audio/test/shape-2.mp3', reason: 'new trial');
    });

    testWidgets('hint ladder: button, level 1 replays, used up, reset', (
      tester,
    ) async {
      final audio = FakePromptAudio();
      final activity = choiceActivity(hints: const HintConfig(levels: [1, 2]));
      final h = await pumpChoice(tester, audio: audio, activity: activity);
      final r = h.runner;
      final hint = find.byKey(const ValueKey('play_hint_button'));
      await tester.tap(hint);
      await settleEngine(tester);
      expect(r.currentHint?.level, HintLevel.replay);
      expect(audio.prompts, hasLength(2), reason: 'level 1 replays');
      expect(find.byKey(const ValueKey('play_hint_cue_1')), findsOne);
      expect(find.text('Let\'s listen again'), findsOne);
      await tester.tap(hint);
      await settleEngine(tester);
      expect(r.currentHint?.level, HintLevel.focus);
      expect(
        tester
            .widget<ChildTarget>(find.byKey(const ValueKey('choice_option_0')))
            .state,
        ChildTargetState.focused,
      );
      // Ladder used up: the button stays but does nothing.
      await tester.tap(hint);
      await settleEngine(tester);
      expect(h.sink.ofType(ResultEventType.hintShown), hasLength(2));
      // Next trial: the ladder is available again.
      await choiceFixture(activity).answerCorrectly(tester, 0);
      await settleEngine(tester);
      await r.proceed();
      await settleEngine(tester);
      await tester.tap(hint);
      await settleEngine(tester);
      expect(r.currentHint?.level, HintLevel.replay);
    });

    testWidgets('effects persist after the hint phase (reduce, model)', (
      tester,
    ) async {
      final audio = FakePromptAudio();
      final activity = choiceActivity(hints: const HintConfig(levels: [3, 4]));
      final h = await pumpChoice(tester, audio: audio, activity: activity);
      await h.runner.requestHint();
      await settleEngine(tester);
      await h.runner.proceed();
      await settleEngine(tester);
      expect(h.runner.phase, ActivityPhase.play);
      ChildTargetState stateOf(int i) => tester
          .widget<ChildTarget>(find.byKey(ValueKey('choice_option_$i')))
          .state;
      expect(
        [for (var i = 0; i < 4; i++) stateOf(i)]
            .where((s) => s == ChildTargetState.removed),
        hasLength(2),
      );
      await h.runner.requestHint();
      await settleEngine(tester);
      expect(stateOf(0), ChildTargetState.modelled);
      expect(
        find.byKey(const ValueKey('child_target_badge_modelled')),
        findsOne,
      );
    });

    testWidgets('HintTracker effects accumulate and reset per trial', (
      tester,
    ) async {
      final h = await pumpChoice(tester, audio: FakePromptAudio());
      final tracker = HintTracker.forRunner(h.runner);
      addTearDown(tracker.dispose);
      expect(tracker.effects, HintEffects.none);
      await h.runner.requestHint();
      await h.runner.requestHint();
      expect(tracker.steps.map((s) => s.level), [1, 2]);
      expect(tracker.effects, const HintEffects(replay: true, focus: true));
      expect(tracker.hasNext, isTrue);
      await h.runner.proceed();
      await settleEngine(tester);
      await choiceFixture().answerCorrectly(tester, 0);
      await settleEngine(tester);
      await h.runner.proceed();
      expect(tracker.steps, isEmpty);
      expect(tracker.effects, HintEffects.none);
    });
  });

  group('Feedback (FR-CM-08, NFR-SAFE-02, NFR-A11Y-06/07)', () {
    for (final (name, low, high) in [
      ('standard', false, false),
      ('low_stimulation', true, false),
      ('high_contrast', false, true),
    ]) {
      testWidgets('try again is neutral in $name mode', (tester) async {
        final audio = FakePromptAudio();
        final h = await pumpChoice(
          tester,
          audio: audio,
          activity: choiceActivity(
            accessibility: AccessibilitySettings(
              lowStimulation: low,
              highContrast: high,
            ),
          ),
        );
        await choiceFixture().answerIncorrectly(tester, 0);
        await settleEngine(tester);
        expect(h.runner.phase, ActivityPhase.feedbackTryAgain);
        expectNoPunishmentCues(tester);
        expect(find.byKey(const ValueKey('play_feedback_try_again')), findsOne);
        expect(audio.cues, [
          CueCall(FeedbackCue.tryAgain, 1, soft: low),
        ], reason: 'neutral cue, softer in low stimulation');
        expect(find.byIcon(Icons.star_rounded), findsWidgets);
        // Nothing is taken away; the same trial stays open.
        await tester.tap(find.byKey(const ValueKey('play_continue_button')));
        await settleEngine(tester);
        expect(h.runner.phase, ActivityPhase.play);
        expect(h.runner.trialIndex, 0);
        expect(h.runner.trials, isEmpty);
      });
    }

    testWidgets('positive: cue and star; effects off: silent', (tester) async {
      final audio = FakePromptAudio();
      await pumpChoice(
        tester,
        audio: audio,
        sound: const PlaySoundSettings(effects: false),
      );
      await choiceFixture().answerCorrectly(tester, 0);
      await settleEngine(tester);
      expect(find.byKey(const ValueKey('play_feedback_star')), findsOne);
      expect(audio.cues, isEmpty);
      expect(audio.prompts, hasLength(1), reason: 'speech still on');
    });

    testWidgets('low stimulation: nothing keeps moving', (tester) async {
      final audio = FakePromptAudio();
      await pumpChoice(
        tester,
        audio: audio,
        activity: choiceActivity(
          accessibility: const AccessibilitySettings(lowStimulation: true),
        ),
      );
      await choiceFixture().answerCorrectly(tester, 0);
      await tester.pump();
      await expectNoIdleAnimation(tester);
      expect(
        audio.cues.single,
        const CueCall(FeedbackCue.positive, 1, soft: true),
      );
      final scale = tester.widget<AnimatedScale>(
        find.descendant(
          of: find.byKey(const ValueKey('choice_option_0')),
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(scale.scale, 1, reason: 'no bounce in low stimulation');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('play_feedback_positive')),
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
    });

    testWidgets('reduced motion (OS) turns off movement', (tester) async {
      await pumpPlay(
        tester,
        const ChildTarget(
          state: ChildTargetState.correct,
          child: Icon(Icons.star_rounded),
        ),
        disableAnimations: true,
      );
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    });

    testWidgets('autoContinueAfter continues once', (tester) async {
      var continued = 0;
      await pumpPlay(
        tester,
        PlayFeedback(
          kind: PlayFeedbackKind.positive,
          autoContinueAfter: const Duration(seconds: 2),
          onContinue: () => continued++,
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(continued, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(continued, 1);
      await tester.tap(find.byKey(const ValueKey('play_continue_button')));
      expect(continued, 1);
    });
  });

  group('Tap-to-place (FR-CM-12, NFR-A11Y-09)', () {
    Widget board(PlacementController<String> c, List<String> placed) =>
        StatefulBuilder(
          builder: (context, setState) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 64,
            children: [
              PlaceSource<String>(
                key: const ValueKey('source'),
                controller: c,
                item: 'apple',
                builder: (context, active) => Container(
                  width: 80,
                  height: 80,
                  decoration: placementDecoration(context, active: active),
                ),
              ),
              PlaceTarget<String>(
                key: const ValueKey('target'),
                controller: c,
                onPlace: placed.add,
                builder: (context, active) => Container(
                  width: 120,
                  height: 120,
                  decoration: placementDecoration(context, active: active),
                ),
              ),
            ],
          ),
        );

    testWidgets('tap item, then tap target; no drag widgets', (tester) async {
      final c = PlacementController<String>(tapToPlace: true);
      addTearDown(c.dispose);
      final placed = <String>[];
      await pumpPlay(tester, board(c, placed));
      expectNoDraggables(tester);
      await tester.tap(find.byKey(const ValueKey('target')));
      expect(placed, isEmpty, reason: 'nothing picked up yet');
      await tester.tap(find.byKey(const ValueKey('source')));
      await tester.pump();
      expect(c.picked, 'apple');
      await tester.tap(find.byKey(const ValueKey('target')));
      await tester.pump();
      expect(placed, ['apple']);
      expect(c.picked, isNull);
    });

    testWidgets('tapping the picked item again puts it down', (tester) async {
      final c = PlacementController<String>(tapToPlace: true)..pick('a');
      addTearDown(c.dispose);
      c.pick('a');
      expect(c.picked, isNull);
    });

    testWidgets('drag mode: drag works and the tap path stays', (tester) async {
      final c = PlacementController<String>(tapToPlace: false);
      addTearDown(c.dispose);
      final placed = <String>[];
      await pumpPlay(tester, board(c, placed));
      expect(find.byType(Draggable<String>), findsOne);
      await tester.drag(
        find.byKey(const ValueKey('source')),
        tester.getCenter(find.byKey(const ValueKey('target'))) -
            tester.getCenter(find.byKey(const ValueKey('source'))),
      );
      await tester.pumpAndSettle();
      expect(placed, ['apple']);
      await tester.tap(find.byKey(const ValueKey('source')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('target')));
      expect(placed, ['apple', 'apple']);
    });
  });

  group('PlayGrid (NFR-A11Y-01, NFR-DEV-05, NFR-L10N-04)', () {
    testWidgets('pages instead of shrinking below 64 dp', (tester) async {
      setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
      GridFit? fit;
      await pumpPlay(
        tester,
        SizedBox(
          width: 400,
          height: 200,
          child: PlayGrid(
            itemCount: 20,
            onFit: (f) => fit = f,
            itemBuilder: (context, i, size) => ChildTarget(
              key: ValueKey('t$i'),
              onTap: () {},
              child: Text('$i'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(fit!.paged, isTrue);
      expectMinimumTargetSize(
        tester,
        find.byType(ChildTarget),
        min: BenaaSizes.childTouchTarget,
      );
      expect(find.byKey(const ValueKey('t0')), findsOne);
      final perPage = fit!.itemsPerPage;
      expect(find.byKey(ValueKey('t$perPage')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('play_grid_next')));
      await tester.pump();
      expect(find.byKey(ValueKey('t$perPage')), findsOne);
      expect(find.byKey(const ValueKey('t0')), findsNothing);
      expectMinimumTargetSize(
        tester,
        find.byKey(const ValueKey('play_grid_next')),
        min: BenaaSizes.childTouchTarget,
      );
    });

    for (final locale in engineTestLocales) {
      testWidgets('first item at the start edge (${locale.languageCode})', (
        tester,
      ) async {
        await pumpPlay(
          tester,
          SizedBox(
            width: 600,
            height: 200,
            child: PlayGrid(
              itemCount: 3,
              itemBuilder: (context, i, size) =>
                  ChildTarget(key: ValueKey('t$i'), child: Text('$i')),
            ),
          ),
          locale: locale,
        );
        final x0 = tester.getCenter(find.byKey(const ValueKey('t0'))).dx;
        final x2 = tester.getCenter(find.byKey(const ValueKey('t2'))).dx;
        if (locale.languageCode == 'ar') {
          expect(x0, greaterThan(x2), reason: 'Arabic starts on the right');
        } else {
          expect(x0, lessThan(x2));
        }
      });
    }

    testWidgets('targets are at least 64 dp on phone_small', (tester) async {
      final h = await pumpChoice(tester, audio: FakePromptAudio());
      expect(h.runner.phase, ActivityPhase.play);
      expectMinimumTargetSize(
        tester,
        choiceFixture().targets,
        min: BenaaSizes.childTouchTarget,
      );
      expectMinimumTargetSize(
        tester,
        find.byKey(const ValueKey('play_hint_button')),
        min: BenaaSizes.childTouchTarget,
      );
    });
  });

  group('DirectionLayout (NFR-L10N-04)', () {
    test('edges, forward step and reading positions', () {
      const rtl = DirectionHelper(TextDirection.rtl);
      const ltr = DirectionHelper(TextDirection.ltr);
      expect(rtl.startEdge, Alignment.centerRight);
      expect(ltr.startEdge, Alignment.centerLeft);
      expect(rtl.endEdge, Alignment.centerLeft);
      expect(rtl.forward(10), -10);
      expect(ltr.forward(10), 10);
      double x(DirectionHelper d, int i) =>
          d.readingX(index: i, count: 3, itemWidth: 100, gap: 10, width: 320);
      expect([for (var i = 0; i < 3; i++) x(ltr, i)], [0, 110, 220]);
      expect([for (var i = 0; i < 3; i++) x(rtl, i)], [220, 110, 0]);
    });

    testWidgets('content pictures mirror only when the asset asks', (
      tester,
    ) async {
      const rtl = DirectionHelper(TextDirection.rtl);
      const ltr = DirectionHelper(TextDirection.ltr);
      const pic = SizedBox(width: 10, height: 10);
      expect(rtl.contentPicture(pic), same(pic));
      expect(rtl.contentPicture(pic, mirrorInRtl: true), isA<Transform>());
      expect(ltr.contentPicture(pic, mirrorInRtl: true), same(pic));
      await pumpPlay(
        tester,
        Builder(
          builder: (context) => Text(directionOf(context).isRtl ? 'r' : 'l'),
        ),
        locale: const Locale('ar'),
      );
      expect(find.text('r'), findsOne);
    });
  });
}
