// BK-149, C83 and C95: a child who cannot read tells the games of one
// world apart by the picture of the card; their names differ too. C100: a
// list of cards fades where more of it follows.
import 'dart:convert';
import 'dart:io';

import 'package:binaa_app/src/child/skill_world.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/common/fading_edges.dart';
import 'package:binaa_app/src/child/path_card_picture.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_player.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

void main() {
  setUpAll(loadTestFonts);

  for (final (code, device) in [
    ('ar', 'phone_small'),
    ('en', 'phone_small'),
    ('ar', 'ipad11'),
  ]) {
    final name = 'BK-149_feelings_${code}_${device}_landscape';
    testWidgets(name, (tester) async {
      setDevice(tester, _device(device), Orientation.landscape);
      await openWorld(
        tester,
        Locale(code),
        SkillWorld.feelings,
        assigned: const [
          'ACT-EMOTION_FACE-0001',
          'ACT-EMOTION_FACE-0002',
          'ACT-EMOTION_FACE-0003',
          'ACT-EMOTION_FACE-0004',
          'ACT-SOCIAL_CHOICE-0001',
        ],
      );
      await precacheAll(tester);
      expect(find.byType(FadingEdges), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }

  test('cards of one world and engine', () async {
    final container = ProviderContainer(overrides: [fileContentReader]);
    addTearDown(container.dispose);
    final registry = container.read(engineRegistryProvider);
    final ids = [
      for (final f in Directory('../../content/shared/activities').listSync())
        f.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort();
    final seen = <String, List<String>>{};
    for (final id in ids) {
      final engine = (jsonDecode(
        File('../../content/shared/activities/$id.json').readAsStringSync(),
      ) as Map)['engineId'];
      // The gap drafts are not in the child app (D29).
      if (!registry.engineIds.any((e) => '$e' == engine)) continue;
      final a = await container.read(activityProvider(id).future);
      if (PathCardPicture.handles(a)) continue;
      final key = [
        a.config.domain,
        for (final i in activityPreviewItems(a)) i.itemId,
      ].join(' ');
      seen.putIfAbsent(key, () => []).add(id);
    }
    final same = {
      for (final e in seen.entries)
        if (e.value.length > 1) e.key: e.value,
    };
    expect(same, isEmpty);
  });

  test('no two games have the same name', () {
    for (final lang in ['ar', 'en']) {
      final names = <String, String>{};
      for (final f in Directory('../../content/$lang/activities').listSync()) {
        final id = f.uri.pathSegments.last;
        final title = jsonEncode(
          (jsonDecode((f as File).readAsStringSync()) as Map)['title'],
        );
        expect(names, isNot(contains(title)), reason: '$lang $id');
        names[title] = id;
      }
    }
  });
}
