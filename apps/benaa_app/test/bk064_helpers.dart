// Helpers of the BK-064 tests (skill world with its assigned activities).
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/child/skill_world.dart';
import 'package:benaa_app/src/play/activity_catalog.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';

/// Reads the bundled content from the files, without the asset bundle
/// (provider tests outside a widget tree).
final fileContentReader = contentReaderProvider.overrideWithValue(
  (path) async => File('$contentAssetRoot$path').readAsStringSync(),
);

/// Pumps the app on the skills world C02 in [locale], taps the tile of
/// [world] and waits until its activities and pictures are loaded.
Future<void> openWorld(
  WidgetTester tester,
  Locale locale,
  SkillWorld world, {
  BenaaThemeMode themeMode = BenaaThemeMode.standard,
}) async {
  // Futures cached by an earlier test never complete in this one.
  rootBundle.clear();
  await pumpBenaaApp(
    tester,
    locale,
    startScreen: BenaaStartScreen.skillsWorld,
    themeMode: themeMode,
  );
  await tester.tap(find.byKey(Key('world_${world.name}')));
  await settle(tester);
  // The activities come from the asset bundle (real I/O).
  for (var i = 0; i < 50; i++) {
    final loading = find.byKey(const Key('worldActivitiesLoading'));
    if (loading.evaluate().isEmpty) break;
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

/// The router of the pumped app.
GoRouter appRouter(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

/// True when the rail item [name] is selected (needs semantics on).
bool railSelected(WidgetTester tester, String name) {
  final semantics = tester.getSemantics(find.byKey(Key('nav_$name')));
  return semantics.flagsCollection.isSelected == Tristate.isTrue;
}
