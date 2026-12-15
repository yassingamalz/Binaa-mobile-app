// BK-055 goldens (CLAUDE.md sections 6 and 9): ENG.ODD_ONE_OUT inside the
// shared play chrome, start / play / hint / correct / try again / end ×
// ar/en × the device matrix, landscape (D8). Names from the shared
// harness: BK-055_odd_one_out_<phase>_<ar|en>_<device>_landscape.png.
// The askWhy step: BK-055_odd_one_out_why_<ar|en>_<device>_landscape.png.
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/odd_one_out_fixture.dart';

void main() {
  final chrome = playChromeBuilder(prompt: oddPrompt, audio: FakePromptAudio());

  engineGoldenTests(
    backlogId: 'BK-055',
    preset: fixturePreset(),
    fixture: oddFixture(),
    phases: const [
      ActivityPhase.intro,
      ActivityPhase.play,
      ActivityPhase.hint,
      ActivityPhase.feedbackPositive,
      ActivityPhase.feedbackTryAgain,
      ActivityPhase.endReward,
    ],
    stageBuilder: testStage,
    chromeBuilder: chrome,
  );

  for (final device in engineTestDevices) {
    for (final locale in engineTestLocales) {
      final file =
          'goldens/BK-055_odd_one_out_why_${locale.languageCode}_'
          '${device.id}_landscape.png';
      testWidgets('golden $file', (tester) async {
        await loadEngineTestFonts();
        setEngineTestDevice(tester, device, Orientation.landscape);
        final activity = oddActivity(askWhy: true);
        final h = await pumpEngine(
          tester,
          preset: fixturePreset(),
          activity: activity,
          locale: locale,
          chromeBuilder: chrome,
        );
        await reachPhase(tester, h, oddFixture(activity), ActivityPhase.play);
        final trial = starterTrials(
          activity,
          OddOneOutParams.fromJson(activity.engineParams),
        ).first;
        await tester.tap(find.byKey(oddOneOutItemKey(trial.oddIndex)));
        await settleEngine(tester);
        expect(find.byKey(oddOneOutReasonKey(0)), findsOneWidget);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
      });
    }
  }
}
