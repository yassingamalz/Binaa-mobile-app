/// Engine family F8 Bubbles (catalog §4.3, BK-130): calm bubbles float by
/// and the child pops the ones that show the asked thing. Preset
/// `ENG.BUBBLES`.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/bubbles.dart';

export 'src/bubble_field.dart';
export 'src/bubbles.dart';

/// Registers the preset of the Bubbles family.
void registerBubblesFamily(EngineRegistry registry) =>
    registry.register(const BubblesPreset());
