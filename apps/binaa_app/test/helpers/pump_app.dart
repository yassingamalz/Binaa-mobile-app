import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/world_activities.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'devices.dart';

/// Sets the test view to [device] in [orientation].
void setDevice(
  WidgetTester tester,
  TestDevice device,
  Orientation orientation,
) {
  final size = device.sizeFor(orientation);
  final insets = device.insetsFor(orientation);
  tester.view
    ..devicePixelRatio = goldenPixelRatio
    ..physicalSize = size * goldenPixelRatio
    ..padding = FakeViewPadding(
      left: insets.left * goldenPixelRatio,
      top: insets.top * goldenPixelRatio,
      right: insets.right * goldenPixelRatio,
      bottom: insets.bottom * goldenPixelRatio,
    )
    ..viewPadding = FakeViewPadding(
      left: insets.left * goldenPixelRatio,
      top: insets.top * goldenPixelRatio,
      right: insets.right * goldenPixelRatio,
      bottom: insets.bottom * goldenPixelRatio,
    );
  addTearDown(tester.view.reset);
}

/// Like `pumpAndSettle`, but also ends while the welcome screen (BK-103)
/// keeps its waves moving: pumps frames of 100 ms until nothing is
/// scheduled any more, for at most [limit].
Future<void> settle(
  WidgetTester tester, {
  Duration limit = const Duration(seconds: 4),
}) async {
  const step = Duration(milliseconds: 100);
  await tester.pump();
  var elapsed = Duration.zero;
  while (tester.binding.hasScheduledFrame && elapsed < limit) {
    await tester.pump(step);
    elapsed += step;
  }
}

/// Pumps the app in [locale] on [startScreen] (in [themeMode]) and waits
/// until every image (logo, illustrations) has been decoded, so goldens
/// show the real assets.
Future<void> pumpBinaaApp(
  WidgetTester tester,
  Locale locale, {
  BinaaStartScreen startScreen = BinaaStartScreen.welcome,
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  ChildGenderStore? childGenderStore,
}) async {
  // Content texts started in another test never finish loading in this one.
  rootBundle.clear();
  await tester.pumpWidget(
    BinaaApp(
      initialLocale: locale,
      startScreen: startScreen,
      themeMode: themeMode,
      childGenderStore: childGenderStore,
    ),
  );
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  if (startScreen == BinaaStartScreen.childHome ||
      startScreen == BinaaStartScreen.skillsWorld) {
    await waitForWorlds(tester);
  }
  await settle(tester);
}

/// Waits until the app has read which worlds have games (U14), then for
/// the pictures of their tiles.
Future<void> waitForWorlds(WidgetTester tester) async {
  final rail = find.byKey(const Key('childNavRail'));
  if (rail.evaluate().isEmpty) return;
  final container = ProviderScope.containerOf(tester.element(rail));
  for (var i = 0; i < 200; i++) {
    if (container.read(worldsWithGamesProvider).hasValue) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pump();
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
}

/// Opens the coming-soon page (rail item [from] highlighted) and waits for its images.
Future<void> pumpComingSoon(
  WidgetTester tester,
  Locale locale, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  String from = 'progress',
}) async {
  await pumpBinaaApp(
    tester,
    locale,
    startScreen: BinaaStartScreen.childHome,
    themeMode: themeMode,
  );
  // The rail items now open their own pages (BK-067): the page is opened
  // by its route, with the rail item [from] highlighted.
  GoRouter.of(tester.element(find.byKey(const Key('childNavRail')))).go(
    Uri(
      path: AppRoute.comingSoon.location(childRef: demoChildProfile.childRef),
      queryParameters: {comingSoonFromParameter: from},
    ).toString(),
  );
  await settle(tester);
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}

/// Pumps the app on the splash (A01, BK-102), waits for the scene image and
/// advances the animation to [elapsed] after the first frame (the splash
/// loops its waves, so `pumpAndSettle` would not return before it ends).
Future<void> pumpSplash(
  WidgetTester tester,
  Locale locale, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  Duration elapsed = Duration.zero,
}) async {
  await tester.pumpWidget(
    BinaaApp(
      initialLocale: locale,
      startScreen: BinaaStartScreen.splash,
      themeMode: themeMode,
    ),
  );
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  // The first pump starts the clock of the splash animations.
  await tester.pump();
  if (elapsed > Duration.zero) await tester.pump(elapsed);
}

/// Opens the portrait coming-soon page (BK-103) from the [area] card of
/// the picker A04 and waits for its images.
Future<void> pumpPortraitComingSoon(
  WidgetTester tester,
  Locale locale, {
  BinaaThemeMode themeMode = BinaaThemeMode.standard,
  // The parent card opens P01 since BK-075; the specialist card of the
  // demo build still opens this page.
  String area = 'specialist',
}) async {
  await pumpBinaaApp(
    tester,
    locale,
    startScreen: BinaaStartScreen.picker,
    themeMode: themeMode,
  );
  await showPickerCard(tester, area);
  await tester.tap(find.byKey(Key('pickerCard_$area')));
  await settle(tester);
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await settle(tester);
}

/// From the welcome screen: "start now" → picker A04 (BK-103) → the
/// Skill Building card → «ولد / Boy» on the choice A-GENDER (BK-110)
/// (child mode, C01 when the module is on).
Future<void> startSkillBuilding(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('getStartedButton')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('getStartedButton')));
  await settle(tester);
  await showPickerCard(tester, 'skillBuilding');
  await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
  await chooseChild(tester);
}

/// On the choice A-GENDER (BK-110): waits for the cards, then taps
/// [gender] ('boy' or 'girl'). Does nothing when the choice did not open
/// (Skill Building module off: the picker shows «Coming soon»).
Future<void> chooseChild(WidgetTester tester, {String gender = 'boy'}) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  if (find.byKey(const Key('choiceScreen')).evaluate().isEmpty) return;
  await settle(tester);
  await tester.tap(find.byKey(Key('choiceCard_$gender')));
}

/// Swipes the pages of cards of the picker A04 (BK-103, two cards per
/// page) until the page with the [area] card is shown (a tap on it then
/// opens its area). In tablet landscape all cards are in view: nothing to
/// do.
Future<void> showPickerCard(WidgetTester tester, String area) async {
  final card = find.byKey(Key('pickerCard_$area'), skipOffstage: false);
  final carousel = find.byKey(const Key('pickerCarousel'));
  if (carousel.evaluate().isEmpty) return;
  for (var i = 0; i < 6; i++) {
    final view = tester.getRect(carousel);
    final x = card.evaluate().isEmpty
        ? double.infinity
        : tester.getCenter(card).dx;
    if (x > view.left && x < view.right) return;
    // A page on the right comes into view when the row moves left. A page
    // not built yet is further on in the reading direction.
    final rtl =
        Directionality.of(tester.element(carousel)) == TextDirection.rtl;
    final right = x.isFinite ? x > view.right : !rtl;
    final page = view.width;
    await tester.drag(carousel, Offset(right ? -page * 0.6 : page * 0.6, 0));
    await settle(tester);
  }
  throw StateError('card $area did not come into view');
}
