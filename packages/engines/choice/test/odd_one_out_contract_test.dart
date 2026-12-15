// BK-055: ENG.ODD_ONE_OUT passes the shared contract suite
// (docs/12-architecture.md 8.7), with and without the askWhy step.
import 'package:benaa_engine_choice/benaa_engine_choice.dart';
import 'package:benaa_game_engine/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/odd_one_out_fixture.dart';

void main() {
  runEngineContractTests(fixtureFamily(), fixtureFor: (_) => oddFixture());

  group('askWhy', () {
    runEngineContractTests(
      fixtureFamily(),
      fixtureFor: (_) => oddFixture(oddActivity(askWhy: true)),
    );
  });

  group('three items', () {
    runEngineContractTests(
      ChoiceFamily(oddOneOutTrials: starterTrials, picture: shapePicture),
      fixtureFor: (_) => oddFixture(oddActivity(itemsPerTrial: 3)),
      devices: [phoneSmall],
    );
  });
}
