/// Engine family F5 Path (catalog §5.1): a finger path on a Flame canvas
/// (D3). Presets `ENG.TRACE` (#11) and `ENG.MAZE` (#22).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/maze.dart';
import 'src/trace.dart';

export 'src/geometry.dart';
export 'src/maze.dart';
export 'src/trace.dart';

/// Registers the presets of the Path family.
void registerPathFamily(EngineRegistry registry) {
  registry
    ..register(const TracePreset())
    ..register(const MazePreset());
}
