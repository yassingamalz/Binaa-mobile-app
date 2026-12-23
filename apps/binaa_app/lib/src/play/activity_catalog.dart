import 'dart:convert';

import 'package:binaa_engine_bubbles/binaa_engine_bubbles.dart';
import 'package:binaa_engine_build_steps/binaa_engine_build_steps.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_engine_coloring/binaa_engine_coloring.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:binaa_engine_recall/binaa_engine_recall.dart';
import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_engine_story/binaa_engine_story.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_results.dart';

/// Folder of the bundled content (copy of `content/`, D17; made by
/// `tool/content/bundle.py`).
const String contentAssetRoot = 'assets/content/';

/// The activities "start training" offers until plans and assignments
/// exist (D71): the first game, then the next one on «نشاط جديد».
/// Demo drafts, not clinical settings (D6).
const List<String> demoActivityIds = [
  'ACT-ODD_SHAPE-0001',
  'ACT-MATCH_SHAPE-0001',
  'ACT-SORT_COLOR-0001',
  'ACT-ODD_COLOR-0001',
  'ACT-MEMORY_ANIMAL-0001',
  'ACT-EMOTION_FACE-0001',
  // BK-061: real pictures (CS-OBJECTS-01, Codex CLI, D73).
  'ACT-ODD_OBJECT-0001',
  'ACT-MATCH_OBJECT-0001',
  'ACT-SORT_FRUIT_ANIMAL-0001',
  'ACT-MEMORY_FRUIT-0001',
  'ACT-SORT_CLOTHES_HOME-0001',
  'ACT-EMOTION_FACE-0002',
  // BK-116: different members of one kind.
  'ACT-ODD_OBJECT-0002',
  // BK-119: spoken words and their pictures.
  'ACT-SOUND_WORD-0001',
  'ACT-SOUND_WORD-0002',
  // BK-127: the engines of BK-084 and BK-085, until now only reachable by
  // ID. A story comes back by itself when its pages are recorded
  // ([LoadedActivity.needsReader]). The gap engines stay out (D29).
  'ACT-SEQUENCE_COMPLETE-0001',
  'ACT-MATCH_RELATED-0001',
  'ACT-MISSING_PART-0001',
  'ACT-DRAG_PUZZLE-0001',
  'ACT-ROUTINE_ORDER-0001',
  'ACT-COMPARE_SIZE-0001',
  'ACT-SENTENCE_BUILDER-0001',
  'ACT-SOCIAL_CHOICE-0001',
  'ACT-OBJECT_FUNCTION-0001',
  'ACT-COLOR_FIND-0001',
  'ACT-COUNTING-0001',
  'ACT-REPEAT_SEQUENCE-0001',
  'ACT-WHAT_IS_MISSING-0001',
  'ACT-HIDDEN_OBJECTS-0001',
  'ACT-AUDIO_INSTRUCTIONS-0001',
  'ACT-SPOT_DIFFERENCE-0001',
  'ACT-TRACE-0001',
  'ACT-MAZE-0001',
  'ACT-STORY-0001',
  // BK-127: harder variants of the same games (draft, D6).
  'ACT-COUNTING-0002',
  'ACT-MAZE-0002',
  'ACT-SEQUENCE_COMPLETE-0002',
  'ACT-MEMORY_ANIMAL-0002',
  'ACT-REPEAT_SEQUENCE-0002',
  'ACT-WHAT_IS_MISSING-0002',
  'ACT-HIDDEN_OBJECTS-0002',
  'ACT-SPOT_DIFFERENCE-0002',
  'ACT-TRACE-0002',
  'ACT-MISSING_PART-0002',
  'ACT-COLOR_FIND-0002',
  'ACT-SORT_COLOR-0002',
  'ACT-SORT_FRUIT_ANIMAL-0002',
  'ACT-DRAG_PUZZLE-0002',
  'ACT-MATCH_OBJECT-0002',
  // BK-130: games with another gesture. Their instruction is not recorded
  // yet; the pictures beside the game show what to do.
  'ACT-BUBBLES-0001',
  'ACT-COLORING-0001',
  'ACT-BUILD_STEPS-0001',
  'ACT-COLORING-0003',
  'ACT-BUBBLES-0002',
  'ACT-COLORING-0002',
  'ACT-BUILD_STEPS-0002',
  'ACT-BUILD_STEPS-0003',
  // BK-131: at least five games in every world (drafts, D6), a spread of
  // easy and hard. No two neighbours of one world.
  'ACT-AUDIO_INSTRUCTIONS-0002',
  'ACT-ROUTINE_ORDER-0002',
  'ACT-SOUND_WORD-0003',
  'ACT-EMOTION_FACE-0003',
  'ACT-TRACE-0004',
  'ACT-BUBBLES-0003',
  'ACT-COMPARE_SIZE-0002',
  'ACT-SOUND_WORD-0004',
  'ACT-BUILD_STEPS-0004',
  'ACT-SENTENCE_BUILDER-0002',
  'ACT-COLORING-0004',
  'ACT-SPOT_DIFFERENCE-0003',
  'ACT-AUDIO_INSTRUCTIONS-0004',
  'ACT-TRACE-0003',
  'ACT-EMOTION_FACE-0004',
  'ACT-ROUTINE_ORDER-0003',
  'ACT-OBJECT_FUNCTION-0002',
  'ACT-AUDIO_INSTRUCTIONS-0003',
  'ACT-BUILD_STEPS-0005',
  'ACT-COUNTING-0003',
  'ACT-SOUND_WORD-0005',
  'ACT-TRACE-0005',
  // BK-138, BK-139: animals and birds – food, homes, differences, parts of
  // the body (drafts, D6; drawings until the pictures are made). The two
  // listening games come back by themselves when their words are recorded.
  'ACT-CATEGORY_SORT-0101',
  'ACT-BUBBLES-0101',
  'ACT-MATCH_RELATED-0101',
  'ACT-ODD_OBJECT-0101',
  'ACT-SOUND_WORD-0101',
  'ACT-BUILD_STEPS-0101',
  'ACT-CATEGORY_SORT-0105',
  'ACT-CATEGORY_SORT-0102',
  'ACT-AUDIO_INSTRUCTIONS-0101',
  'ACT-MATCH_RELATED-0102',
  'ACT-MISSING_PART-0101',
  'ACT-CATEGORY_SORT-0103',
  'ACT-MATCH_RELATED-0103',
  'ACT-BUILD_STEPS-0102',
  'ACT-MATCH_RELATED-0105',
  'ACT-CATEGORY_SORT-0104',
  'ACT-MATCH_RELATED-0104',
  'ACT-MATCH_RELATED-0106',
  // BK-140, BK-141, BK-142: vehicles and where they move, where things come
  // from and what belongs together, things of the home (drafts, D6). The
  // last three wait for the recordings of their questions.
  'ACT-MATCH_RELATED-0202',
  'ACT-HIDDEN_OBJECTS-0201',
  'ACT-SORT_TRANSPORT-0201',
  'ACT-MATCH_RELATED-0205',
  'ACT-COUNTING-0201',
  'ACT-MISSING_PART-0201',
  'ACT-SORT_ROOMS-0201',
  'ACT-WHAT_IS_MISSING-0201',
  'ACT-MATCH_RELATED-0203',
  'ACT-BUILD_STEPS-0201',
  'ACT-SORT_ELECTRIC-0201',
  'ACT-MEMORY_THINGS-0201',
  'ACT-MATCH_RELATED-0206',
  'ACT-SORT_PARTS-0201',
  'ACT-SORT_USES-0201',
  'ACT-SORT_TRANSPORT-0202',
  'ACT-MATCH_RELATED-0204',
  'ACT-OBJECT_FUNCTION-0201',
  'ACT-SOUND_WORD-0201',
  'ACT-OBJECT_FUNCTION-0202',
];

/// Version of the app in result events (pubspec.yaml `version`).
const String binaaAppVersion = '0.1.0';

/// Pseudonymous child ID of the demo profile in result events: events
/// need a UUID (docs/04 §2.5) and the demo child has none yet.
/// Fictional; no real child data.
const String demoChildRefUuid = '00000000-0000-4000-8000-00000000d3e0';

/// One activity ready to play: config, content and texts of each locale.
class LoadedActivity {
  const LoadedActivity({
    required this.config,
    required this.content,
    required this.strings,
    required this.preset,
    this.bundledFiles = const {},
  });

  final ActivityConfig config;
  final ContentSet content;
  final Map<ContentLocale, ContentStrings> strings;
  final EnginePreset<Trial> preset;

  /// Content files that exist on the device ([bundledContentFilesProvider]).
  final Set<String> bundledFiles;

  /// The recording of [word] (relative to the content folder), or null
  /// while it is not recorded (U01, BK-119).
  String? voiceOf(PromptWord word, ContentLocale locale, Addressee child) {
    final file = word.fileIn(config, locale, child);
    return file != null && bundledFiles.contains(file) ? file : null;
  }

  /// True while a word the questions depend on is not recorded: somebody
  /// has to read it to the child, so the activity is only for a session
  /// with an adult. Read from the files, so an activity comes back by
  /// itself when its last recording arrives.
  bool needsReader(ContentLocale locale, Addressee child) => preset
      .allPromptWords(config, content)
      .any((w) => voiceOf(w, locale, child) == null);

  /// Texts of [locale], or of the first locale the activity has.
  ContentStrings stringsFor(ContentLocale locale) =>
      strings[locale] ?? strings[config.locales.first]!;
}

/// The gap engines #26–#28 (BK-086) are not played by children: D29
/// adds them after the pilot, with the clinical owner's approval. Until
/// then the child app does not register them, so an activity of theirs is
/// never offered (docs/12 §8.2) [pending D6].
const bool gapEngineDraftsInChildApp = false;

/// Engines of this app version (docs/12 §8.2): the families of the
/// catalog (§5.1, and §4.3 for BK-130).
final engineRegistryProvider = Provider<EngineRegistry>((ref) {
  final registry = EngineRegistry();
  registerChoiceFamily(registry, gapDrafts: gapEngineDraftsInChildApp);
  registerPairingFamily(registry);
  registerSlotsFamily(registry, gapDrafts: gapEngineDraftsInChildApp);
  registerRecallFamily(registry);
  registerSceneFamily(registry);
  registerStoryFamily(registry);
  registerPathFamily(registry);
  // BK-130: games with another gesture (catalog §4.3).
  registerBubblesFamily(registry);
  registerColoringFamily(registry);
  registerBuildFamily(registry);
  return registry;
});

/// Where result events go: the encrypted outbox on the device (BK-050,
/// D72). Nothing is sent to a server yet (D7); nothing is logged
/// (CLAUDE.md §10).
final resultSinkProvider = Provider<ResultSink>(
  (ref) => OutboxResultSink(ref.watch(outboxProvider)),
);

/// Reads files of the bundled content.
typedef ContentReader = Future<String> Function(String path);

final contentReaderProvider = Provider<ContentReader>(
  (ref) =>
      (path) => rootBundle.loadString('$contentAssetRoot$path'),
);

/// Paths of the content files in the app, relative to the content folder.
/// Empty when the list cannot be read: words then count as not recorded.
final bundledContentFilesProvider = FutureProvider<Set<String>>((ref) async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return {
      for (final asset in manifest.listAssets())
        if (asset.startsWith(contentAssetRoot))
          asset.substring(contentAssetRoot.length),
    };
  } on Object {
    return const {};
  }
});

/// Loads and checks an activity (docs/12 §8.4 "device" step). Throws
/// [ActivityDataException] or [UnsupportedActivityException].
final activityProvider = FutureProvider.family<LoadedActivity, String>((
  ref,
  activityId,
) async {
  final read = ref.watch(contentReaderProvider);
  final config = ActivityConfig.fromJson(
    jsonDecode(await read('shared/activities/$activityId.json')),
  );
  final setId = config.contentRef.contentSetId.value;
  final content = ContentSet.fromJson(
    jsonDecode(await read('shared/content-sets/$setId.json')),
  );
  final strings = <ContentLocale, ContentStrings>{};
  for (final locale in config.locales) {
    final activityTexts = jsonDecode(
      await read('${locale.wire}/activities/$activityId.json'),
    ) as Map<String, Object?>;
    final itemTexts = jsonDecode(
      await read('${locale.wire}/content-sets/$setId.json'),
    ) as Map<String, Object?>;
    // Same merge rule as a published bundle (ActivityBundle, BK-060).
    strings[locale] = mergeContentStrings(
      locale,
      contentSetTexts: itemTexts,
      activityTexts: activityTexts,
    );
  }
  final preset = ref.watch(engineRegistryProvider).resolve(config, content);
  final files = await ref.watch(bundledContentFilesProvider.future);
  return LoadedActivity(
    config: config,
    content: content,
    strings: strings,
    preset: preset,
    bundledFiles: files,
  );
});
