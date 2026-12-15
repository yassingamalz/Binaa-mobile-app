// BK-054: an engine built from the shared play components passes the
// shared contract suite (docs/12-architecture.md 8.7).
import 'package:benaa_game_engine/testing.dart';

import 'support/choice_demo_engine.dart';

void main() {
  runEngineContractTests(
    ChoiceDemoFamily(),
    fixtureFor: (_) => choiceFixture(),
  );
}
