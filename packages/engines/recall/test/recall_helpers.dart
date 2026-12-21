import 'dart:convert';
import 'dart:io';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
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
);

/// Pumps [build] in a Benaa-themed app of [size], RTL when [rtl].
Future<void> pumpArea(
  WidgetTester tester,
  Widget Function(BuildContext context) build, {
  Size size = const Size(640, 360),
  bool rtl = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: BenaaTheme.light(),
      locale: Locale(rtl ? 'ar' : 'en'),
      supportedLocales: benaaSupportedLocales,
      localizationsDelegates: benaaLocalizationsDelegates,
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
