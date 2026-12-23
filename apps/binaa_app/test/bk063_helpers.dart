// Helpers of the wave-B2 child tests (C03, C04, C07–C09).
import 'dart:io';

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/common/voice_prompts.dart';
import 'package:binaa_app/src/data/local_results.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/child/child_progress.dart';
import 'package:binaa_app/src/play/activity_catalog.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/pump_app.dart';

/// The session of the demo child on the day of [playedTodayNow] (BK-127,
/// BK-131, BK-138 – BK-142), in the order of the screen.
const todayIds = [
  'ACT-COLORING-0003',
  'ACT-SOUND_WORD-0201',
  'ACT-REPEAT_SEQUENCE-0002',
  'ACT-SORT_ELECTRIC-0201',
  'ACT-EMOTION_FACE-0004',
];

/// The app on C01 of the demo child with the clock at [playedTodayNow]
/// and the stored results [stored].
Future<void> pumpChildApp(
  WidgetTester tester, {
  List<ResultEvent> stored = const [],
  Locale locale = const Locale('ar'),
  String? location,
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  VoicePrompts? voice,
}) async {
  rootBundle.clear();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialLocaleProvider.overrideWithValue(locale),
        initialComfortSettingsProvider.overrideWithValue(
          ComfortSettings.forMode(themeMode),
        ),
        currentChildProvider.overrideWithValue(demoChildProfile),
        if (voice != null) voicePromptsProvider.overrideWithValue(voice),
        initialLocationProvider.overrideWithValue(
          location ??
              AppRoute.childHome.location(childRef: demoChildProfile.childRef),
        ),
        clockProvider.overrideWithValue(() => playedTodayNow),
        storedResultsReaderProvider.overrideWithValue(
          (childRef, since) async => [
            for (final e in stored)
              if (e.childRef == childRef) e,
          ],
        ),
        contentReaderProvider.overrideWithValue(
          (path) async => File('$contentAssetRoot$path').readAsStringSync(),
        ),
        // No database in widget tests: progress kept in memory.
        childProgressStoreProvider.overrideWithValue(ChildProgressStore(null)),
      ],
      child: const BinaaRouterApp(),
    ),
  );
  await loadChild(tester);
}

Future<void> loadChild(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}
