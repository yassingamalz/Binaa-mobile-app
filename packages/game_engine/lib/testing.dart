/// Test support for engine packages (docs/12-architecture.md 8.7): the
/// shared contract suite every preset must pass, the golden harness for
/// engine states × ar/en × the device matrix (CLAUDE.md sections 6 and 9),
/// reusable checks, and fakes (clock, recording sink, fictional session).
///
/// Import only from tests: `import 'package:benaa_game_engine/testing.dart';`
library;

export 'src/testing/checks.dart';
export 'src/testing/contract_suite.dart';
export 'src/testing/fake_audio.dart';
export 'src/testing/fakes.dart';
export 'src/testing/harness.dart';
