import 'package:benaa_core_models/benaa_core_models.dart';

import 'contract.dart';

/// Whether a device can play an activity (docs/12-architecture.md 8.2).
enum EngineAvailability {
  /// The engine is registered and supports the schema version.
  playable,

  /// No preset with this `engineId` is registered: not offered.
  unknownEngine,

  /// The activity's `schemaVersion` is above the preset's
  /// `maxSchemaVersion`: not offered; the app may need an update
  /// (NFR-REL-08).
  schemaTooNew,
}

/// Maps `engineId` → [EnginePreset]. The apps register the families at
/// start-up (the DI root is the only composition point).
class EngineRegistry {
  /// Creates an empty registry.
  EngineRegistry();

  final Map<EngineId, EnginePreset> _presets = {};
  final Map<EngineId, String> _familyOf = {};

  /// Registers every preset of [family]. Throws [StateError] if an engine
  /// ID is already registered (nothing of [family] is registered then).
  void registerFamily(EngineFamily family) {
    final seen = <EngineId>{};
    for (final preset in family.presets) {
      if (_presets.containsKey(preset.engineId) || !seen.add(preset.engineId)) {
        throw StateError('Engine ${preset.engineId} is already registered');
      }
    }
    for (final preset in family.presets) {
      _presets[preset.engineId] = preset;
      _familyOf[preset.engineId] = family.familyId;
    }
  }

  /// The preset for [engineId], or null.
  EnginePreset? lookup(EngineId engineId) => _presets[engineId];

  /// Family ID of [engineId], or null.
  String? familyOf(EngineId engineId) => _familyOf[engineId];

  /// Registered engine IDs, sorted.
  List<EngineId> get engineIds => _presets.keys.toList()..sort();

  /// Whether an activity for [engineId] with [schemaVersion] can be played.
  EngineAvailability availability(EngineId engineId, int schemaVersion) {
    final preset = _presets[engineId];
    if (preset == null) return EngineAvailability.unknownEngine;
    if (schemaVersion > preset.maxSchemaVersion) {
      return EngineAvailability.schemaTooNew;
    }
    return EngineAvailability.playable;
  }

  /// The preset if [availability] is `playable`, else null.
  EnginePreset? playable(EngineId engineId, int schemaVersion) =>
      availability(engineId, schemaVersion) == EngineAvailability.playable
      ? _presets[engineId]
      : null;
}
