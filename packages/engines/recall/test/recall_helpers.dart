import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The repository's content folder (D17): the tests use the real demos.
Object? contentJson(String path) =>
    jsonDecode(File('../../../content/$path').readAsStringSync());

Map<String, Object?> rawActivity(String id) =>
    contentJson('shared/activities/$id.json')! as Map<String, Object?>;

ActivityConfig activity(String id) => ActivityConfig.fromJson(rawActivity(id));

ActivityConfig withParams(
  String id,
  Map<String, Object?> params, {
  int? questionCount,
}) => ActivityConfig.fromJson({
  ...rawActivity(id),
  'engineParams': {
    ...(rawActivity(id)['engineParams']! as Map<String, Object?>),
    ...params,
  },
  'questionCount': ?questionCount,
});

ContentSet contentSet(String id) =>
    ContentSet.fromJson(contentJson('shared/content-sets/$id.json'));

/// Item names and activity texts merged, as the app's player does.
ContentStrings strings(String activityId, ContentLocale locale) {
  final setId =
      (rawActivity(activityId)['contentRef']!
              as Map<String, Object?>)['contentSetId']!
          as String;
  return ContentStrings.fromJson(locale, {
    ...(contentJson('${locale.wire}/content-sets/$setId.json')!
        as Map<String, Object?>),
    ...(contentJson('${locale.wire}/activities/$activityId.json')!
        as Map<String, Object?>),
  });
}

Matcher dataError(String path) =>
    throwsA(isA<ActivityDataException>().having((e) => e.path, 'path', path));

PlayAreaProps playProps({
  required Trial trial,
  required ContentSet content,
  required ContentStrings strings,
  RunnerPhase phase = RunnerPhase.play,
  int hint = 0,
  String? wrong,
  ValueChanged<String>? onChoose,
  double target = 140,
  Addressee addressee = Addressee.boy,
  bool hold = false,
}) => PlayAreaProps(
  trial: trial,
  phase: phase,
  hintLevel: hint,
  wrongOptionId: wrong,
  content: content,
  strings: strings,
  addressee: addressee,
  onChoose: onChoose ?? (_) {},
  targetSize: target,
  hold: hold,
);

/// Pumps [build] in a Binaa-themed app of [size], RTL when [rtl].
Future<void> pumpArea(
  WidgetTester tester,
  Widget Function(BuildContext context) build, {
  Size size = const Size(640, 360),
  bool rtl = false,
}) async {
  // Wide play areas need a screen at least as wide.
  tester.view.physicalSize = Size(max(800, size.width), 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: BinaaTheme.light(),
      locale: Locale(rtl ? 'ar' : 'en'),
      supportedLocales: binaaSupportedLocales,
      localizationsDelegates: binaaLocalizationsDelegates,
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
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
