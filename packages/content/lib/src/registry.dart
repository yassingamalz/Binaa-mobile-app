import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'mini_schema.dart';

/// One engine preset the validator knows (docs/04 4.1, docs/14 section 4).
final class EnginePresetInfo {
  /// Creates the info.
  const EnginePresetInfo({
    required this.engineId,
    required this.family,
    required this.activityPrefix,
    required this.maxSchemaVersion,
    required this.paramsSchema,
    required this.primarySkills,
    required this.secondarySkills,
  });

  /// Engine ID, e.g. `ENG.MEMORY_CARDS`.
  final String engineId;

  /// Family, e.g. `F2_PAIRING` (D15).
  final String family;

  /// Expected middle part of activity IDs, e.g. `MEM` in `ACT-MEM-0001`.
  final String activityPrefix;

  /// Highest activity `schemaVersion` this preset supports.
  final int maxSchemaVersion;

  /// Schema name of `engineParams`, relative to the schema folder.
  final String paramsSchema;

  /// Typical primary skills (catalog 4.1).
  final List<String> primarySkills;

  /// Typical secondary skills (catalog 4.1).
  final List<String> secondarySkills;

  /// Skills an activity may choose as its primary skill (FR-LIB-03):
  /// the engine's typical primary and secondary skills.
  Set<String> get eligibleSkills => {...primarySkills, ...secondarySkills};
}

/// Skill IDs, engine presets and schemas used by the validator.
final class ContentRegistry {
  /// Creates a registry.
  ContentRegistry({
    required this.skillIds,
    required this.domains,
    required this.catalogEngineIds,
    required this.presets,
    required this.schemas,
  });

  /// Loads `registry/` and `schemas/v1/` from [packageRoot]
  /// (the `packages/content` folder).
  factory ContentRegistry.load(Directory packageRoot) {
    Map<String, Object?> read(String rel) =>
        jsonDecode(File('${packageRoot.path}/$rel').readAsStringSync())
            as Map<String, Object?>;
    final skills = read('registry/skills.json');
    final engines = read('registry/engines.json');
    return ContentRegistry(
      skillIds: {
        for (final s
            in (skills['skills']! as List).cast<Map<String, Object?>>())
          if (s['status'] == 'active') s['id']! as String,
      },
      domains: (skills['domains']! as List).cast<String>().toSet(),
      catalogEngineIds: (engines['catalogEngineIds']! as List)
          .cast<String>()
          .toSet(),
      presets: {
        for (final p
            in (engines['presets']! as List).cast<Map<String, Object?>>())
          p['engineId']! as String: EnginePresetInfo(
            engineId: p['engineId']! as String,
            family: p['family']! as String,
            activityPrefix: p['activityPrefix']! as String,
            maxSchemaVersion: p['maxSchemaVersion']! as int,
            paramsSchema: p['paramsSchema']! as String,
            primarySkills: (p['primarySkills']! as List).cast<String>(),
            secondarySkills: (p['secondarySkills']! as List).cast<String>(),
          ),
      },
      schemas: SchemaSet.load(Directory('${packageRoot.path}/schemas/v1')),
    );
  }

  /// Loads the registry shipped with this package.
  factory ContentRegistry.bundled() =>
      ContentRegistry.load(locatePackageRoot());

  /// Active skill IDs of the taxonomy (docs/03).
  final Set<String> skillIds;

  /// Domain codes (docs/03 section 2).
  final Set<String> domains;

  /// All 25 engine IDs of the catalog (docs/04 4.1).
  final Set<String> catalogEngineIds;

  /// Presets that have a parameter schema (the MVP engines).
  final Map<String, EnginePresetInfo> presets;

  /// Schemas of schemaVersion 1.
  final SchemaSet schemas;

  /// The only activity / content schema version this package supports.
  static const supportedSchemaVersions = {1};
}

/// Finds the `packages/content` folder of this package, via the package
/// config of the running program.
Directory locatePackageRoot() {
  Uri? lib;
  try {
    lib = Isolate.resolvePackageUriSync(
      Uri.parse('package:benaa_content/benaa_content.dart'),
    );
  } on UnsupportedError {
    // `flutter test` runs without a package config; use the fallback below.
  }
  if (lib != null && lib.isScheme('file')) {
    return File.fromUri(lib).parent.parent;
  }
  // Fallback: the current folder or packages/content below it.
  for (final candidate in [
    Directory.current,
    Directory('${Directory.current.path}/packages/content'),
  ]) {
    if (File('${candidate.path}/registry/engines.json').existsSync()) {
      return candidate;
    }
  }
  throw StateError('Cannot find the benaa_content package folder.');
}
