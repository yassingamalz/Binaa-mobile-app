/// Binaa game engine framework (BK-052, BK-054): activity config and
/// content, engine contract and registry, activity runner, result events
/// and the shared play components.
library;

// Engines use the shared IDs and result types through this package only
// (tool/checks/dependency_rules.sh).
export 'package:binaa_core_models/binaa_core_models.dart';

export 'src/activity_config.dart';
export 'src/bundle.dart';
export 'src/content_set.dart';
export 'src/drawing.dart';
export 'src/engine.dart';
export 'src/json_reader.dart' show ActivityDataException, JsonFields;
export 'src/results.dart';
export 'src/runner.dart';
export 'src/widgets/answer_card.dart';
export 'src/widgets/choice_board.dart';
export 'src/widgets/counter_dots.dart';
export 'src/widgets/drawing_view.dart';
export 'src/widgets/item_picture.dart';
export 'src/widgets/motor_access.dart';
export 'src/widgets/play_chrome.dart';
