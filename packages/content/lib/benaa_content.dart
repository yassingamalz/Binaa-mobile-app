/// Content tooling for the Benaa `content/` library (BK-053).
///
/// Versioned JSON schemas (`schemas/v1/`), one parameter schema per MVP
/// engine preset, the skill and engine registry (`registry/`) and the
/// validator used locally and by the CI `content` job
/// (docs/12-architecture.md 8.4). Pure Dart.
library;

export 'src/cli.dart' show ExitCode, findContentDir, runCli;
export 'src/issue.dart';
export 'src/manifest_filler.dart';
export 'src/mini_schema.dart';
export 'src/registry.dart';
export 'src/sha256.dart';
export 'src/validator.dart';
export 'src/version_check.dart';
