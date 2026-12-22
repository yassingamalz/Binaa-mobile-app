/// Engine family F4 Scene (catalog §5.1): a large picture with hotspots.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/audio_instructions.dart';
import 'src/hidden_objects.dart';
import 'src/spot_difference.dart';

export 'src/audio_instructions.dart';
export 'src/hidden_objects.dart';
export 'src/scene_board.dart';
export 'src/spot_difference.dart';

/// Registers the presets of the Scene family.
void registerSceneFamily(EngineRegistry registry) {
  registry
    ..register(const HiddenObjectsPreset())
    ..register(const AudioInstructionsPreset())
    ..register(const SpotDifferencePreset());
}
