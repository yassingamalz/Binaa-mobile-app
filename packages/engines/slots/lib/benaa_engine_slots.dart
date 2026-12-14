/// Engine family F3 Slots (catalog §5.1): presets where the child puts
/// items into bins or ordered slots, by dragging or tap-to-place. First
/// preset: ENG.CATEGORY_SORT (BK-059).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/category_sort.dart';

export 'src/category_sort.dart';

/// Registers the presets of the Slots family.
void registerSlotsFamily(EngineRegistry registry) {
  registry.register(const CategorySortPreset());
}
