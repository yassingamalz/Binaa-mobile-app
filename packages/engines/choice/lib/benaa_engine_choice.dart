/// Engine family F1 Choice (catalog §5.1): presets that ask the child to
/// tap one of several answer cards: ENG.ODD_ONE_OUT (BK-055) and
/// ENG.EMOTION_FACES (BK-083).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/emotion_faces.dart';
import 'src/odd_one_out.dart';

export 'src/emotion_faces.dart';
export 'src/odd_one_out.dart';

/// Registers the presets of the Choice family.
void registerChoiceFamily(EngineRegistry registry) {
  registry
    ..register(const OddOneOutPreset())
    ..register(const EmotionFacesPreset());
}
