/// The off-screen task catalogue of W06 (BK-090, FR-AS-09).
///
/// Tasks are content, not code (D17, D28): `content/shared/offscreen-tasks/`
/// with the texts per locale in `content/<locale>/offscreen-tasks/`, checked
/// by `tool/content/validate.py` and bundled into the dashboard by
/// `tool/bundle_content.py`. A task is a starting point: the specialist can
/// change every text before assigning it. The catalogue tasks are demo
/// drafts until the clinical owner reviews them **[Assumption – pending D6]**.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../backend/backend.dart';
import '../widgets/preview_player.dart' show PreviewReader, dashContentRoot;

/// Lists the bundled asset paths (replaced in tests).
typedef AssetLister = Future<List<String>> Function();

/// Every asset path of the dashboard bundle.
Future<List<String>> bundledAssets() async =>
    (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets();

/// Reads a file of the bundled content.
Future<String> bundledContent(String path) =>
    rootBundle.loadString('$dashContentRoot$path');

/// IDs of the bundled files in `shared/<folder>/`, sorted.
Future<List<String>> bundledIds(String folder, {AssetLister? list}) async {
  final prefix = '${dashContentRoot}shared/$folder/';
  return [
    for (final p in await (list ?? bundledAssets)())
      if (p.startsWith(prefix) && p.endsWith('.json'))
        p.substring(prefix.length, p.length - '.json'.length),
  ]..sort();
}

/// One task of the catalogue with its texts in both languages.
class OffscreenTaskTemplate {
  const OffscreenTaskTemplate({
    required this.taskId,
    required this.domain,
    required this.primarySkill,
    required this.suggestedFrequencyPerWeek,
    required this.title,
    required this.task,
    required this.guidance,
  });

  final String taskId;
  final String domain;
  final String primarySkill;
  final int suggestedFrequencyPerWeek;
  final BiText title;
  final BiText task;
  final ParentGuidance guidance;
}

/// Loads every bundled off-screen task. A task whose files cannot be read
/// is left out (the validator reports it in CI).
Future<List<OffscreenTaskTemplate>> loadOffscreenCatalog({
  PreviewReader? read,
  AssetLister? list,
}) async {
  final reader = read ?? bundledContent;
  final out = <OffscreenTaskTemplate>[];
  for (final id in await bundledIds('offscreen-tasks', list: list)) {
    try {
      final shared =
          jsonDecode(await reader('shared/offscreen-tasks/$id.json'))
              as Map<String, Object?>;
      Future<Map<String, Object?>> texts(String locale) async =>
          jsonDecode(await reader('$locale/offscreen-tasks/$id.json'))
              as Map<String, Object?>;
      final ar = await texts('ar');
      final en = await texts('en');
      BiText bi(String key) =>
          BiText(ar: '${ar[key] ?? ''}', en: '${en[key] ?? ''}');
      out.add(
        OffscreenTaskTemplate(
          taskId: shared['taskId']! as String,
          domain: shared['domain']! as String,
          primarySkill: shared['primarySkill']! as String,
          suggestedFrequencyPerWeek:
              (shared['suggestedFrequencyPerWeek']! as num).toInt(),
          title: bi('title'),
          task: bi('task'),
          guidance: ParentGuidance(
            whatItTrains: bi('whatItTrains'),
            howToHelp: bi('howToHelp'),
            howLong: bi('howLong'),
            ifFrustrated: bi('ifFrustrated'),
          ),
        ),
      );
    } on Object {
      continue;
    }
  }
  return out;
}
