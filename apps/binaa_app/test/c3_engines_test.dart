// Wave C3 engines (BK-084 presets, BK-085 families, BK-086 gap drafts) in
// the app player. The demo activities are drafts [pending D6]; since BK-127
// they are in the child's demo rotation (the gap drafts are not, D29).
// - start of every C3 demo: 2 languages x iphone (+ ipad11 for the Flame
//   Path family) = 34 goldens
// Files in test/goldens/. The goldens are generated on CI (Linux):
//   flutter test --update-goldens test/c3_engines_test.dart
// Behaviour only (no goldens):
//   flutter test test/c3_engines_test.dart --plain-name "C3 behaviour"
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

/// C3 demos a child can play (draft, pending D6).
const _playable = [
  // BK-084 presets.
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
  // BK-085 families.
  'ACT-REPEAT_SEQUENCE-0001',
  'ACT-WHAT_IS_MISSING-0001',
  'ACT-HIDDEN_OBJECTS-0001',
  'ACT-AUDIO_INSTRUCTIONS-0001',
  'ACT-SPOT_DIFFERENCE-0001',
  'ACT-STORY-0001',
];

/// The Flame Path family (D3) also gets tablet goldens.
const _path = ['ACT-TRACE-0001', 'ACT-MAZE-0001'];

/// BK-086 gap drafts: D29, after the pilot with clinical-owner approval.
const _gap = [
  'ACT-RULE_SWITCH-0001',
  'ACT-TAP_ONLY-0001',
  'ACT-CAUSE_EFFECT-0001',
];

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

String _short(String id) =>
    id.substring(4, id.length - 5).toLowerCase().replaceAll('-', '_');

ProviderContainer _container() => ProviderContainer(
  overrides: [
    contentReaderProvider.overrideWithValue(
      (path) async => File('$contentAssetRoot$path').readAsStringSync(),
    ),
  ],
);

void main() {
  setUpAll(loadTestFonts);

  group('C3 behaviour', () {
    test('every C3 demo is offered in the child app, still a draft', () async {
      final container = _container();
      addTearDown(container.dispose);
      for (final id in [..._playable, ..._path]) {
        final a = await container.read(activityProvider(id).future);
        expect(a.config.reviewStatus, ReviewStatus.draft, reason: id);
        expect(demoActivityIds, contains(id), reason: id);
      }
    });

    test('gap drafts are kept away from children (D29, pending D6)', () {
      expect(gapEngineDraftsInChildApp, isFalse);
      final container = _container();
      addTearDown(container.dispose);
      final registry = container.read(engineRegistryProvider);
      Object? json(String path) =>
          jsonDecode(File('$contentAssetRoot$path').readAsStringSync());
      for (final id in _gap) {
        final config = ActivityConfig.fromJson(
          json('shared/activities/$id.json'),
        );
        final content = ContentSet.fromJson(
          json(
            'shared/content-sets/${config.contentRef.contentSetId.value}.json',
          ),
        );
        expect(
          () => registry.resolve(config, content),
          throwsA(isA<UnsupportedActivityException>()),
          reason: id,
        );
      }
    });

    for (final id in [..._playable, ..._path]) {
      for (final lang in ['ar', 'en']) {
        testWidgets('$id opens on a phone without layout problems ($lang)', (
          tester,
        ) async {
          setDevice(tester, _device('phone_small'), Orientation.landscape);
          await pumpPlayer(tester, Locale(lang), activityId: id);
          expect(tester.takeException(), isNull);
          expect(layoutProblems(tester), isEmpty, reason: id);
        });
      }
    }
  });

  group('C3 goldens', () {
    for (final id in [..._playable, ..._path]) {
      final devices = _path.contains(id) ? ['iphone', 'ipad11'] : ['iphone'];
      for (final device in devices) {
        for (final lang in ['ar', 'en']) {
          testWidgets('$id start ($device, $lang)', (tester) async {
            setDevice(tester, _device(device), Orientation.landscape);
            await pumpPlayer(tester, Locale(lang), activityId: id);
            await precacheAll(tester);
            await tester.pump(const Duration(milliseconds: 600));
            expect(tester.takeException(), isNull);
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/c3_${_short(id)}_${device}_$lang.png'),
            );
          });
        }
      }
    }
  });
}
