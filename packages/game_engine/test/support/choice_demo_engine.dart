// BK-054: a small demo engine built only from the shared play components
// (PlayGrid, ChildTarget, HintTracker, PlayChrome). Used to prove the
// components with the contract suite and to render the BK-054 goldens.
// Not a real engine: fictional content, no assets, no text.
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Demo family with one preset.
class ChoiceDemoFamily implements EngineFamily {
  @override
  String get familyId => 'F0_DEMO_CHOICE';

  @override
  final List<EnginePreset> presets = [ChoiceDemoPreset()];
}

/// "Find the shape you hear": N shapes, the right one is
/// `trialIndex % N`.
class ChoiceDemoPreset implements EnginePreset {
  @override
  EngineId get engineId => EngineId('ENG.DEMO_CHOICE');

  @override
  int get maxSchemaVersion => 1;

  @override
  Map<String, Object?> get paramsSchema => const {
    'type': 'object',
    'properties': {
      'options': {'type': 'integer', 'minimum': 2, 'maximum': 12},
    },
  };

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.DIS')};

  @override
  List<DifficultyDimension> get dimensions => const [
    DifficultyDimension('options', min: 2, max: 12),
  ];

  @override
  bool get usesFlame => false;

  @override
  bool get usesDrag => false;

  @override
  Widget build(EngineContext context, ResolvedActivity activity) =>
      ChoiceDemoPlayArea(engine: context, activity: activity);
}

/// Shapes of the demo (Material icons, no content assets).
const List<IconData> demoShapes = [
  Icons.star_rounded,
  Icons.favorite_rounded,
  Icons.circle,
  Icons.square_rounded,
  Icons.change_history_rounded,
  Icons.hexagon_rounded,
];

int choiceOptionCount(ResolvedActivity a) =>
    (a.engineParams['options'] as int?) ?? 4;

int choiceCorrect(int trial, int n) => trial % n;

String choiceItemId(int trial) => 'shape-${trial + 1}';

/// Shape colour from the mode tokens.
Color demoShapeColor(BenaaTokens t, int i) =>
    [t.primary, t.secondaryDeep, t.tertiary, t.primaryDark][i % 4];

/// Prompt of trial `trialIndex`: the shape to find, fictional audio path.
PromptSpec choicePrompt(ActivityRunner r) {
  final n = choiceOptionCount(r.activity);
  final correct = choiceCorrect(r.trialIndex, n);
  return PromptSpec(
    id: choiceItemId(r.trialIndex),
    audioAsset: 'audio/test/${choiceItemId(r.trialIndex)}.mp3',
    picture: Builder(
      builder: (context) => Icon(
        demoShapes[correct % demoShapes.length],
        color: demoShapeColor(BenaaTokens.of(context), correct),
      ),
    ),
  );
}

class ChoiceDemoPlayArea extends StatefulWidget {
  const ChoiceDemoPlayArea({
    super.key,
    required this.engine,
    required this.activity,
  });

  final EngineContext engine;
  final ResolvedActivity activity;

  @override
  State<ChoiceDemoPlayArea> createState() => _ChoiceDemoPlayAreaState();
}

class _ChoiceDemoPlayAreaState extends State<ChoiceDemoPlayArea> {
  late final HintTracker _hints = HintTracker.forEngine(
    widget.engine,
    widget.activity.hints,
  );

  @override
  void dispose() {
    _hints.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.engine.phase, _hints]),
    builder: (context, _) {
      final e = widget.engine;
      final n = choiceOptionCount(widget.activity);
      final trial = e.trialIndex;
      final correct = choiceCorrect(trial, n);
      final effects = _hints.effects;
      final phase = e.phase.value;
      // Level 3 removes about half of the distractors (demo rule).
      final removed = effects.reduce
          ? [for (var k = 1; k < n; k++) (correct + k) % n].take(n ~/ 2).toSet()
          : const <int>{};
      final t = BenaaTokens.of(context);
      return PlayGrid(
        itemCount: n,
        itemBuilder: (context, i, size) {
          final state = switch (i) {
            _ when removed.contains(i) => ChildTargetState.removed,
            _ when i == correct && phase == ActivityPhase.feedbackPositive =>
              ChildTargetState.correct,
            _ when i == correct && (effects.model || e.modelPending) =>
              ChildTargetState.modelled,
            _ when i == correct && effects.focus => ChildTargetState.focused,
            _ => ChildTargetState.idle,
          };
          return ChildTarget(
            key: ValueKey('choice_option_$i'),
            state: state,
            onTap: () => e.reportAttempt(
              TrialAttempt(
                itemId: choiceItemId(trial),
                correct: i == correct,
                chosenOptionId: 'shape-opt-$i',
                errorType: i == correct ? null : 'wrong_shape',
              ),
            ),
            child: Icon(
              demoShapes[i % demoShapes.length],
              size: size * 0.55,
              color: demoShapeColor(t, i),
            ),
          );
        },
      );
    },
  );
}

ResolvedActivity choiceActivity({
  int options = 4,
  int questionCount = 3,
  HintConfig hints = const HintConfig(levels: [1, 2, 3, 4]),
  AccessibilitySettings accessibility = const AccessibilitySettings(),
}) => ResolvedActivity(
  activityId: ActivityId('ACT-DEMO-0054'),
  activityVersion: 1,
  schemaVersion: 1,
  engineId: EngineId('ENG.DEMO_CHOICE'),
  skills: TargetSkills(primary: SkillId('VIS.DIS')),
  questionCount: questionCount,
  developmentalLevel: 'L1',
  difficulty: DifficultySettings(label: 'D1', values: {'options': options}),
  hints: hints,
  accessibility: accessibility,
  engineParams: {'options': options},
);

EngineContractFixture choiceFixture([ResolvedActivity? activity]) {
  final a = activity ?? choiceActivity();
  final n = choiceOptionCount(a);
  return EngineContractFixture(
    activity: a,
    answerCorrectly: (tester, trial) => tester.tap(
      find.byKey(ValueKey('choice_option_${choiceCorrect(trial, n)}')),
    ),
    answerIncorrectly: (tester, trial) => tester.tap(
      find.byKey(
        ValueKey('choice_option_${(choiceCorrect(trial, n) + 1) % n}'),
      ),
    ),
    itemIdOf: choiceItemId,
    targets: find.byWidgetPredicate(
      (w) =>
          w is ChildTarget &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('choice_option_'),
    ),
  );
}
