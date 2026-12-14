import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../activity.dart';
import '../contract.dart';
import '../lifecycle.dart';
import '../registry.dart';
import '../runner_view.dart';
import 'checks.dart';
import 'fakes.dart';
import 'harness.dart';

/// Shared contract test suite every preset must pass
/// (docs/12-architecture.md 8.7; NFR-MAINT-06). Call it from an engine
/// package's test file:
///
/// ```dart
/// void main() => runEngineContractTests(
///   ChoiceFamily(),
///   fixtureFor: (preset) => choiceFixture(preset),
/// );
/// ```
///
/// Per preset it checks: complete metadata and registration by
/// `engineId`; every lifecycle state renders in ar and en on the device
/// matrix (landscape, D8); minimum target size on `phone_small`; valid
/// events for a scripted play-through (FR-RA-01); `exited_early` keeps
/// partial results; no punishment cues in `feedback_try_again`; a tap
/// alternative for every drag; low-stimulation (no idle animation) and
/// high-contrast flags.
///
/// Goldens of the states are produced separately with [engineGoldenTests]
/// so the files live next to each engine package's tests.
void runEngineContractTests(
  EngineFamily family, {
  required EngineContractFixture Function(EnginePreset preset) fixtureFor,
  List<EngineTestDevice> devices = engineTestDevices,
  List<Locale> locales = engineTestLocales,
}) {
  for (final preset in family.presets) {
    group('${preset.engineId} contract', () {
      final fixture = fixtureFor(preset);
      final activity = fixture.activity;

      test('metadata is complete', () {
        expect(preset.maxSchemaVersion, greaterThanOrEqualTo(1));
        expect(preset.eligibleSkills, isNotEmpty);
        expect(preset.eligibleSkills, contains(activity.skills.primary));
        expect(preset.dimensions, isNotEmpty);
        final keys = preset.dimensions.map((d) => d.key).toList();
        expect(keys.toSet().length, keys.length, reason: 'duplicate key');
        expect(preset.paramsSchema['type'], 'object');
        if (preset.usesFlame) {
          expect(family.familyId, startsWith('F5'), reason: 'D3 option C');
        }
        expect(activity.engineId, preset.engineId);
        expect(activity.questionCount, greaterThanOrEqualTo(2));
        expect(activity.hints.enabled, isTrue, reason: 'fixture needs hints');
        expect(activity.maxAttemptsBeforeModel ?? 2, greaterThan(1));
      });

      test('registers by engineId', () {
        final registry = EngineRegistry()..registerFamily(family);
        expect(registry.lookup(preset.engineId), same(preset));
        expect(registry.familyOf(preset.engineId), family.familyId);
        expect(
          registry.availability(preset.engineId, preset.maxSchemaVersion),
          EngineAvailability.playable,
        );
        expect(
          registry.availability(preset.engineId, preset.maxSchemaVersion + 1),
          EngineAvailability.schemaTooNew,
        );
      });

      for (final device in devices) {
        for (final locale in locales) {
          testWidgets('renders every lifecycle state (${locale.languageCode}, '
              '${device.id}, landscape)', (tester) async {
            setEngineTestDevice(tester, device, Orientation.landscape);
            for (final phase in ActivityPhase.values) {
              final h = await pumpEngine(
                tester,
                preset: preset,
                activity: activity,
                locale: locale,
              );
              await reachPhase(tester, h, fixture, phase);
              expect(
                tester.takeException(),
                isNull,
                reason: '${phase.wire} threw',
              );
            }
          });
        }
      }

      testWidgets('child targets meet the minimum size on phone_small', (
        tester,
      ) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        for (final locale in locales) {
          final h = await pumpEngine(
            tester,
            preset: preset,
            activity: activity,
            locale: locale,
          );
          await reachPhase(tester, h, fixture, ActivityPhase.play);
          expectMinimumTargetSize(
            tester,
            fixture.targets,
            min: fixture.minTargetSize,
          );
        }
      });

      testWidgets('scripted play-through emits valid events (FR-RA-01)', (
        tester,
      ) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        final h = await pumpEngine(
          tester,
          preset: preset,
          activity: activity,
          locale: const Locale('en'),
        );
        final r = h.runner;
        await reachPhase(tester, h, fixture, ActivityPhase.play);
        // Trial 0: one wrong attempt, one hint, then correct.
        h.clock.advance(const Duration(seconds: 2));
        await fixture.answerIncorrectly(tester, 0);
        await settleEngine(tester);
        expect(r.phase, ActivityPhase.feedbackTryAgain);
        expect(r.trials, isEmpty, reason: 'try again keeps the trial open');
        while (r.phase == ActivityPhase.feedbackTryAgain ||
            r.phase == ActivityPhase.hint) {
          await r.proceed();
          await settleEngine(tester);
        }
        expect(r.phase, ActivityPhase.play);
        if (r.trials.isEmpty &&
            h.sink.ofType(ResultEventType.hintShown).isEmpty) {
          await r.requestHint();
          await settleEngine(tester);
          await r.proceed();
          await settleEngine(tester);
        }
        h.clock.advance(const Duration(seconds: 3));
        await fixture.answerCorrectly(tester, 0);
        await settleEngine(tester);
        expect(r.phase, ActivityPhase.feedbackPositive);
        await r.proceed();
        await settleEngine(tester);
        for (var i = 1; i < r.trialCount; i++) {
          expect(r.phase, ActivityPhase.play);
          h.clock.advance(const Duration(seconds: 1));
          await fixture.answerCorrectly(tester, i);
          await settleEngine(tester);
          await r.proceed();
          await settleEngine(tester);
        }
        expect(r.phase, ActivityPhase.endReward);
        await r.proceed();
        await settleEngine(tester);
        expect(r.phase, ActivityPhase.summary);

        final events = h.sink.events;
        expectValidEventStream(
          events,
          activity: activity,
          session: fictionalPlaySession(),
          completed: true,
        );
        final trials = [
          for (final e in h.sink.ofType(ResultEventType.trialResult))
            TrialResultPayload.fromJson(e.payload),
        ];
        expect(trials, hasLength(activity.questionCount));
        expect(trials.first.attempts, 2);
        expect(trials.first.hintsUsed, greaterThanOrEqualTo(1));
        expect(trials.first.assisted, isTrue);
        expect(trials.first.outcome, TrialOutcome.correct);
        expect(trials.first.responseTimeMs.first, 2000);
        expect(trials.first.responseTimeMs.last, 5000);
        for (final t in trials.skip(1)) {
          expect(t.independent, isTrue);
          expect(t.attempts, 1);
        }
        expect(h.sink.ofType(ResultEventType.hintShown), isNotEmpty);
      });

      testWidgets('exited_early keeps partial results', (tester) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        final h = await pumpEngine(
          tester,
          preset: preset,
          activity: activity,
          locale: const Locale('en'),
        );
        await reachPhase(tester, h, fixture, ActivityPhase.play);
        await fixture.answerCorrectly(tester, 0);
        await settleEngine(tester);
        await h.runner.proceed();
        await h.runner.exitEarly();
        await settleEngine(tester);
        expect(h.runner.phase, ActivityPhase.exitedEarly);
        expectValidEventStream(
          h.sink.events,
          activity: activity,
          session: fictionalPlaySession(),
          completed: false,
        );
        expect(h.sink.ofType(ResultEventType.trialResult), hasLength(1));
        expect(h.sink.events.last.payload['trialsDone'], 1);
      });

      for (final locale in locales) {
        testWidgets('feedback_try_again shows no punishment cue '
            '(${locale.languageCode})', (tester) async {
          setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
          final h = await pumpEngine(
            tester,
            preset: preset,
            activity: activity,
            locale: locale,
          );
          await reachPhase(tester, h, fixture, ActivityPhase.feedbackTryAgain);
          expectNoPunishmentCues(tester);
          expect(h.runner.trials, isEmpty, reason: 'no lost progress');
        });
      }

      testWidgets('every drag has a tap alternative (tapToPlace)', (
        tester,
      ) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        final tapActivity = activity.copyWith(
          accessibility: activity.accessibility.copyWith(tapToPlace: true),
        );
        final tapFixture = _withActivity(fixture, tapActivity);
        final h = await pumpEngine(
          tester,
          preset: preset,
          activity: tapActivity,
          locale: const Locale('en'),
        );
        await reachPhase(tester, h, tapFixture, ActivityPhase.play);
        expectNoDraggables(tester);
        await fixture.answerCorrectly(tester, 0);
        await settleEngine(tester);
        expect(h.runner.phase, ActivityPhase.feedbackPositive);
        if (!preset.usesDrag) {
          final plain = await pumpEngine(
            tester,
            preset: preset,
            activity: activity,
          );
          await reachPhase(tester, plain, fixture, ActivityPhase.play);
          expectNoDraggables(tester);
        }
      });

      testWidgets('low-stimulation: no idle animation in play and feedback', (
        tester,
      ) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        final calm = activity.copyWith(
          accessibility: activity.accessibility.copyWith(lowStimulation: true),
        );
        final calmFixture = _withActivity(fixture, calm);
        for (final phase in const [
          ActivityPhase.play,
          ActivityPhase.hint,
          ActivityPhase.feedbackPositive,
          ActivityPhase.feedbackTryAgain,
        ]) {
          final h = await pumpEngine(tester, preset: preset, activity: calm);
          await reachPhase(tester, h, calmFixture, phase);
          await expectNoIdleAnimation(tester);
        }
      });

      testWidgets('high-contrast renders the play phases', (tester) async {
        setEngineTestDevice(tester, phoneSmall, Orientation.landscape);
        final strong = activity.copyWith(
          accessibility: activity.accessibility.copyWith(highContrast: true),
        );
        final strongFixture = _withActivity(fixture, strong);
        for (final phase in const [
          ActivityPhase.play,
          ActivityPhase.hint,
          ActivityPhase.feedbackPositive,
          ActivityPhase.feedbackTryAgain,
        ]) {
          final h = await pumpEngine(tester, preset: preset, activity: strong);
          await reachPhase(tester, h, strongFixture, phase);
          expect(tester.takeException(), isNull);
          expectMinimumTargetSize(
            tester,
            fixture.targets,
            min: fixture.minTargetSize,
          );
        }
      });
    });
  }
}

EngineContractFixture _withActivity(
  EngineContractFixture f,
  ResolvedActivity activity,
) => EngineContractFixture(
  activity: activity,
  answerCorrectly: f.answerCorrectly,
  answerIncorrectly: f.answerIncorrectly,
  itemIdOf: f.itemIdOf,
  targets: f.targets,
  minTargetSize: f.minTargetSize,
);

/// Golden harness (docs/04 5.2): one golden per lifecycle state × locale ×
/// device × orientation, named per CLAUDE.md section 6:
/// `<goldenDir>/<backlogId>_<screen>_<phase>_<ar|en>_<device>_<orientation>.png`.
///
/// [screen] defaults to the engine ID without `ENG.`, in lower case. Run
/// `flutter test --update-goldens` to (re)generate the files; the host's
/// [stageBuilder] and [chromeBuilder] supply the non-play screens and the
/// chrome so the goldens match the app.
void engineGoldenTests({
  required String backlogId,
  required EnginePreset preset,
  required EngineContractFixture fixture,
  String? screen,
  List<EngineTestDevice> devices = engineTestDevices,
  List<Locale> locales = engineTestLocales,
  List<Orientation> orientations = const [Orientation.landscape],
  List<ActivityPhase> phases = engineGoldenPhases,
  String goldenDir = 'goldens',
  ActivityStageBuilder stageBuilder = ActivityRunnerView.emptyStage,
  ActivityChromeBuilder? chromeBuilder,
}) {
  final name =
      screen ?? preset.engineId.value.substring('ENG.'.length).toLowerCase();
  for (final device in devices) {
    for (final orientation in orientations) {
      for (final locale in locales) {
        for (final phase in phases) {
          final file =
              '$goldenDir/${backlogId}_${name}_${phase.wire}_'
              '${locale.languageCode}_${device.id}_${orientation.name}.png';
          testWidgets('golden $file', (tester) async {
            await loadEngineTestFonts();
            setEngineTestDevice(tester, device, orientation);
            final h = await pumpEngine(
              tester,
              preset: preset,
              activity: fixture.activity,
              locale: locale,
              stageBuilder: stageBuilder,
              chromeBuilder: chromeBuilder,
            );
            await reachPhase(tester, h, fixture, phase);
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(file),
            );
          });
        }
      }
    }
  }
}
