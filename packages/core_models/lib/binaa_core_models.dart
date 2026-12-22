/// Shared pure-Dart domain models for Binaa (BK-035).
///
/// No Flutter import and no dependency on other repository packages
/// (docs/12-architecture.md 5.2). Entity names and enum string values follow
/// docs/11-database-model.md; the result event follows the engine contract
/// of docs/04-game-engine-catalog.md 2.5; skill IDs follow
/// docs/03-skill-taxonomy.md section 2.
library;

export 'src/child.dart';
export 'src/communication.dart';
export 'src/content.dart';
export 'src/enums.dart';
export 'src/evidence.dart';
export 'src/exceptions.dart';
export 'src/ids.dart';
export 'src/localized_text.dart';
export 'src/membership.dart';
export 'src/plan.dart';
export 'src/result_event.dart';
export 'src/roles.dart';
