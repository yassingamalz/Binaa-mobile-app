import 'dart:convert';
import 'dart:io';

import 'package:benaa_content/benaa_content.dart';
import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:test/test.dart';

/// Tests run with the package folder as the working directory.
final repoRoot = Directory.current.parent.parent;

Map<String, Object?> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

void main() {
  final registry = ContentRegistry.bundled();

  test('skill registry matches docs/03-skill-taxonomy.md', () {
    final doc = File('${repoRoot.path}/docs/03-skill-taxonomy.md')
        .readAsLinesSync();
    final row = RegExp(r'^\| `([A-Z]{3}\.[A-Z]{3})` \| [A-Za-z]');
    final fromDoc = {
      for (final l in doc)
        if (row.firstMatch(l) case final m?) m.group(1)!,
    };
    expect(fromDoc, hasLength(64));
    expect(registry.skillIds, fromDoc);
    expect(registry.domains, {for (final d in DomainCode.known) d.value});
  });

  test('engine registry matches docs/04-game-engine-catalog.md 4.1', () {
    final doc = File('${repoRoot.path}/docs/04-game-engine-catalog.md')
        .readAsLinesSync();
    final row = RegExp(
      r'^\| \d+ \| [^|]+\| `(ENG\.[A-Z_]+)` \|[^|]+\|[^|]+\| ([^|]+)\| ([^|]+)\|',
    );
    final skill = RegExp(r'`([A-Z]{3}\.[A-Z]{3})`');
    final rows = {
      for (final l in doc)
        if (row.firstMatch(l) case final m?)
          m.group(1)!: (
            [for (final s in skill.allMatches(m.group(2)!)) s.group(1)!],
            [for (final s in skill.allMatches(m.group(3)!)) s.group(1)!],
          ),
    };
    expect(rows, hasLength(25));
    expect(registry.catalogEngineIds, rows.keys.toSet());
    for (final p in registry.presets.values) {
      expect(p.primarySkills, rows[p.engineId]!.$1, reason: p.engineId);
      expect(p.secondarySkills, rows[p.engineId]!.$2, reason: p.engineId);
      expect(registry.skillIds.containsAll(p.eligibleSkills), isTrue);
    }
  });

  test('one parameter schema per MVP preset (docs/14 section 4)', () {
    expect(registry.presets.keys.toSet(), {
      'ENG.ODD_ONE_OUT',
      'ENG.SOUND_PICTURE',
      'ENG.MATCH_IDENTICAL',
      'ENG.MEMORY_CARDS',
      'ENG.CATEGORY_SORT',
    });
    for (final p in registry.presets.values) {
      expect(registry.schemas.contains(p.paramsSchema), isTrue);
      final schema = readJson('schemas/v1/${p.paramsSchema}');
      final props = (schema['properties']! as Map).keys.toSet();
      // Every parameter is required: no value comes from code (NFR-CONT-06).
      expect((schema['required']! as List).toSet(), props, reason: p.engineId);
      expect(schema['additionalProperties'], isFalse);
    }
  });

  test('activity schemas require all brief section 6 metadata (FR-LIB-02)', () {
    final shared =
        (readJson('schemas/v1/activity.schema.json')['required']! as List)
            .toSet();
    final locale =
        (readJson('schemas/v1/activity-locale.schema.json')['required']!
                as List)
            .toSet();
    expect(
      shared,
      containsAll(<String>[
        'domain', // developmental domain
        'targetSkills', // target skill
        'developmentalLevel',
        'difficulty',
        'questionCount',
        'distractorCount',
        'timeLimit',
        'prompts', // visual and auditory prompts
        'hints',
        'reinforcement',
        'successCriteria',
        'accessibility',
        'schemaVersion',
        'locales',
        'review',
      ]),
    );
    expect(
      locale,
      containsAll(<String>[
        'objective', // learning objective
        'instructions', // text + audio per locale
        'specialistNotes', // specialist recommendations
      ]),
    );
  });

  test('schema ID patterns match core_models', () {
    final a = readJson('schemas/v1/activity.schema.json');
    final props = a['properties']! as Map<String, Object?>;
    String pattern(Map<String, Object?> m) => m['pattern']! as String;
    expect(
      pattern((a[r'$defs']! as Map)['skillId'] as Map<String, Object?>),
      SkillId.pattern.pattern,
    );
    expect(
      pattern(props['activityId']! as Map<String, Object?>),
      ActivityId.pattern.pattern,
    );
    expect(
      pattern(props['engineId']! as Map<String, Object?>),
      EngineId.pattern.pattern,
    );
    final ref = props['contentRef']! as Map<String, Object?>;
    expect(
      pattern(
        (ref['properties']! as Map)['contentSetId'] as Map<String, Object?>,
      ),
      ContentSetId.pattern.pattern,
    );
    final review = (a[r'$defs']! as Map)['review'] as Map;
    final statuses =
        ((review['properties'] as Map)['status'] as Map)['enum'] as List;
    for (final s in statuses) {
      expect(ReviewStatus.fromWire(s), isNotNull);
    }
  });

  test('no schema file contains a default value', () {
    for (final f in Directory('schemas').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.json')) {
        expect(
          f.readAsStringSync(),
          isNot(contains('"default"')),
          reason: f.path,
        );
      }
    }
  });
}
