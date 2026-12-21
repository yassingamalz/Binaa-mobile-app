/// Engine family F1 Choice (catalog §5.1): presets that ask the child to
/// tap one of several answer cards: ENG.ODD_ONE_OUT (BK-055),
/// ENG.EMOTION_FACES (BK-083), ENG.SOUND_PICTURE (BK-056), and (BK-084)
/// ENG.MISSING_PART, ENG.COMPARE, ENG.SOCIAL_CHOICE, ENG.OBJECT_FUNCTION,
/// ENG.COLORS_SHAPES, ENG.COUNTING. Gap drafts (BK-086, D29):
/// ENG.TAP_ONLY, ENG.CAUSE_EFFECT.
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/cause_effect.dart';
import 'src/colors_shapes.dart';
import 'src/compare.dart';
import 'src/counting.dart';
import 'src/emotion_faces.dart';
import 'src/missing_part.dart';
import 'src/object_function.dart';
import 'src/odd_one_out.dart';
import 'src/social_choice.dart';
import 'src/sound_picture.dart';
import 'src/tap_only.dart';

export 'src/cause_effect.dart';
export 'src/colors_shapes.dart';
export 'src/compare.dart';
export 'src/counting.dart';
export 'src/emotion_faces.dart';
export 'src/missing_part.dart';
export 'src/object_function.dart';
export 'src/odd_one_out.dart';
export 'src/social_choice.dart';
export 'src/sound_picture.dart';
export 'src/tap_only.dart';

/// Registers the presets of the Choice family.
///
/// [gapDrafts] also registers the gap engines #27 and #28 (BK-086). D29:
/// they come after the pilot, with clinical-owner approval; until then
/// only previews for the specialists register them, never the child app
/// [pending D6].
void registerChoiceFamily(EngineRegistry registry, {bool gapDrafts = false}) {
  registry
    ..register(const OddOneOutPreset())
    ..register(const EmotionFacesPreset())
    ..register(const SoundPicturePreset())
    ..register(const MissingPartPreset())
    ..register(const ComparePreset())
    ..register(const SocialChoicePreset())
    ..register(const ObjectFunctionPreset())
    ..register(const ColorsShapesPreset())
    ..register(const CountingPreset());
  if (gapDrafts) {
    registry
      ..register(const TapOnlyPreset())
      ..register(const CauseEffectPreset());
  }
}
