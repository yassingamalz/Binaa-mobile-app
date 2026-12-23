/// Engine family F10 Build (catalog §4.3, BK-130): the child puts
/// something together step by step on a stage. Preset `ENG.BUILD_STEPS`.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/build_steps.dart';

export 'src/build_steps.dart';

/// Registers the preset of the Build family.
void registerBuildFamily(EngineRegistry registry) =>
    registry.register(const BuildStepsPreset());
