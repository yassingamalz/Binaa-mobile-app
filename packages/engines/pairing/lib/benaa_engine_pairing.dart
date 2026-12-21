/// Engine family F2 Pairing (catalog §5.1): presets that ask the child to
/// link one item to another (tap–tap or drag). First preset:
/// ENG.MATCH_IDENTICAL (BK-057); then ENG.MEMORY_CARDS (BK-058) and
/// ENG.MATCH_RELATED (BK-084).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/match_identical.dart';
import 'src/match_related.dart';
import 'src/memory_cards.dart';

export 'src/match_identical.dart';
export 'src/match_related.dart';
export 'src/memory_cards.dart';

/// Registers the presets of the Pairing family.
void registerPairingFamily(EngineRegistry registry) {
  registry
    ..register(const MatchIdenticalPreset())
    ..register(const MatchRelatedPreset())
    ..register(const MemoryCardsPreset());
}
