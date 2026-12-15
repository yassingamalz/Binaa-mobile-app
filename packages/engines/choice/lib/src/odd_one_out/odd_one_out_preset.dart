import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../choice_content.dart';
import 'odd_one_out_params.dart';
import 'odd_one_out_play_area.dart';
import 'odd_one_out_trials.dart';

/// Host hook: the trials of [activity] (usually
/// [OddOneOutTrialPicker.pick] on the activity's content set with a seed).
/// Called once per play area; it must return at least one trial and
/// should return `questionCount` trials (fewer are repeated in order).
typedef OddOneOutTrialsResolver = List<OddOneOutTrial> Function(
  ResolvedActivity activity,
  OddOneOutParams params,
);

/// `ENG.ODD_ONE_OUT` – Find the odd one out (docs/04-game-engine-catalog.md
/// 4.2 #2), a preset of family F1 Choice: N items, the child taps the one
/// that does not belong; with `askWhy` a second step asks for the picture
/// of the reason.
///
/// Hints (docs/04 2.7, which levels apply is configured per activity):
/// 1 replay the prompt (chrome); 2 highlight the odd item; 3 remove
/// items that belong while at least two stay, or dim one when none can go;
/// 4 show the answer. After the configured attempts the answer is shown and
/// the child's tap on it closes the trial as `modelled`.
///
/// Error codes: `chose_member` (chosen option = that item's ID),
/// `wrong_reason` in the `askWhy` step.
class OddOneOutPreset implements EnginePreset {
  /// Creates the preset with the host's content and picture hooks.
  const OddOneOutPreset({required this.trials, required this.picture});

  /// Engine ID.
  static final EngineId id = EngineId('ENG.ODD_ONE_OUT');

  /// Error code: the child chose an item that belongs to the group.
  static const String errorChoseMember = 'chose_member';

  /// Error code: wrong reason picture in the `askWhy` step [Suggestion].
  static const String errorWrongReason = 'wrong_reason';

  /// Trials of an activity (host hook).
  final OddOneOutTrialsResolver trials;

  /// Pictures of items (host hook).
  final ChoicePictureBuilder picture;

  @override
  EngineId get engineId => id;

  @override
  int get maxSchemaVersion => 1;

  /// Same JSON as
  /// `packages/content/schemas/v1/engine-params/ENG.ODD_ONE_OUT.schema.json`
  /// [Assumption – pending D66: packages/content is the single source; a
  /// test keeps this copy equal to the file].
  @override
  Map<String, Object?> get paramsSchema => oddOneOutParamsSchema;

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('COG.CLS'),
    SkillId('COG.LOG'),
    SkillId('VIS.DSC'),
  };

  @override
  List<DifficultyDimension> get dimensions => const [
    DifficultyDimension('itemsPerTrial', min: OddOneOutParams.minItemsPerTrial),
  ];

  @override
  bool get usesFlame => false;

  @override
  bool get usesDrag => false;

  @override
  Widget build(EngineContext context, ResolvedActivity activity) =>
      OddOneOutPlayArea(
        engine: context,
        activity: activity,
        params: OddOneOutParams.fromJson(activity.engineParams),
        trials: trials,
        picture: picture,
      );
}

/// Copy of the parameter schema of `ENG.ODD_ONE_OUT` (see
/// [OddOneOutPreset.paramsSchema]).
const Map<String, Object?> oddOneOutParamsSchema = {
  r'$schema': 'https://json-schema.org/draft/2020-12/schema',
  r'$id': 'benaa://content/v1/engine-params/ENG.ODD_ONE_OUT.schema.json',
  'title': 'engineParams of ENG.ODD_ONE_OUT (engine 2, family F1 Choice)',
  'description':
      'Parameters of docs/04-game-engine-catalog.md 4.2 engine 2. Every '
      'parameter is required and has no default (NFR-CONT-06). '
      'itemsPerTrial >= 3 is structural (an odd one needs at least two items '
      'that belong together).',
  'type': 'object',
  'additionalProperties': false,
  'required': ['itemsPerTrial', 'basis', 'askWhy'],
  'properties': {
    'itemsPerTrial': {'type': 'integer', 'minimum': 3},
    'basis': {
      'enum': [
        'colour',
        'shape',
        'size',
        'orientation',
        'category',
        'function',
      ],
    },
    'askWhy': {'type': 'boolean'},
  },
};
