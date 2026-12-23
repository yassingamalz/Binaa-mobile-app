/// Activity builder model and checks (BK-092, D28 later option).
///
/// A specialist builds a new activity for an engine the app already plays
/// (families Choice, Pairing, Slots) from a picture bank the app already
/// has (the content sets of `content/shared/content-sets/`). The builder
/// starts from a bundled activity of the same engine as a template, so the
/// output always has the schema of BK-053 (`activity.v1` plus
/// `locale-strings.v1` per locale).
///
/// Before saving, [checkBuilderDraft] runs the same rules the app runs when
/// it loads an activity (`ActivityConfig`, `ContentStrings`, the engine
/// preset's `validate()` through the registry): these are the rules
/// `tool/content/validate.py` mirrors in CI. The saved version is a
/// `draft` and needs the W10 review before it can be assigned (BK-062,
/// D48). No audio: voices are recorded later (D18).
library;

import 'dart:convert';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/foundation.dart' show mapEquals;

import '../backend/backend.dart';
import '../widgets/preview_player.dart' show PreviewReader, previewRegistry;
import 'offscreen_catalog.dart';

/// Activity ID used before the backend gives the real one.
String builderPlaceholderId(String domain) => 'ACT-$domain-0000';

/// A bundled activity used as the starting point of an engine.
class BuilderTemplate {
  const BuilderTemplate({
    required this.activityId,
    required this.engineId,
    required this.config,
    required this.texts,
  });

  final String activityId;
  final String engineId;
  final Map<String, Object?> config;
  final Map<ContentLocale, Map<String, Object>> texts;

  String get contentSetId =>
      '${(config['contentRef'] as Map?)?['contentSetId'] ?? ''}';
}

/// A picture bank (content set) the builder can use.
class PictureBank {
  const PictureBank({
    required this.contentSetId,
    required this.content,
    required this.itemCount,
    required this.tags,
  });

  final String contentSetId;
  final ContentSet content;
  final int itemCount;

  /// Tag keys and values of the items, for `itemTags`.
  final Map<String, Set<String>> tags;
}

/// The bundled templates (one per engine: the first activity by ID) and
/// picture banks.
class BuilderCatalog {
  const BuilderCatalog({required this.templates, required this.banks});

  final List<BuilderTemplate> templates;
  final List<PictureBank> banks;
}

Map<String, Object> _texts(Object? json) => {
  for (final e in (json as Map).entries) '${e.key}': e.value as Object,
};

/// Loads the builder catalogue from the bundled content.
Future<BuilderCatalog> loadBuilderCatalog({
  PreviewReader? read,
  AssetLister? list,
}) async {
  final reader = read ?? bundledContent;
  final registry = previewRegistry();
  final engines = {for (final e in registry.engineIds) e.value};
  final templates = <String, BuilderTemplate>{};
  for (final id in await bundledIds('activities', list: list)) {
    try {
      final config = jsonDecode(
        await reader('shared/activities/$id.json'),
      ) as Map<String, Object?>;
      final engine = '${config['engineId']}';
      if (templates.containsKey(engine) || !engines.contains(engine)) {
        continue;
      }
      final texts = <ContentLocale, Map<String, Object>>{};
      for (final l in (config['locales'] as List?) ?? const []) {
        final locale = ContentLocale.fromWire(l);
        texts[locale] = _texts(
          jsonDecode(await reader('${locale.wire}/activities/$id.json')),
        );
      }
      templates[engine] = BuilderTemplate(
        activityId: id,
        engineId: engine,
        config: config,
        texts: texts,
      );
    } on Object {
      continue;
    }
  }
  final banks = <PictureBank>[];
  for (final id in await bundledIds('content-sets', list: list)) {
    try {
      final json = jsonDecode(await reader('shared/content-sets/$id.json'));
      final content = ContentSet.fromJson(json);
      final tags = <String, Set<String>>{};
      for (final item in ((json as Map)['items'] as List?) ?? const []) {
        final t = (item as Map)['tags'];
        if (t is Map) {
          for (final e in t.entries) {
            (tags['${e.key}'] ??= {}).add('${e.value}');
          }
        }
      }
      banks.add(
        PictureBank(
          contentSetId: id,
          content: content,
          itemCount: ((json['items'] as List?) ?? const []).length,
          tags: tags,
        ),
      );
    } on Object {
      continue;
    }
  }
  return BuilderCatalog(
    templates: templates.values.toList()
      ..sort((a, b) => a.engineId.compareTo(b.engineId)),
    banks: banks,
  );
}

/// What the specialist set in the builder.
class BuilderDraft {
  BuilderDraft.fromTemplate(this.template)
    : contentSetId = template.contentSetId,
      itemTags = _tagsOf(template.config),
      primarySkill =
          '${(template.config['targetSkills'] as Map?)?['primary'] ?? ''}',
      difficulty = template.config['difficulty'] as String? ?? 'D1',
      questionCount = (template.config['questionCount'] as num?)?.toInt() ?? 6,
      suitableForHome = true,
      engineParams = Map.of(
        (template.config['engineParams'] as Map? ?? const {})
            .cast<String, Object?>(),
      ),
      texts = {
        for (final e in template.texts.entries)
          e.key: {
            for (final t in e.value.entries)
              t.key: t.value is Map
                  ? Map<String, String>.from(t.value as Map)
                  : t.value,
          },
      };

  static Map<String, String> _tagsOf(Map<String, Object?> config) => {
    for (final e
        in ((config['contentRef'] as Map?)?['itemTags'] as Map? ?? const {})
            .entries)
      '${e.key}': '${e.value}',
  };

  final BuilderTemplate template;
  String contentSetId;
  Map<String, String> itemTags;
  String primarySkill;
  String difficulty;
  int questionCount;
  bool suitableForHome;
  Map<String, Object?> engineParams;

  /// Texts per locale; a value is a text or `{boy, girl}` (D70).
  Map<ContentLocale, Map<String, Object>> texts;

  /// Texts drafted by AI (NFR-SAFE-08): the version is marked.
  bool aiGenerated = false;

  String get engineId => template.engineId;
  String get domain => primarySkill.split('.').first;

  List<String> get secondarySkills => [
    for (final s
        in ((template.config['targetSkills'] as Map?)?['secondary'] as List?) ??
            const [])
      if ('$s' != primarySkill) '$s',
  ];

  List<ContentLocale> get locales =>
      texts.keys.toList()..sort((a, b) => a.index.compareTo(b.index));

  /// The config in the schema of `content/shared/activities/` (no audio).
  Map<String, Object?> configJson({String? activityId}) {
    final c = template.config;
    final ref = (c['contentRef'] as Map?) ?? const {};
    // Other pictures than the template: its topic (BK-143) may be wrong.
    final sameTopic =
        contentSetId == ref['contentSetId'] && mapEquals(itemTags, _tagsOf(c));
    return {
      for (final MapEntry(:key, :value) in c.entries)
        if (key != 'topic' || sameTopic) key: value,
      'activityId': activityId ?? builderPlaceholderId(domain),
      'version': 1,
      'locales': [for (final l in locales) l.wire],
      'domain': domain,
      'targetSkills': {'primary': primarySkill, 'secondary': secondarySkills},
      'difficulty': difficulty,
      'instructions': {
        for (final l in locales) l.wire: {'text': 'instruction'},
      },
      'questionCount': questionCount,
      'engineParams': engineParams,
      'contentRef': {
        ...ref.cast<String, Object?>(),
        'contentSetId': contentSetId,
        'itemTags': itemTags,
      },
      'review': {
        'status': ReviewStatus.draft.wire,
        'approvedBy': null,
        'date': null,
        'note': 'Made with the dashboard activity builder.',
      },
    };
  }

  BuilderSubmission submission() => BuilderSubmission(
    config: configJson(),
    texts: texts,
    engineId: engineId,
    domain: domain,
    primarySkill: primarySkill,
    secondarySkills: secondarySkills,
    contentSetId: contentSetId,
    difficulty: difficulty,
    suitableForHome: suitableForHome,
    aiGenerated: aiGenerated,
  );

  /// The files the draft would add to `content/` (path → JSON).
  Map<String, String> files({String? activityId}) {
    const json = JsonEncoder.withIndent('  ');
    final id = activityId ?? builderPlaceholderId(domain);
    return {
      'shared/activities/$id.json': json.convert(configJson(activityId: id)),
      for (final l in locales)
        '${l.wire}/activities/$id.json': json.convert(texts[l]),
    };
  }
}

/// One problem found by [checkBuilderDraft]: the field and what is wrong
/// (technical text of the loader, never shown: `builderFix` in
/// builder_labels.dart says what to do).
class BuilderIssue {
  const BuilderIssue(this.field, this.message);

  final String field;
  final String message;

  @override
  String toString() => '$field: $message';
}

/// Runs the app's loader rules on [draft] with the picture bank [bank].
/// Empty = the draft can be saved.
List<BuilderIssue> checkBuilderDraft(BuilderDraft draft, PictureBank? bank) {
  final issues = <BuilderIssue>[];
  if (bank == null) {
    return [BuilderIssue('contentRef.contentSetId', draft.contentSetId)];
  }
  // Texts: every key of the template in each locale, never empty; ar and
  // en have the same keys (validator: text parity).
  final keys = {for (final t in draft.template.texts.values) ...t.keys};
  for (final l in draft.locales) {
    final t = draft.texts[l] ?? const {};
    for (final k in keys) {
      final v = t[k];
      final empty = switch (v) {
        final String s => s.trim().isEmpty,
        final Map<String, String> m => m.values.any((x) => x.trim().isEmpty),
        _ => true,
      };
      if (empty) issues.add(BuilderIssue('${l.wire}.$k', 'empty'));
    }
  }
  ActivityConfig config;
  try {
    config = ActivityConfig.fromJson(draft.configJson());
    for (final l in draft.locales) {
      ContentStrings.fromJson(l, draft.texts[l]);
    }
  } on ActivityDataException catch (e) {
    // An empty text is already listed with its name.
    return issues.isEmpty ? [BuilderIssue(e.path, e.message)] : issues;
  }
  final issue = _resolveIssue(config, bank.content);
  if (issue != null) issues.add(issue);
  return issues;
}

final EngineRegistry _registry = previewRegistry();

BuilderIssue? _resolveIssue(ActivityConfig config, ContentSet content) {
  try {
    _registry.resolve(config, content);
    return null;
  } on ActivityDataException catch (e) {
    return BuilderIssue(e.path, e.message);
  } on UnsupportedActivityException catch (e) {
    return BuilderIssue('engineId', e.message);
  } on Object catch (e) {
    return BuilderIssue('engineParams', '$e');
  }
}

/// Whether the game of [draft] can be played with these choices in place
/// of the ones of the draft (texts are not looked at). The builder lists
/// only choices that fit, so a specialist does not meet the rules of the
/// app as errors (BK-124, U11).
bool builderFits(
  BuilderDraft draft,
  PictureBank bank, {
  Map<String, String>? itemTags,
  String? primarySkill,
  int? questionCount,
}) {
  final json = draft.configJson();
  final skill = primarySkill ?? draft.primarySkill;
  try {
    final config = ActivityConfig.fromJson({
      ...json,
      'activityId': builderPlaceholderId(skill.split('.').first),
      'domain': skill.split('.').first,
      'targetSkills': {
        'primary': skill,
        'secondary': [
          for (final s in draft.secondarySkills)
            if (s != skill) s,
        ],
      },
      'questionCount': questionCount ?? draft.questionCount,
      'contentRef': {
        ...json['contentRef']! as Map<String, Object?>,
        'contentSetId': bank.contentSetId,
        'itemTags': itemTags ?? draft.itemTags,
      },
    });
    return _resolveIssue(config, bank.content) == null;
  } on ActivityDataException {
    return false;
  }
}

/// Numbers of questions that work with the choices of [draft].
List<int> fittingQuestionCounts(BuilderDraft draft, PictureBank bank) => [
  for (var n = 1; n <= maxBuilderQuestions; n++)
    if (builderFits(draft, bank, questionCount: n)) n,
];

/// Largest number of questions the builder offers. [Suggestion] A longer
/// activity is tiring; the file format accepts up to 50.
const maxBuilderQuestions = 20;

/// Moves the number of questions to the nearest one that works after a
/// setting changed (some games need a multiple of the cards or targets).
void fitQuestionCount(BuilderDraft draft, PictureBank bank) {
  if (builderFits(draft, bank)) return;
  final fitting = fittingQuestionCounts(draft, bank);
  if (fitting.isEmpty) return;
  fitting.sort(
    (a, b) => (a - draft.questionCount).abs().compareTo(
      (b - draft.questionCount).abs(),
    ),
  );
  draft.questionCount = fitting.first;
}
