// Tiny demo engine used only in this package's tests, to prove that the
// shared contract suite and the golden harness work (BK-052). Not a real
// engine: no text, no assets, fictional content only.
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Demo family with one preset.
class DemoFamily implements EngineFamily {
  @override
  String get familyId => 'F0_DEMO';

  @override
  final List<EnginePreset> presets = [DemoTapPreset()];
}

/// "Tap the marked circle": N options, the correct one is
/// `trialIndex % N`.
class DemoTapPreset implements EnginePreset {
  @override
  EngineId get engineId => EngineId('ENG.DEMO_TAP');

  @override
  int get maxSchemaVersion => 1;

  @override
  Map<String, Object?> get paramsSchema => const {
    'type': 'object',
    'properties': {
      'options': {'type': 'integer', 'minimum': 2, 'maximum': 4},
    },
  };

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.DIS')};

  @override
  List<DifficultyDimension> get dimensions => const [
    DifficultyDimension('options', min: 2, max: 4),
  ];

  @override
  bool get usesFlame => false;

  @override
  bool get usesDrag => false;

  @override
  Widget build(EngineContext context, ResolvedActivity activity) =>
      _DemoPlayArea(context: context, activity: activity);
}

int demoOptionCount(ResolvedActivity a) =>
    (a.engineParams['options'] as int?) ?? 3;

class _DemoPlayArea extends StatelessWidget {
  const _DemoPlayArea({required this.context, required this.activity});

  final EngineContext context;
  final ResolvedActivity activity;

  @override
  Widget build(BuildContext buildContext) {
    final colors = Theme.of(buildContext).colorScheme;
    final n = demoOptionCount(activity);
    final fit = context.metrics.fitGrid(n);
    final trial = context.trialIndex;
    final correct = trial % n;
    final phase = context.phase.value;
    final focus =
        phase == ActivityPhase.hint &&
        (context.currentHint?.level ?? 0) >= HintLevel.focus;
    final calm = context.accessibility.lowStimulation;
    return Center(
      child: Wrap(
        spacing: context.metrics.gap,
        runSpacing: context.metrics.gap,
        children: [
          for (var i = 0; i < n; i++)
            AnimatedScale(
              key: ValueKey('demo_option_$i'),
              duration: calm
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              scale: phase == ActivityPhase.feedbackPositive && i == correct
                  ? 1.1
                  : 1,
              child: SizedBox.square(
                dimension: fit.targetSize,
                child: Material(
                  shape: CircleBorder(
                    side: BorderSide(
                      width: focus && i == correct ? 4 : 2,
                      color: focus && i == correct
                          ? colors.tertiary
                          : colors.outline,
                    ),
                  ),
                  color: i == correct
                      ? colors.primary
                      : colors.surfaceContainer,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => context.reportAttempt(
                      TrialAttempt(
                        itemId: demoItemId(trial),
                        correct: i == correct,
                        chosenOptionId: 'opt-$i',
                        errorType: i == correct ? null : 'wrong_option',
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String demoItemId(int trial) => 'item-${trial + 1}';

ResolvedActivity demoActivity({
  int questionCount = 3,
  HintConfig hints = const HintConfig(levels: [1, 2, 4]),
  DifficultySettings difficulty = const DifficultySettings(
    label: 'D1',
    values: {'options': 3},
  ),
  int? maxAttemptsBeforeModel,
  AccessibilitySettings accessibility = const AccessibilitySettings(),
}) => ResolvedActivity(
  activityId: ActivityId('ACT-DEMO-0001'),
  activityVersion: 1,
  schemaVersion: 1,
  engineId: EngineId('ENG.DEMO_TAP'),
  skills: TargetSkills(primary: SkillId('VIS.DIS')),
  questionCount: questionCount,
  developmentalLevel: 'L1',
  difficulty: difficulty,
  hints: hints,
  accessibility: accessibility,
  maxAttemptsBeforeModel: maxAttemptsBeforeModel,
  engineParams: const {'options': 3},
);

EngineContractFixture demoFixture([ResolvedActivity? activity]) {
  final a = activity ?? demoActivity();
  final n = demoOptionCount(a);
  return EngineContractFixture(
    activity: a,
    answerCorrectly: (tester, trial) =>
        tester.tap(find.byKey(ValueKey('demo_option_${trial % n}'))),
    answerIncorrectly: (tester, trial) =>
        tester.tap(find.byKey(ValueKey('demo_option_${(trial + 1) % n}'))),
    itemIdOf: demoItemId,
    targets: find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('demo_option_'),
    ),
  );
}
