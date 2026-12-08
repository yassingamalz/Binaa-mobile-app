// BK-106: the system bars (status and navigation) are hidden on every
// screen, not only on the splash and in child mode, and are hidden again
// when the app comes back to the foreground or after a swipe showed them.
import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/common/full_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

final TestDevice _iphone = testDevices.firstWhere((d) => d.id == 'iphone');

void main() {
  setUpAll(loadTestFonts);

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  List<Object?> uiModes() => [
    for (final c in calls)
      if (c.method == 'SystemChrome.setEnabledSystemUIMode') c.arguments,
  ];

  for (final start in [
    BenaaStartScreen.welcome,
    BenaaStartScreen.picker,
    BenaaStartScreen.childHome,
  ]) {
    testWidgets('${start.name}: system bars hidden', (tester) async {
      // Child mode is landscape (D53), the entry screens portrait.
      setDevice(
        tester,
        _iphone,
        start == BenaaStartScreen.childHome
            ? Orientation.landscape
            : Orientation.portrait,
      );
      await pumpBenaaApp(tester, const Locale('ar'), startScreen: start);
      expect(uiModes(), contains('SystemUiMode.immersiveSticky'));
      expect(uiModes(), isNot(contains('SystemUiMode.edgeToEdge')));
    });
  }

  testWidgets('hidden again when the app comes back', (tester) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(
      tester,
      const Locale('ar'),
      startScreen: BenaaStartScreen.welcome,
    );
    calls.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(uiModes(), ['SystemUiMode.immersiveSticky']);
  });

  testWidgets('hidden again a moment after a swipe showed the bars', (
    tester,
  ) async {
    setDevice(tester, _iphone, Orientation.portrait);
    await pumpBenaaApp(
      tester,
      const Locale('ar'),
      startScreen: BenaaStartScreen.welcome,
    );
    calls.clear();
    // The engine reports that the bars became visible.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.platform.name,
      SystemChannels.platform.codec.encodeMethodCall(
        const MethodCall('SystemChrome.systemUIChange', [true]),
      ),
      (_) {},
    );
    expect(uiModes(), isEmpty);
    await tester.pump(BenaaFullScreen.rehideDelay);
    expect(uiModes(), ['SystemUiMode.immersiveSticky']);
  });
}
