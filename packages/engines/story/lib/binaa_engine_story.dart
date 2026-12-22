/// Engine family F7 Story (catalog §5.1): a picture story read page by
/// page, with questions.
library;

import 'package:binaa_game_engine/binaa_game_engine.dart';

import 'src/story.dart';

export 'src/story.dart';

/// Registers the presets of the Story family.
void registerStoryFamily(EngineRegistry registry) {
  registry.register(const StoryPreset());
}
