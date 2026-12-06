import 'package:benaa_app/src/app.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Pumps the app in [locale] on [startScreen] (in [themeMode]) and waits
/// until every image (logo, illustrations) has been decoded, so goldens
/// show the real assets.
Future<void> pumpBenaaApp(
  WidgetTester tester,
  Locale locale, {
  BenaaStartScreen startScreen = BenaaStartScreen.welcome,
  BenaaThemeMode themeMode = BenaaThemeMode.standard,
}) async {
  await tester.pumpWidget(
    BenaaApp(
      initialLocale: locale,
      startScreen: startScreen,
      themeMode: themeMode,
    ),
  );
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await tester.pumpAndSettle();
}
