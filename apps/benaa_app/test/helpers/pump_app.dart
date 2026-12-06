import 'package:benaa_app/src/app.dart';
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

/// Pumps the app in [locale] on [startScreen] and waits until every image
/// has loaded (logo) or failed (illustrations not delivered yet, which then
/// show their labelled placeholders).
Future<void> pumpBenaaApp(
  WidgetTester tester,
  Locale locale, {
  BenaaStartScreen startScreen = BenaaStartScreen.welcome,
}) async {
  await tester.pumpWidget(
    BenaaApp(initialLocale: locale, startScreen: startScreen),
  );
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element, onError: (_, _) {});
    }
  });
  await tester.pumpAndSettle();
}
