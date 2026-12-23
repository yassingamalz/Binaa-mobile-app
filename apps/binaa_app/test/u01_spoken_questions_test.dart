// U01: a question that depends on a word is spoken, and an activity whose
// words are not recorded yet is not offered to a child playing alone.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump_player.dart';

const _emotion = 'ACT-EMOTION_FACE-0001';
const _colour = 'ACT-COLOR_FIND-0001';

/// Every recording the activities declare (as if BK-119 were done).
Set<String> _allDeclared() {
  final files = <String>{};
  void collect(Object? v) {
    if (v is Map) v.values.forEach(collect);
    if (v is String) files.add(v);
  }

  for (final f in Directory(
    '${contentAssetRoot}shared/activities',
  ).listSync()) {
    final json = jsonDecode((f as File).readAsStringSync()) as Map;
    collect(json['promptAudio']);
  }
  return files;
}

ProviderContainer _container({
  Set<String> files = const {},
  PlayContext context = PlayContext.home,
  ChildGender gender = ChildGender.boy,
  String locale = 'ar',
}) {
  final c = ProviderContainer(
    overrides: [
      contentReaderProvider.overrideWithValue(readBundledContent),
      bundledContentFilesProvider.overrideWith((ref) async => files),
      playContextProvider.overrideWithValue(context),
      initialLocaleProvider.overrideWithValue(Locale(locale)),
      childGenderStoreProvider.overrideWithValue(
        MemoryChildGenderStore(gender),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<List<String>> _social(ProviderContainer c) async => [
  for (final a in await c.read(
    worldActivitiesProvider(SkillWorld.feelings).future,
  ))
    a.config.activityId.value,
];

void main() {
  setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

  test('every word a trial asks with is in the list of all words', () async {
    final c = _container();
    for (final f in Directory(
      '${contentAssetRoot}shared/activities',
    ).listSync()) {
      final json = jsonDecode((f as File).readAsStringSync()) as Map;
      final id = json['activityId'] as String;
      // The gap engine drafts are not registered in the app.
      final engines = c.read(engineRegistryProvider).engineIds;
      if (!engines.any((e) => e.value == json['engineId'])) continue;
      final a = await c.read(activityProvider(id).future);
      final all = a.preset.allPromptWords(a.config, a.content);
      for (final t in a.preset.planTrials(a.config, a.content, Random(5))) {
        expect(all, containsAll(a.preset.promptWords(t)), reason: id);
      }
    }
  });

  test('missing recordings: not offered alone, offered in a session', () async {
    expect(await _social(_container()), isEmpty);
    expect(
      await _social(_container(context: PlayContext.centerSession)),
      contains(_emotion),
    );
  });

  test('the activity comes back when its recordings exist', () async {
    expect(
      await _social(_container(files: _allDeclared())),
      contains(_emotion),
    );
  });

  test('one missing word is enough, per language', () async {
    final files = _allDeclared()
      ..remove('ar/audio/words/emotion_calm_girl.mp3');
    expect(await _social(_container(files: files)), isNot(contains(_emotion)));
    expect(
      await _social(_container(files: files, locale: 'en')),
      contains(_emotion),
    );
  });

  test('today and the next activity skip it', () async {
    final c = _container();
    // Listened to, as the screen does: the child's stored gender arrives
    // while the session is made and starts it anew (BK-129).
    c.listen(todayActivitiesProvider, (_, _) {});
    final today = await c.read(todayActivitiesProvider.future);
    expect(today, isNotEmpty);
    expect([for (final t in today) t.activityId], isNot(contains(_emotion)));
    expect(
      await c.read(nextDemoActivityProvider('ACT-MEMORY_ANIMAL-0001').future),
      'ACT-ODD_OBJECT-0001',
    );
    expect(
      await c.read(nextDemoActivityProvider(demoActivityIds.last).future),
      demoActivityIds.first,
    );
  });

  testWidgets('the word follows the instruction and the speaker repeats it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(852, 393);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: _emotion,
      gender: ChildGender.girl,
      overrides: [
        bundledContentFilesProvider.overrideWith((ref) async => _allDeclared()),
      ],
    );
    final instruction =
        '${contentAssetRoot}ar/audio/instr/instr_emotion_face_girl.mp3';
    expect(h.voice.played, hasLength(2));
    expect(h.voice.played.first, instruction);
    final word = h.voice.played.last;
    expect(word, startsWith('${contentAssetRoot}ar/audio/words/emotion_'));
    await tester.tap(find.byKey(const Key('promptReplay')));
    // The speaker repeats the instruction and the word.
    expect(h.voice.played, [instruction, word, instruction, word]);

    // The next question says its own word.
    await tester.tap(answerCard(currentAnswer(tester).right));
    await waitFeedback(tester);
    expect(h.voice.played.last, isNot(word));
    expect(h.voice.played.last, contains('/words/emotion_'));
  });

  testWidgets('a story is read page by page (BK-134)', (tester) async {
    final h = await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: 'ACT-STORY-0001',
      overrides: [
        bundledContentFilesProvider.overrideWith((ref) async => _allDeclared()),
      ],
    );
    const instruction = '${contentAssetRoot}ar/audio/instr/instr_story.mp3';
    String clip(String name) =>
        '${contentAssetRoot}ar/audio/words/story_picnic_$name.mp3';
    expect(h.voice.played, [instruction, clip('1')]);
    await tester.tap(find.byKey(const Key('storyNext')));
    await tester.pump();
    expect(h.voice.played.skip(2), [clip('2')]);
    // The speaker repeats the page on the screen, not the first one.
    await tester.tap(find.byKey(const Key('promptReplay')));
    expect(h.voice.played.skip(3), [instruction, clip('2')]);
    await tester.tap(find.byKey(const Key('storyNext')));
    await tester.pump();
    expect(h.voice.played.last, clip('q_bag'));
    // The next question begins with the page after it.
    await tester.tap(find.byKey(const Key('answerCard_fruit_apple')));
    await waitFeedback(tester);
    expect(h.voice.played.last, clip('3'));
  });

  test('every word of every game is recorded (BK-134)', () async {
    final files = {
      for (final f in Directory(
        contentAssetRoot,
      ).listSync(recursive: true).whereType<File>())
        f.path.substring(contentAssetRoot.length),
    };
    final c = _container(files: files);
    for (final id in demoActivityIds) {
      final a = await c.read(activityProvider(id).future);
      for (final locale in a.config.locales) {
        for (final child in Addressee.values) {
          expect(a.needsReader(locale, child), isFalse, reason: '$id $locale');
        }
      }
    }
  });

  testWidgets('nothing is played for a word that is not recorded', (
    tester,
  ) async {
    final h = await pumpPlayer(
      tester,
      const Locale('ar'),
      activityId: _emotion,
      overrides: [
        bundledContentFilesProvider.overrideWith((ref) async => const {}),
      ],
    );
    expect(h.voice.played.where((p) => p.contains('/words/')), isEmpty);
  });

  testWidgets('a colour question shows the colour', (tester) async {
    await pumpPlayer(tester, const Locale('ar'), activityId: _colour);
    expect(find.byKey(const Key('promptSwatch')), findsOneWidget);
  });
}
