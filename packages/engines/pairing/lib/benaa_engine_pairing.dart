/// Engine family F2 Pairing (catalog §5.1): presets that ask the child to
/// link one item to another (tap–tap or drag). First preset:
/// ENG.MATCH_IDENTICAL (BK-057).
library;

import 'package:benaa_game_engine/benaa_game_engine.dart';

import 'src/match_identical.dart';

export 'src/match_identical.dart';

/// Registers the presets of the Pairing family.
void registerPairingFamily(EngineRegistry registry) {
  registry.register(const MatchIdenticalPreset());
}
