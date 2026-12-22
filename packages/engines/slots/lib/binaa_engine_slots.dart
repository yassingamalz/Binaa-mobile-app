/// Engine family F3 Slots (catalog §5.1): presets where the child puts
/// items into bins or ordered slots, by dragging or tap-to-place:
/// ENG.CATEGORY_SORT (BK-059), ENG.SEQUENCE_COMPLETE, ENG.DRAG_PUZZLE,
/// ENG.ROUTINE_ORDER and ENG.SENTENCE_BUILDER (BK-084), and the gap draft
/// ENG.RULE_SWITCH (BK-086).
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/category_sort.dart';
import 'src/drag_puzzle.dart';
import 'src/routine_order.dart';
import 'src/rule_switch.dart';
import 'src/sentence_builder.dart';
import 'src/sequence_complete.dart';

export 'src/category_sort.dart';
export 'src/drag_puzzle.dart';
export 'src/ordered_slots.dart';
export 'src/routine_order.dart';
export 'src/rule_switch.dart';
export 'src/sentence_builder.dart';
export 'src/sequence_complete.dart';

/// Registers the presets of the Slots family.
///
/// [gapDrafts] also registers the gap engine #26 ENG.RULE_SWITCH (BK-086).
/// D29: gap engines come after the pilot, with the clinical owner's
/// approval; their activities stay review status `draft` [pending D6].
void registerSlotsFamily(EngineRegistry registry, {bool gapDrafts = false}) {
  registry
    ..register(const CategorySortPreset())
    ..register(const SequenceCompletePreset())
    ..register(const DragPuzzlePreset())
    ..register(const RoutineOrderPreset())
    ..register(const SentenceBuilderPreset());
  if (gapDrafts) {
    registry.register(const RuleSwitchPreset());
  }
}
