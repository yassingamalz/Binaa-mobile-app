// Helpers of the wave-B2 child tests (C03, C04, C07–C09).
import 'dart:io';

import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/app/providers.dart';
import 'package:benaa_app/src/app/routing/app_router.dart';
import 'package:benaa_app/src/data/local_results.dart';
import 'package:benaa_app/src/demo/demo_child_profile.dart';
import 'package:benaa_app/src/features/child/child_data.dart';
import 'package:benaa_app/src/features/child/child_progress.dart';
import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/pump_app.dart';

/// The first three demo activities: today's list of the demo child.
const todayIds = [
  'ACT-ODD_SHAPE-0001',
  'ACT-MATCH_SHAPE-0001',
  'ACT-SORT_COLOR-0001',
];

/// The app on C01 of the demo child with the clock at [playedTodayNow]
/// and the stored results [stored].
Future<void> pumpChildApp(
  WidgetTester tester, {
  List<ResultEvent> stored = const [],
  Locale locale = const Locale('ar'),
  String? location,
  BenaaThemeMode themeMode = BenaaThemeMode.standard,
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
      child: const BenaaRouterApp(),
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
