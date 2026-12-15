// BK-055 test support: ENG.ODD_ONE_OUT playing the sample content set
// content/shared/content-sets/CS-STARTER-01.json (fictional draft content)
// with token-coloured shapes instead of the placeholder pictures, plus a
// small stand-in for the host's start and end screens (the app owns the
// real ones; every text comes from the ARB files).
import 'dart:convert';
import 'dart:io';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
// Test-only: IDs of the fictional fixture activity (see odd_one_out_preset.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Repository root seen from this package (tests run in the package dir).
const String repoRoot = '../../..';

Map<String, Object?> readJson(String path) =>
    jsonDecode(File('$repoRoot/$path').readAsStringSync())
        as Map<String, Object?>;

/// CS-STARTER-01 with the labels of [locale].
ChoiceContentSet starterSet([String locale = 'en']) =>
    ChoiceContentSet.fromJson(
      readJson('content/shared/content-sets/CS-STARTER-01.json'),
      labels: readJson('content/$locale/content-sets/CS-STARTER-01.json'),
    );

/// Seed of the fixture trials (stable goldens).
const int fixtureSeed = 55;

/// Fictional activity `ACT-ODD-0001` (not in content/): illustrative
/// parameter values, not clinical settings.
ResolvedActivity oddActivity({
  int itemsPerTrial = 4,
  bool askWhy = false,
  int questionCount = 3,
  HintConfig hints = const HintConfig(levels: [2, 3, 4]),
  AccessibilitySettings accessibility = const AccessibilitySettings(),
  int? maxAttemptsBeforeModel,
}) => ResolvedActivity(
  activityId: ActivityId('ACT-ODD-0001'),
  activityVersion: 1,
  schemaVersion: 1,
  engineId: OddOneOutPreset.id,
  skills: TargetSkills(
    primary: SkillId('COG.CLS'),
    secondary: [SkillId('ATT.SEL')],
  ),
  questionCount: questionCount,
  developmentalLevel: 'L1',
  difficulty: DifficultySettings(
    label: 'D1',
    values: {'itemsPerTrial': itemsPerTrial},
  ),
  hints: hints,
  accessibility: accessibility,
  maxAttemptsBeforeModel: maxAttemptsBeforeModel,
  engineParams: {
    'itemsPerTrial': itemsPerTrial,
    'basis': 'category',
    'askWhy': askWhy,
  },
);

/// The host hook: trials picked from CS-STARTER-01 with [fixtureSeed].
List<OddOneOutTrial> starterTrials(
  ResolvedActivity activity,
  OddOneOutParams params,
) => OddOneOutTrialPicker.pick(
  contentSet: starterSet(),
  params: params,
  questionCount: activity.questionCount,
  seed: fixtureSeed,
);

/// Token-coloured shapes for the starter items (no content pictures in
/// tests): round fruit, paw-print animals, outlined category pictures.
Widget shapePicture(BuildContext context, ChoiceItem item, double size) {
  final t = BenaaTokens.of(context);
  final (IconData icon, Color color) = switch (item.itemId) {
    'apple' => (Icons.circle, t.primary),
    'banana' => (Icons.circle, t.tertiary),
    'orange' => (Icons.circle, t.secondaryDeep),
    'cat' => (Icons.pets_rounded, t.primaryDark),
    'cow' => (Icons.pets_rounded, t.secondaryDeep),
    'duck' => (Icons.pets_rounded, t.tertiary),
    'category:fruit' => (Icons.circle_outlined, t.ink),
    'category:animals' => (Icons.pets_outlined, t.ink),
    _ => (Icons.square_rounded, t.placeholder),
  };
  return Icon(icon, size: size, color: color);
}

/// The preset under test with the fixture hooks.
OddOneOutPreset fixturePreset() =>
    OddOneOutPreset(trials: starterTrials, picture: shapePicture);

/// The family under test with the fixture hooks.
ChoiceFamily fixtureFamily() =>
    ChoiceFamily(oddOneOutTrials: starterTrials, picture: shapePicture);

/// Contract fixture for [activity] (defaults to [oddActivity]).
EngineContractFixture oddFixture([ResolvedActivity? activity]) {
  final a = activity ?? oddActivity();
  final trials = starterTrials(a, OddOneOutParams.fromJson(a.engineParams));
  OddOneOutTrial trialAt(int i) => trials[i % trials.length];
  return EngineContractFixture(
    activity: a,
    answerCorrectly: (tester, i) async {
      final trial = trialAt(i);
      await tester.tap(find.byKey(oddOneOutItemKey(trial.oddIndex)));
      if (trial.asksWhy) {
        await tester.pump();
        await tester.tap(find.byKey(oddOneOutReasonKey(trial.reasonIndex!)));
      }
    },
    answerIncorrectly: (tester, i) => tester.tap(
      find.byKey(
        oddOneOutItemKey((trialAt(i).oddIndex + 1) % trialAt(i).items.length),
      ),
    ),
    itemIdOf: (i) => trialAt(i).itemId,
    targets: find.byWidgetPredicate(
      (w) =>
          w is ChildTarget &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('odd_one_out_'),
    ),
  );
}

/// Prompt of the chrome: the activity instruction (fictional audio path).
PromptSpec oddPrompt(ActivityRunner r) => PromptSpec(
  id: 'ACT-ODD-0001-${r.trialIndex}',
  audioAsset: 'audio/test/instr_odd_one_out.m4a',
);

/// Stand-in for the host's start and end screens in goldens.
Widget testStage(
  BuildContext context,
  ActivityPhase phase,
  ActivityRunner runner,
) {
  final l10n = AppLocalizations.of(context);
  final t = BenaaTokens.of(context);
  return switch (phase) {
    ActivityPhase.intro => Center(
      child: ContinueButton(
        label: l10n.startNow,
        icon: Icons.play_arrow_rounded,
        onPressed: () => runner.proceed(),
      ),
    ),
    ActivityPhase.endReward => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: BenaaSpacing.lg,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Icon(Icons.star_rounded, size: 72, color: t.star),
            ],
          ),
          Text(
            l10n.playFeedbackCorrect,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          ContinueButton(
            label: l10n.playContinueLabel,
            icon: Icons.arrow_forward_rounded,
            onPressed: () => runner.proceed(),
          ),
        ],
      ),
    ),
    _ => const SizedBox.expand(),
  };
}
