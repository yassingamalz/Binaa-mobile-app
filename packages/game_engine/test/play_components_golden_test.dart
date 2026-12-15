// BK-054 goldens: hint, correct and try-again states of the shared play
// components in the three modes × ar/en × the device matrix, landscape
// (CLAUDE.md sections 6 and 9). Rendered with the demo choice engine
// inside PlayChrome. File names:
// BK-054_<state>_<mode>_<ar|en>_<device>_landscape.png
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/choice_demo_engine.dart';

const _modes = <String, AccessibilitySettings>{
  'standard': AccessibilitySettings(),
  'low_stimulation': AccessibilitySettings(lowStimulation: true),
  'high_contrast': AccessibilitySettings(highContrast: true),
};

const _states = <String, ActivityPhase>{
  'hint': ActivityPhase.hint,
  'correct': ActivityPhase.feedbackPositive,
  'try_again': ActivityPhase.feedbackTryAgain,
};

void main() {
  for (final device in engineTestDevices) {
    for (final MapEntry(key: mode, value: a11y) in _modes.entries) {
      for (final locale in engineTestLocales) {
        for (final MapEntry(key: state, value: phase) in _states.entries) {
          final file =
              'goldens/BK-054_${state}_${mode}_${locale.languageCode}_'
              '${device.id}_landscape.png';
          testWidgets('golden $file', (tester) async {
            await loadEngineTestFonts();
            setEngineTestDevice(tester, device, Orientation.landscape);
            // Levels 2-4 so the hint golden shows the focus highlight.
            final activity = choiceActivity(
              hints: const HintConfig(levels: [2, 3, 4]),
              accessibility: a11y,
            );
            final h = await pumpEngine(
              tester,
              preset: ChoiceDemoPreset(),
              activity: activity,
              locale: locale,
              chromeBuilder: playChromeBuilder(
                prompt: choicePrompt,
                audio: FakePromptAudio(),
              ),
            );
            await reachPhase(tester, h, choiceFixture(activity), phase);
            await settleEngine(tester);
            expect(h.runner.phase, phase);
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
