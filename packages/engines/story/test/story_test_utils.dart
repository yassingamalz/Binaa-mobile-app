import 'dart:convert';
import 'dart:io';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): the tests use the real demo
/// activities.
Object? contentJson(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

ActivityConfig activity(
  String activityId, {
  Map<String, Object?>? engineParams,
  int? questionCount,
  Map<String, Object?>? contentRef,
}) => ActivityConfig.fromJson({
  ...contentJson('shared/activities/$activityId.json')! as Map<String, Object?>,
  'engineParams': ?engineParams,
  'questionCount': ?questionCount,
  'contentRef': ?contentRef,
});

ContentSet contentSet(String id) =>
    ContentSet.fromJson(contentJson('shared/content-sets/$id.json'));

/// Content-set texts merged with the activity texts, as the app does.
ContentStrings strings(String locale, String activityId, String setId) =>
    ContentStrings.fromJson(ContentLocale.fromWire(locale), {
      ...contentJson('$locale/content-sets/$setId.json')!
          as Map<String, Object?>,
      ...contentJson('$locale/activities/$activityId.json')!
          as Map<String, Object?>,
    });

/// Props of [trial] with the usual defaults.
PlayAreaProps props(
  Trial trial,
  ContentSet content,
  ContentStrings strings,
  List<String> taps, {
  RunnerPhase phase = RunnerPhase.play,
  int hintLevel = 0,
  String? wrongOptionId,
  Addressee addressee = Addressee.boy,
  ValueChanged<List<PromptWord>>? onShowWords,
}) => PlayAreaProps(
  trial: trial,
  phase: phase,
  hintLevel: hintLevel,
  wrongOptionId: wrongOptionId,
  content: content,
  strings: strings,
  addressee: addressee,
  onChoose: taps.add,
  targetSize: 120,
  onShowWords: onShowWords,
);

/// Pumps [build] in [locale] (Arabic = RTL) in an area of [size].
Future<void> pumpArea(
  WidgetTester tester,
  Widget Function(BuildContext context) build, {
  String locale = 'ar',
  Size size = const Size(900, 560),
  MotorAccess access = MotorAccess.none,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: BinaaTheme.light(),
      locale: Locale(locale),
      localizationsDelegates: binaaLocalizationsDelegates,
      supportedLocales: binaaSupportedLocales,
      home: MotorAccessScope(
        access: access,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: Builder(builder: build),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Centre of the widget with [key].
Offset centreOf(WidgetTester tester, String key) =>
    tester.getCenter(find.byKey(Key(key)).first);
