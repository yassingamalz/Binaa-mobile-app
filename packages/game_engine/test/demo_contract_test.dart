// BK-052: the shared contract suite runs against the demo engine, proving
// that a preset can pass it (docs/12-architecture.md 8.7).
import 'package:benaa_game_engine/testing.dart';

import 'support/demo_engine.dart';

void main() {
  runEngineContractTests(DemoFamily(), fixtureFor: (_) => demoFixture());
}
