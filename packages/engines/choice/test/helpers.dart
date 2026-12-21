import 'dart:convert';
import 'dart:io';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): tests use the real demo
/// activities.
Object? readContent(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

ActivityConfig activity(String id) =>
    ActivityConfig.fromJson(readContent('shared/activities/$id.json'));

/// [id] with other `engineParams`.
ActivityConfig withParams(String id, Map<String, Object?> params) {
  final json =
      readContent('shared/activities/$id.json')! as Map<String, Object?>;
  return ActivityConfig.fromJson({...json, 'engineParams': params});
}

ContentSet contentSet(String id) =>
    ContentSet.fromJson(readContent('shared/content-sets/$id.json'));

/// Content-set texts merged with the activity texts (as the app does).
ContentStrings strings(ContentLocale locale, String setId, String actId) {
  final loc = locale.name;
  final set = readContent('$loc/content-sets/$setId.json')! as Map;
  final act = readContent('$loc/activities/$actId.json')! as Map;
  return ContentStrings.fromJson(locale, {...set, ...act});
}

Matcher throwsAt(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

/// Pumps [preset]'s play area for [trial]; returns the chosen options.
Future<List<String>> pumpBoard(
  WidgetTester tester,
  EnginePreset<Trial> preset,
  Trial trial,
  ContentSet content,
  ContentStrings strings, {
  RunnerPhase phase = RunnerPhase.play,
  int hint = 0,
  String? wrong,
  Size size = const Size(700, 420),
  bool eastern = false,
  TextDirection direction = TextDirection.ltr,
  Locale locale = const Locale('en'),
}) async {
  final chosen = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: BenaaTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: Builder(
              builder: (context) => preset.buildPlayArea(
                context,
                PlayAreaProps(
                  trial: trial,
                  phase: phase,
                  hintLevel: hint,
                  wrongOptionId: wrong,
                  content: content,
                  strings: strings,
                  addressee: Addressee.boy,
                  onChoose: chosen.add,
                  targetSize: 120,
                  easternNumerals: eastern,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return chosen;
}

AnswerCardState cardStateOf(WidgetTester tester, String optionId) =>
    tester.widget<AnswerCard>(find.byKey(Key('answerCard_$optionId'))).state;

/// Every card of [trials] has a unique id, and [answer] is one of them.
void expectWellFormed(List<ChoiceBoardTrial> trials) {
  for (final t in trials) {
    final ids = [for (final o in t.options) o.optionId];
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, contains(t.answerOptionId));
    expect(t.acceptedOptionIds, contains(t.answerOptionId));
    for (final o in t.options) {
      expect(o.face, isNotNull);
    }
  }
}
