// BK-052: the golden harness on the demo engine (one device, two states)
// to prove that file naming and rendering work. Engine packages call
// engineGoldenTests with the full matrix.
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_game_engine/testing.dart';

import 'support/demo_engine.dart';

void main() {
  engineGoldenTests(
    backlogId: 'BK-052',
    preset: DemoTapPreset(),
    fixture: demoFixture(),
    devices: [phoneSmall],
    phases: const [ActivityPhase.play, ActivityPhase.feedbackTryAgain],
  );
}
