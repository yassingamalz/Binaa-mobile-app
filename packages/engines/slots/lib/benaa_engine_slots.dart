/// Engine family F3 Slots (catalog §5.1): presets where the child puts
/// items into bins or ordered slots, by dragging or tap-to-place. First
/// preset: ENG.CATEGORY_SORT (BK-059).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/category_sort.dart';

export 'src/category_sort.dart';

/// Registers the presets of the Slots family.
///
/// [gapDrafts] also registers the gap engine #26 (BK-086). D29: it comes
/// after the pilot, with clinical-owner approval; until then only
/// previews for the specialists register it, never the child app
/// [pending D6].
void registerSlotsFamily(EngineRegistry registry, {bool gapDrafts = false}) {
  registry.register(const CategorySortPreset());
  if (gapDrafts) {
    // BK-086 gap draft goes here.
  }
}
