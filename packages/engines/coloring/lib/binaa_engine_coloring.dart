/// Engine family F9 Coloring (catalog §4.3, BK-130): the child fills the
/// parts of a picture with colours. Preset `ENG.COLORING`.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/coloring.dart';

export 'src/coloring.dart';

/// Registers the preset of the Coloring family.
void registerColoringFamily(EngineRegistry registry) =>
    registry.register(const ColoringPreset());
