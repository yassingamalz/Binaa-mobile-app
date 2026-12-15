import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'choice_content.dart';
import 'odd_one_out/odd_one_out_preset.dart';

/// Family F1 Choice (docs/04-game-engine-catalog.md 5.1; D15): a prompt
/// and N picture options, the child taps one. Registers one preset per
/// engine ID; BK-055 adds `ENG.ODD_ONE_OUT`.
///
/// The host supplies the content (trials resolved from the activity's
/// content set) and the pictures (image-provider hook); the engine never
/// reads files or the network (docs/12-architecture.md 5.2).
class ChoiceFamily implements EngineFamily {
  /// Creates the family with the host's hooks.
  ChoiceFamily({
    required OddOneOutTrialsResolver oddOneOutTrials,
    required ChoicePictureBuilder picture,
  }) : presets = List.unmodifiable([
         OddOneOutPreset(trials: oddOneOutTrials, picture: picture),
       ]);

  /// Family code (packages/content/registry/engines.json).
  static const String id = 'F1_CHOICE';

  @override
  String get familyId => id;

  @override
  final List<EnginePreset> presets;
}
