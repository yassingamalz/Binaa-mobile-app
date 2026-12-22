import 'dart:convert';
import 'dart:io';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Object?> _json(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync())
        as Map<String, Object?>;

/// A demo activity of the repository, with [params] put over its own.
ActivityConfig demoActivity(
  String id, {
  Map<String, Object?> params = const {},
  Map<String, Object?> fields = const {},
}) {
  final raw = _json('shared/activities/$id.json');
  return ActivityConfig.fromJson({
    ...raw,
    ...fields,
    'engineParams': {
      ...raw['engineParams']! as Map<String, Object?>,
      ...params,
    },
  });
}

ContentSet demoSet(String id) =>
    ContentSet.fromJson(_json('shared/content-sets/$id.json'));

ContentStrings demoStrings(String setId) => ContentStrings.fromJson(
  ContentLocale.en,
  _json('en/content-sets/$setId.json'),
);

Matcher dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

/// Shows the play area of [trial] and returns the reported options.
Future<List<String>> pumpArea(
  WidgetTester tester,
  EnginePreset<Trial> preset,
  Trial trial, {
  required ContentSet content,
  MotorAccess access = MotorAccess.none,
  RunnerPhase phase = RunnerPhase.play,
  int hint = 0,
  Size size = const Size(556, 187),
  bool rtl = false,
  bool calm = false,
  double targetSize = 96,
}) async {
  final chosen = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: calm ? BinaaTheme.lowStimulation() : BinaaTheme.light(),
      locale: Locale(rtl ? 'ar' : 'en'),
      supportedLocales: binaaSupportedLocales,
      localizationsDelegates: binaaLocalizationsDelegates,
      home: MotorAccessScope(
        access: access,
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
                  wrongOptionId: null,
                  content: content,
                  strings: demoStrings(content.contentSetId.value),
                  addressee: Addressee.girl,
                  onChoose: chosen.add,
                  targetSize: targetSize,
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
