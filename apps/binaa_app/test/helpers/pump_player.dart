import 'dart:io';
import 'dart:math';

import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/common/game_sounds.dart';
import 'package:binaa_app/src/common/voice_prompts.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_app/src/play/activity_player_screen.dart';
import 'package:binaa_app/src/play/moving_character.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Records what the player would say.
class RecordingVoice implements VoicePrompts {
  final List<String> played = [];
  int stops = 0;

  @override
  Future<void> play(String name, Locale locale) async =>
      played.add('$name/${locale.languageCode}');

  @override
  Future<void> playAsset(String assetPath) async => played.add(assetPath);

  @override
  Future<void> playAssets(List<String> assetPaths) async =>
      played.addAll(assetPaths);

  @override
  Future<void> stop() async => stops++;

  @override
  void dispose() {}
}

/// What the player of the last [pumpPlayer] produced.
class PlayerHarness {
  PlayerHarness(this.sink, this.voice, this.exits, this.newActivities);

  final MemoryResultSink sink;
  final RecordingVoice voice;
  final List<String> exits;
  final List<String> newActivities;
}

/// Reads a file of the bundled content copy (no real I/O waits).
Future<String> readBundledContent(String path) async =>
    File('$contentAssetRoot$path').readAsStringSync();

/// Shows the activity player (C05) for [activityId] with the questions
/// and cards in a fixed order ([seed]), the theme of [mode] and the boy /
/// girl choice [gender]; waits for the content and the pictures.
Future<PlayerHarness> pumpPlayer(
  WidgetTester tester,
  Locale locale, {
  String activityId = 'ACT-ODD_SHAPE-0001',
  ChildGender gender = ChildGender.boy,
  BinaaThemeMode mode = BinaaThemeMode.standard,
  int seed = 3,
  ContentReader? reader,
  String? assignmentId,
  bool lastOfToday = false,
  RecordingVoice? withVoice,
  GameSounds sounds = const SilentGameSounds(),
  bool characterMotion = false,
  VoidCallback? onStickers,
  ChildProgressStore? progress,
  List<Override> overrides = const [],
}) async {
  final sink = MemoryResultSink();
  final voice = withVoice ?? RecordingVoice();
  final exits = <String>[];
  final newActivities = <String>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        childGenderStoreProvider.overrideWithValue(
          MemoryChildGenderStore(gender),
        ),
        voicePromptsProvider.overrideWithValue(voice),
        gameSoundsProvider.overrideWithValue(sounds),
        // Still pictures by default, so the goldens do not depend on time.
        characterMotionProvider.overrideWithValue(characterMotion),
        resultSinkProvider.overrideWithValue(sink),
        // The bundled files, read without real I/O waits.
        contentReaderProvider.overrideWithValue(reader ?? readBundledContent),
        // No database in widget tests: progress kept in memory (BK-067).
        childProgressStoreProvider.overrideWithValue(
          progress ?? ChildProgressStore(null),
        ),
        ...overrides,
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: BinaaTheme.forMode(mode),
        locale: locale,
        supportedLocales: binaaSupportedLocales,
        localizationsDelegates: binaaLocalizationsDelegates,
        home: ActivityPlayerScreen(
          activityId: activityId,
          random: Random(seed),
          assignmentId: assignmentId,
          lastOfToday: lastOfToday,
          onStickers: onStickers,
          onExit: () => exits.add(activityId),
          onNewActivity: () => newActivities.add(activityId),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await precacheAll(tester);
  return PlayerHarness(sink, voice, exits, newActivities);
}

/// Decodes every picture on screen, then lets them fade in.
Future<void> precacheAll(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Finder answerCard(String optionId) => find.byKey(Key('answerCard_$optionId'));

/// Option IDs of the current question: the odd one and the others.
({String odd, List<String> members}) currentOptions(WidgetTester tester) {
  final keys = [
    for (final e in find.byType(AnswerCard).evaluate())
      ((e.widget.key! as ValueKey<String>).value).substring(
        'answerCard_'.length,
      ),
  ];
  final cards = {
    for (final id in keys)
      id: tester.widget<AnswerCard>(answerCard(id)).semanticLabel,
  };
  // The odd card has the label no other card has.
  final odd = cards.entries
      .firstWhere(
        (e) => cards.values.where((label) => label == e.value).length == 1,
      )
      .key;
  return (
    odd: odd,
    members: [
      for (final k in keys)
        if (k != odd) k,
    ],
  );
}

/// Pumps until the feedback timers have run.
Future<void> waitFeedback(WidgetTester tester) async {
  await tester.pump(praiseDuration);
  await tester.pump(const Duration(milliseconds: 400));
}

/// The right option and the wrong ones of the current question, for any
/// engine of the app (read from the trial the play area shows).
({String right, List<String> wrong}) currentAnswer(WidgetTester tester) {
  final keys = [
    for (final e in find.byType(AnswerCard).evaluate())
      ((e.widget.key! as ValueKey<String>).value).substring(
        'answerCard_'.length,
      ),
  ];
  Trial? trial;
  for (final w in [
    ...tester
        .widgetList<OddOneOutPlayArea>(find.byType(OddOneOutPlayArea))
        .map((w) => w.props.trial),
    ...tester
        .widgetList<MatchIdenticalPlayArea>(find.byType(MatchIdenticalPlayArea))
        .map((w) => w.props.trial),
    ...tester
        .widgetList<CategorySortPlayArea>(find.byType(CategorySortPlayArea))
        .map((w) => w.props.trial),
    ...tester
        .widgetList<EmotionFacesPlayArea>(find.byType(EmotionFacesPlayArea))
        .map((w) => w.props.trial),
  ]) {
    trial = w;
  }
  final right = switch (trial) {
    final OddOneOutTrial t => t.oddOptionId,
    final MatchIdenticalTrial t => t.matchOptionId,
    final CategorySortTrial t => t.rightOptionId,
    final EmotionFacesTrial t => t.answerOptionId,
    _ => throw StateError('no play area on screen'),
  };
  return (
    right: right,
    wrong: [
      for (final k in keys)
        if (k != right) k,
    ],
  );
}
