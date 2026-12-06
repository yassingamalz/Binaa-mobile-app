import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';

import '../common/illustrations.dart';

/// The 9 skill worlds of the child screens. Each maps to one domain of the
/// skill taxonomy (`docs/03-skill-taxonomy.md`); the code is data only and
/// never shown in the UI. Order = reading order (start to end, top to
/// bottom).
enum SkillWorld {
  thinking('COG', 'world_thinking.png', BenaaWorldColors.thinking),
  focus('ATT', 'world_focus.png', BenaaWorldColors.focus),
  shapesColours(
    'VIS',
    'world_shapes_colors.png',
    BenaaWorldColors.shapesColours,
  ),
  sounds('AUD', 'world_sounds.png', BenaaWorldColors.sounds),
  speech('LNG', 'world_speech.png', BenaaWorldColors.speech),
  movement('MOT', 'world_motor.png', BenaaWorldColors.movement),
  feelings('SOC', 'world_emotions.png', BenaaWorldColors.feelings),
  learning('ACA', 'world_learning.png', BenaaWorldColors.learning),
  independence('DLS', 'world_independence.png', BenaaWorldColors.independence);

  const SkillWorld(this.domainCode, this.iconFileName, this.colors);

  /// Taxonomy domain code, e.g. `COG`.
  final String domainCode;

  /// AR-005 file name.
  final String iconFileName;

  final BenaaWorldColor colors;

  IllustrationSpec get icon => BenaaIllustrations.world(iconFileName);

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
