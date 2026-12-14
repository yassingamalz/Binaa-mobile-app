import 'dart:convert';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../activity.dart';
import '../contract.dart';
import '../difficulty.dart';
import '../lifecycle.dart';
import '../runner.dart';
import '../runner_view.dart';
import '../scoring.dart';
import 'fakes.dart';

/// One device of the test matrix (CLAUDE.md section 9): logical portrait
/// size and typical safe-area insets.
@immutable
class EngineTestDevice {
  /// Creates a device.
  const EngineTestDevice(
    this.id,
    this.portraitSize, {
    required this.portraitInsets,
    required this.landscapeInsets,
  });

  /// Matrix ID used in file names, e.g. `phone_small`.
  final String id;

  /// Logical size in portrait.
  final Size portraitSize;

  /// Safe-area insets in portrait.
  final EdgeInsets portraitInsets;

  /// Safe-area insets in landscape.
  final EdgeInsets landscapeInsets;

  /// Size in [orientation].
  Size sizeFor(Orientation orientation) =>
      orientation == Orientation.portrait ? portraitSize : portraitSize.flipped;

  /// Insets in [orientation].
  EdgeInsets insetsFor(Orientation orientation) =>
      orientation == Orientation.portrait ? portraitInsets : landscapeInsets;
}

/// Pixel ratio of golden images (2x).
const double engineGoldenPixelRatio = 2;

/// Device matrix of CLAUDE.md section 9 (same values as the app's test
/// helpers).
const List<EngineTestDevice> engineTestDevices = [
  EngineTestDevice(
    'phone_small',
    Size(360, 800),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 16),
    landscapeInsets: EdgeInsets.only(top: 24, left: 16, right: 16),
  ),
  EngineTestDevice(
    'iphone',
    Size(393, 852),
    portraitInsets: EdgeInsets.only(top: 59, bottom: 34),
    landscapeInsets: EdgeInsets.only(left: 59, right: 59, bottom: 21),
  ),
  EngineTestDevice(
    'tablet_android',
    Size(800, 1280),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 24),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 24),
  ),
  EngineTestDevice(
    'ipad11',
    Size(834, 1194),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 20),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 20),
  ),
  EngineTestDevice(
    'ipad13',
    Size(1032, 1376),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 20),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 20),
  ),
];

/// The smallest device of the matrix (`phone_small`).
EngineTestDevice get phoneSmall => engineTestDevices.first;

/// Locales of every engine test: Arabic (RTL, default) and English (LTR).
const List<Locale> engineTestLocales = [Locale('ar'), Locale('en')];

/// Sets the test view to [device] in [orientation]; reset on tear-down.
void setEngineTestDevice(
  WidgetTester tester,
  EngineTestDevice device,
  Orientation orientation,
) {
  final size = device.sizeFor(orientation);
  final insets = device.insetsFor(orientation);
  const r = engineGoldenPixelRatio;
  final padding = FakeViewPadding(
    left: insets.left * r,
    top: insets.top * r,
    right: insets.right * r,
    bottom: insets.bottom * r,
  );
  tester.view
    ..devicePixelRatio = r
    ..physicalSize = size * r
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}

bool _fontsLoaded = false;

/// Loads every font of the test asset bundle (Cairo, Material icons) so
/// goldens show real glyphs. Cairo is also registered under its
/// package-qualified family, which the Benaa theme asks for.
Future<void> loadEngineTestFonts() async {
  if (_fontsLoaded) return;
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>;
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final family = entry['family']! as String;
    final fonts = (entry['fonts']! as List<Object?>)
        .cast<Map<String, Object?>>();
    final names = {
      family,
      if (family == BenaaFonts.family ||
          family == BenaaFonts.qualifiedFamily) ...{
        BenaaFonts.family,
        BenaaFonts.qualifiedFamily,
      },
    };
    for (final name in names) {
      final loader = FontLoader(name);
      for (final font in fonts) {
        loader.addFont(rootBundle.load(font['asset']! as String));
      }
      await loader.load();
    }
  }
  _fontsLoaded = true;
}

/// What the shared contract suite needs to drive one preset
/// (docs/12-architecture.md 8.7). Content must be fictional.
@immutable
class EngineContractFixture {
  /// Creates a fixture.
  ///
  /// [activity] needs at least two trials and at least one hint level so
  /// every lifecycle state can be reached. [answerCorrectly] and
  /// [answerIncorrectly] answer trial `trialIndex` through the UI (taps,
  /// or drags when `tapToPlace` is off); they must not call the runner.
  /// [targets] finds the child's interactive targets in the play area.
  const EngineContractFixture({
    required this.activity,
    required this.answerCorrectly,
    required this.answerIncorrectly,
    required this.itemIdOf,
    required this.targets,
    this.minTargetSize = BenaaSizes.childTouchTarget,
  });

  /// Activity to play (fictional content).
  final ResolvedActivity activity;

  /// Answers trial `trialIndex` correctly through the UI.
  final Future<void> Function(WidgetTester tester, int trialIndex)
  answerCorrectly;

  /// Answers trial `trialIndex` wrongly through the UI.
  final Future<void> Function(WidgetTester tester, int trialIndex)
  answerIncorrectly;

  /// Item ID of trial `trialIndex` (for the timeout state).
  final String Function(int trialIndex) itemIdOf;

  /// Child targets in the play area.
  final Finder targets;

  /// Minimum side of every target (64 dp [Suggestion]; NFR-A11Y-01 floor
  /// 48 dp).
  final double minTargetSize;
}

/// A runner, its sink and clock, as created by [pumpEngine].
class EngineHarness {
  EngineHarness._(this.runner, this.sink, this.clock);

  /// The runner shown.
  final ActivityRunner runner;

  /// Every event written.
  final RecordingResultSink sink;

  /// Fake clock (advance it between actions for response times).
  final FakeEngineClock clock;
}

/// Pumps [preset] playing [activity] inside a themed, localized app in
/// [locale], with a fresh runner on a [RecordingResultSink]. The theme
/// follows the activity's low-stimulation and high-contrast flags.
Future<EngineHarness> pumpEngine(
  WidgetTester tester, {
  required EnginePreset preset,
  required ResolvedActivity activity,
  Locale locale = const Locale('ar'),
  ActivityStageBuilder stageBuilder = ActivityRunnerView.emptyStage,
  ActivityChromeBuilder? chromeBuilder,
  DifficultyPolicy difficultyPolicy = const FixedDifficultyPolicy(),
  List<ScoringObserver> observers = const [],
}) async {
  final sink = RecordingResultSink();
  final clock = FakeEngineClock();
  final runner = ActivityRunner(
    preset: preset,
    activity: activity,
    session: fictionalPlaySession(),
    sink: sink,
    clock: clock,
    difficultyPolicy: difficultyPolicy,
    observers: observers,
    uuid: seededUuid(),
  );
  addTearDown(runner.dispose);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: BenaaTheme.resolve(
        lowStimulation: activity.accessibility.lowStimulation,
        highContrast: activity.accessibility.highContrast,
      ),
      locale: locale,
      localizationsDelegates: benaaLocalizationsDelegates,
      supportedLocales: benaaSupportedLocales,
      home: Scaffold(
        body: SafeArea(
          child: ActivityRunnerView(
            runner: runner,
            stageBuilder: stageBuilder,
            chromeBuilder: chromeBuilder,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return EngineHarness._(runner, sink, clock);
}

/// Pumps frames until nothing is scheduled, for at most [limit] (also ends
/// for engines with idle animations in the standard mode).
Future<void> settleEngine(
  WidgetTester tester, {
  Duration limit = const Duration(seconds: 3),
}) async {
  const step = Duration(milliseconds: 100);
  await tester.pump();
  var elapsed = Duration.zero;
  while (tester.binding.hasScheduledFrame && elapsed < limit) {
    await tester.pump(step);
    elapsed += step;
  }
}

/// Lifecycle phases a fixture can reach (every phase of docs/04 2.4).
const List<ActivityPhase> engineGoldenPhases = ActivityPhase.values;

/// Drives a freshly pumped harness from `loading` to [target] through the
/// runner's public API and the fixture's UI answers.
Future<void> reachPhase(
  WidgetTester tester,
  EngineHarness h,
  EngineContractFixture fixture,
  ActivityPhase target,
) async {
  final r = h.runner;
  Future<void> step(Future<void> Function() action) async {
    await action();
    await settleEngine(tester);
  }

  if (target == ActivityPhase.loading) return;
  await step(r.start);
  if (target == ActivityPhase.intro) return;
  if (target == ActivityPhase.exitedEarly) {
    await step(r.proceed);
    await step(r.proceed);
    await step(r.exitEarly);
    return;
  }
  await step(r.proceed);
  if (target == ActivityPhase.instructions) return;
  await step(r.proceed);
  switch (target) {
    case ActivityPhase.play:
      return;
    case ActivityPhase.paused:
      await step(r.pause);
    case ActivityPhase.hint:
      await step(r.requestHint);
    case ActivityPhase.feedbackTryAgain:
      await fixture.answerIncorrectly(tester, 0);
      await settleEngine(tester);
    case ActivityPhase.feedbackPositive:
      await fixture.answerCorrectly(tester, 0);
      await settleEngine(tester);
    case ActivityPhase.timeout:
      await step(() => r.reportTimeout(fixture.itemIdOf(0)));
    case ActivityPhase.endReward || ActivityPhase.summary:
      for (var i = 0; i < r.trialCount; i++) {
        await fixture.answerCorrectly(tester, i);
        await settleEngine(tester);
        await step(r.proceed);
      }
      if (target == ActivityPhase.summary) await step(r.proceed);
    case ActivityPhase.loading ||
        ActivityPhase.intro ||
        ActivityPhase.instructions ||
        ActivityPhase.exitedEarly:
      break;
  }
  if (r.phase != target) {
    throw TestFailure(
      'Could not reach ${target.wire}: runner is in ${r.phase.wire}',
    );
  }
}
