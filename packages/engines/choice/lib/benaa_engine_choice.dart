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
///
/// [gapDrafts] also registers the gap engines #27 and #28 (BK-086). D29:
/// they come after the pilot, with clinical-owner approval; until then
/// only previews for the specialists register them, never the child app
/// [pending D6].
void registerChoiceFamily(EngineRegistry registry, {bool gapDrafts = false}) {
  registry
    ..register(const OddOneOutPreset())
    ..register(const EmotionFacesPreset());
  if (gapDrafts) {
    // BK-086 gap drafts go here.
  }
}
