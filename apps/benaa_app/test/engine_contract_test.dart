// BK-052: the shared engine contract suite. Every activity of the
// repository's content/ folder (read from disk, never a hard-coded list)
// loads like the app loader, resolves, plans questionCount trials with a
// fixed seed, accepts its modelled answer, refuses a wrong option and
// plays from start to end through the ActivityRunner, emitting the
// FR-RA-01 events in order. Every registered engine has an activity.
// No goldens.
import 'dart:convert';
import 'dart:io';

import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/engine_contract.dart';

/// The repository's content folder, from the app folder (flutter test
/// runs in apps/benaa_app).
const String _contentRoot = '../../content/';

/// Engines with no activity in content/ yet, each with the reason.
const Map<String, String> _enginesWithoutActivity = {
  'ENG.SOUND_PICTURE':
      'waits for the recorded item words (voices, BK-119); its tests use '
      'their own fixture (bk056_sound_picture_test.dart)',
};

List<String> _activityIds() {
  final dir = Directory('${_contentRoot}shared/activities');
  final ids = [
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.json'))
        f.uri.pathSegments.last.replaceFirst(RegExp(r'\.json$'), ''),
  ]..sort();
  return ids;
}

Object? _json(String path) =>
    jsonDecode(File('$_contentRoot$path').readAsStringSync());

/// The app loader ([activityProvider]) on content/, with [registry].
/// No retries, so a refused activity fails at once.
ProviderContainer _loader(EngineRegistry registry) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    contentReaderProvider.overrideWithValue(
      (path) async => File('$_contentRoot$path').readAsStringSync(),
    ),
    engineRegistryProvider.overrideWithValue(registry),
  ],
);

void main() {
  final ids = _activityIds();
  final app = appEngineRegistry();
  final preview = previewEngineRegistry();

  test('content/ has activities', () {
    expect(ids, isNotEmpty);
  });

  test('the preview registry is the app registry plus the gap drafts', () {
    expect(preview.engineIds, containsAll(app.engineIds));
    expect(
      gapEngineDraftsInChildApp,
      isFalse,
      reason: 'D29: gap drafts are not played by children before the pilot',
    );
  });

  test('every registered engine has an activity in content/', () {
    final used = {
      for (final id in ids)
        (_json('shared/activities/$id.json')! as Map)['engineId'],
    };
    for (final engine in preview.engineIds) {
      if (_enginesWithoutActivity.containsKey(engine.value)) {
        expect(
          used,
          isNot(contains(engine.value)),
          reason: '$engine now has an activity: drop the exception',
        );
        continue;
      }
      expect(used, contains(engine.value), reason: '$engine has no activity');
    }
    for (final engine in _enginesWithoutActivity.keys) {
      expect(
        preview.engineIds.map((e) => e.value),
        contains(engine),
        reason: 'exception for an engine that is not registered',
      );
    }
  });

  for (final id in ids) {
    group(id, () {
      late ProviderContainer appLoader;
      late ProviderContainer previewLoader;

      setUp(() {
        appLoader = _loader(app);
        previewLoader = _loader(preview);
      });
      tearDown(() {
        appLoader.dispose();
        previewLoader.dispose();
      });

      test('loads in the child app, or is a gap draft it refuses', () async {
        final config = ActivityConfig.fromJson(
          _json('shared/activities/$id.json'),
        );
        expect(config.activityId.value, id, reason: 'file name = activityId');
        final childApp = app.engineIds.contains(config.engineId);
        if (childApp) {
          final a = await appLoader.read(activityProvider(id).future);
          expect(a.preset.engineId, config.engineId);
        } else {
          expect(
            preview.engineIds,
            contains(config.engineId),
            reason: 'engine ${config.engineId} is registered nowhere',
          );
          await expectLater(
            appLoader.read(activityProvider(id).future),
            throwsA(isA<UnsupportedActivityException>()),
          );
        }
      });

      test('keeps the engine contract and plays to the end', () async {
        final a = await previewLoader.read(activityProvider(id).future);
        for (final locale in a.config.locales) {
          expect(a.strings[locale], isNotNull, reason: '$id texts $locale');
          final textKey = a.config.instructions[locale]!.textKey;
          expect(
            a.strings[locale]!.has(textKey),
            isTrue,
            reason: '$id instruction text "$textKey" ($locale)',
          );
        }
        checkTrialContract(a.preset, a.config, a.content);
        checkEvents(a.config, playThrough(a.preset, a.config, a.content));
      });
    });
  }
}
