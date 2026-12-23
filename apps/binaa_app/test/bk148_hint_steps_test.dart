// BK-148 (C78): in every game each step of the help shows more than the one
// before. Every activity of the content is opened at its first question; the
// help goes up one step at a time and the picture on the screen must change
// each time. Step 1 is a voice (the instruction again), so it is not
// compared.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_fonts.dart';

Object? _json(String path) =>
    jsonDecode(File('$contentAssetRoot$path').readAsStringSync());

List<String> _ids() => [
  for (final f in Directory('${contentAssetRoot}shared/activities').listSync())
    if (f.path.endsWith('.json')) f.uri.pathSegments.last.split('.').first,
]..sort();

const _frame = Key('hintFrame');

Future<Uint8List> _pixels(WidgetTester tester) async {
  final box = tester.renderObject<RenderRepaintBoundary>(find.byKey(_frame));
  late Uint8List bytes;
  await tester.runAsync(() async {
    final image = await box.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    bytes = data!.buffer.asUint8List();
    image.dispose();
  });
  return bytes;
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  setUpAll(loadTestFonts);

  final container = ProviderContainer();
  tearDownAll(container.dispose);
  final registry = container.read(engineRegistryProvider);

  for (final id in _ids()) {
    final engine =
        (_json('shared/activities/$id.json')!
            as Map<String, Object?>)['engineId'];
    // The gap drafts are not in the child app (D29).
    if (!registry.engineIds.any((e) => '$e' == engine)) continue;
    testWidgets('$id: every help step shows more', (tester) async {
      tester.view.physicalSize = const Size(760, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final config = ActivityConfig.fromJson(
        _json('shared/activities/$id.json'),
      );
      final set = config.contentRef.contentSetId;
      final content = ContentSet.fromJson(
        _json('shared/content-sets/$set.json'),
      );
      final strings = ContentStrings.fromJson(ContentLocale.ar, {
        ..._json('ar/content-sets/$set.json')! as Map<String, Object?>,
        ..._json('ar/activities/$id.json')! as Map<String, Object?>,
      });
      final preset = registry.resolve(config, content);
      final trial = preset.planTrials(config, content, Random(5)).first;

      Future<Uint8List> show(int level) async {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: BinaaTheme.light(),
            locale: const Locale('ar'),
            supportedLocales: binaaSupportedLocales,
            localizationsDelegates: binaaLocalizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: MotorAccessScope(
              access: MotorAccess.none,
              child: RepaintBoundary(
                key: _frame,
                child: Builder(
                  builder: (context) => preset.buildPlayArea(
                    context,
                    PlayAreaProps(
                      trial: trial,
                      phase: level >= 4
                          ? RunnerPhase.modelling
                          : RunnerPhase.play,
                      hintLevel: level,
                      wrongOptionId: null,
                      content: content,
                      strings: strings,
                      addressee: Addressee.boy,
                      onChoose: (_) {},
                      targetSize: 96,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        return _pixels(tester);
      }

      var before = await show(0);
      final silent = <int>[];
      for (final level in config.hints.levels.where((l) => l >= 2)) {
        final now = await show(level);
        if (_same(before, now)) silent.add(level);
        before = now;
      }
      expect(silent, isEmpty, reason: 'steps that show nothing new');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
