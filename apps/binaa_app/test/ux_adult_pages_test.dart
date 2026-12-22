// UX U20 and U13: the adult pages share the look of the welcome screen
// (top wave, square back button, small logo, one picture), use the width of
// tablets and follow the text size of the phone up to 200 %. FICTIONAL
// accounts.
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/common/binaa_logo.dart';
import 'package:binaa_app/src/common/portrait_backdrop.dart';
import 'package:binaa_app/src/features/common/adult_widgets.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

void main() {
  setUpAll(loadTestFonts);

  group('the shared look (UX U20)', () {
    for (final code in ['ar', 'en']) {
      testWidgets('phone: still top wave, square back button on the start '
          'side, small logo, picture beside the title ($code)', (tester) async {
        setDevice(tester, _device('iphone'), Orientation.portrait);
        await pumpIdentityApp(tester, locale: Locale(code));
        final screen = tester.getRect(find.byKey(const Key('signInScreen')));
        final back = find.byKey(const Key('adultBackButton'));
        expect(tester.widget(back), isA<PortraitBackButton>());
        expect(tester.getSize(back).shortestSide, greaterThanOrEqualTo(48));
        final rtl = code == 'ar';
        expect(tester.getCenter(back).dx > screen.center.dx, rtl);
        final wave =
            tester
                    .widget<CustomPaint>(find.byKey(const Key('adultWave')))
                    .painter!
                as WelcomeWavesPainter;
        expect(wave.band, isFalse);
        expect(wave.mirror, !rtl);
        expect(tester.getSize(find.byType(BinaaLogo)).height, lessThan(60));
        final title = tester.getRect(find.byType(WholeWordsText));
        final picture = tester.getRect(find.byKey(const Key('adultPicture')));
        expect(picture.left > title.right, rtl);
      });
    }

    testWidgets('tablet in landscape: two columns; upright: one', (
      tester,
    ) async {
      final device = _device('ipad11');
      setDevice(tester, device, Orientation.landscape);
      final h = await pumpIdentityApp(tester);
      await signInAs(tester, 'both@example.test');
      h.container.read(routerProvider).go('/settings');
      await settle(tester);
      Rect display() => tester.getRect(find.text('Display and sound'));
      Rect account() => tester.getRect(find.text('Account'));
      expect(account().left, greaterThan(display().right));
      expect(account().top, closeTo(display().top, 1));
      setDevice(tester, device, Orientation.portrait);
      await settle(tester);
      expect(account().left, closeTo(display().left, 1));
      expect(account().top, greaterThan(display().bottom));
    });
  });
}
