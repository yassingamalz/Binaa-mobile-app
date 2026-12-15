/// Family F1 Choice of the Benaa game engines (BK-055;
/// docs/04-game-engine-catalog.md 4.2 and 5.1).
///
/// Presets: `ENG.ODD_ONE_OUT` ([OddOneOutPreset]). Register with
/// `EngineRegistry.registerFamily(ChoiceFamily(...))`; the host supplies
/// the trials ([OddOneOutTrialPicker] on the activity's content set) and
/// the pictures ([imageChoicePictures] with its image provider hook).
library;

export 'src/choice_content.dart';
export 'src/choice_family.dart';
export 'src/odd_one_out/odd_one_out_params.dart';
export 'src/odd_one_out/odd_one_out_play_area.dart'
    show OddOneOutPlayArea, oddOneOutItemKey, oddOneOutReasonKey;
export 'src/odd_one_out/odd_one_out_preset.dart';
export 'src/odd_one_out/odd_one_out_trials.dart';
