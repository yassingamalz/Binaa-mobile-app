/// Engine family F6 Recall (catalog §5.1, BK-085): presets where the
/// child sees something, then repeats or recalls it — ENG.REPEAT_SEQUENCE
/// and ENG.WHAT_IS_MISSING.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/repeat_sequence.dart';
import 'src/what_is_missing.dart';

export 'src/recall_widgets.dart';
export 'src/repeat_sequence.dart';
export 'src/what_is_missing.dart';

/// Registers the presets of the Recall family.
void registerRecallFamily(EngineRegistry registry) {
  registry
    ..register(const RepeatSequencePreset())
    ..register(const WhatIsMissingPreset());
}
