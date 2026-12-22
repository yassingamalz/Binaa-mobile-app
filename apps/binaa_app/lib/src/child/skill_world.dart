import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';

import '../common/illustrations.dart';

/// The 9 skill worlds of the child screens. Each maps to one domain of the
/// skill taxonomy (`docs/03-skill-taxonomy.md`); the code is data only and
/// never shown in the UI. Order = reading order (start to end, top to
/// bottom).
enum SkillWorld {
  thinking('COG', 'world_thinking.png', BinaaWorldColors.thinking),
  focus('ATT', 'world_focus.png', BinaaWorldColors.focus),
  shapesColours(
    'VIS',
    'world_shapes_colors.png',
    BinaaWorldColors.shapesColours,
  ),
  sounds('AUD', 'world_sounds.png', BinaaWorldColors.sounds),
  speech('LNG', 'world_speech.png', BinaaWorldColors.speech),
  movement('MOT', 'world_motor.png', BinaaWorldColors.movement),
  feelings('SOC', 'world_emotions.png', BinaaWorldColors.feelings),
  learning('ACA', 'world_learning.png', BinaaWorldColors.learning),
  independence('DLS', 'world_independence.png', BinaaWorldColors.independence);

  const SkillWorld(this.domainCode, this.iconFileName, this.colors);

  /// Taxonomy domain code, e.g. `COG`.
  final String domainCode;

  /// AR-005 file name.
  final String iconFileName;

  final BinaaWorldColor colors;

  IllustrationSpec get icon => BinaaIllustrations.world(iconFileName);

  String title(AppLocalizations l10n) => switch (this) {
    thinking => l10n.worldThinkingName,
    focus => l10n.worldFocusName,
    shapesColours => l10n.worldShapesColoursName,
    sounds => l10n.worldSoundsName,
    speech => l10n.worldSpeechName,
    movement => l10n.worldMovementName,
    feelings => l10n.worldFeelingsName,
    learning => l10n.worldLearningName,
    independence => l10n.worldIndependenceName,
  };

  String description(AppLocalizations l10n) => switch (this) {
    thinking => l10n.worldThinkingDescription,
    focus => l10n.worldFocusDescription,
    shapesColours => l10n.worldShapesColoursDescription,
    sounds => l10n.worldSoundsDescription,
    speech => l10n.worldSpeechDescription,
    movement => l10n.worldMovementDescription,
    feelings => l10n.worldFeelingsDescription,
    learning => l10n.worldLearningDescription,
    independence => l10n.worldIndependenceDescription,
  };
}
