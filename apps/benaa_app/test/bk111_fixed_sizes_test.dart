// BK-111 (D61, user choice C of 2026-12-08): text, buttons and logo keep
// the same size on every phone; tablets get one larger set; pictures and
// spaces still follow the screen.
import 'package:benaa_app/src/app.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_fonts.dart';

/// Phones of different widths, all tall enough for the reference sizes.
const List<TestDevice> _phones = [
  TestDevice(
    'iphone',
    Size(393, 852),
    portraitInsets: EdgeInsets.only(top: 59, bottom: 34),
    landscapeInsets: EdgeInsets.only(left: 59, right: 59, bottom: 21),
  ),
  TestDevice(
    'pixel',
    Size(412, 915),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 16),
    landscapeInsets: EdgeInsets.only(left: 24, right: 24),
  ),
  TestDevice(
    'iphone_pro_max',
    Size(440, 956),
    portraitInsets: EdgeInsets.only(top: 62, bottom: 34),
    landscapeInsets: EdgeInsets.only(left: 62, right: 62, bottom: 21),
  ),
];

final TestDevice _ipad = testDevices.firstWhere((d) => d.id == 'ipad11');

double _fontSize(WidgetTester tester, String key) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(RichText)),
  );
  return paragraph.text.style?.fontSize ??
      (paragraph.text as TextSpan).children!.first.style!.fontSize!;
}

typedef _Sizes = Map<String, double>;

Future<_Sizes> _measure(WidgetTester tester, TestDevice device) async {
  setDevice(tester, device, Orientation.portrait);
  final sizes = <String, double>{};
  await pumpBenaaApp(tester, const Locale('ar'));
  sizes['logo'] = tester.getSize(find.byKey(const Key('benaaLogo'))).height;
  sizes['startButton'] = tester
      .getSize(find.byKey(const Key('getStartedButton')))
      .height;
  sizes['welcomeTitle'] = _fontSize(tester, 'welcomeTitle');
  await pumpBenaaApp(
    tester,
    const Locale('ar'),
    startScreen: BenaaStartScreen.picker,
  );
  sizes['pickerTitle'] = _fontSize(tester, 'pickerTitle');
  await pumpBenaaApp(
    tester,
    const Locale('ar'),
    startScreen: BenaaStartScreen.rotatePhone,
  );
  sizes['rotateMessage'] = _fontSize(tester, 'rotatePhoneMessage');
  sizes['rotateBack'] = tester
      .getSize(find.byKey(const Key('rotatePhoneBackButton')))
      .height;
  return sizes;
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('the same sizes on phones of different widths', (tester) async {
    final all = [for (final d in _phones) await _measure(tester, d)];
    for (final key in all.first.keys) {
      for (var i = 1; i < all.length; i++) {
        expect(
          all[i][key],
          closeTo(all.first[key]!, 0.5),
          reason: '$key on ${_phones[i].id}',
        );
      }
    }
  });

  testWidgets('tablets: one larger set', (tester) async {
    final phone = await _measure(tester, _phones.first);
    final tablet = await _measure(tester, _ipad);
    for (final key in ['logo', 'pickerTitle', 'rotateMessage']) {
      expect(tablet[key]!, greaterThan(phone[key]! * 1.3), reason: key);
      expect(tablet[key]!, lessThan(phone[key]! * 1.7), reason: key);
    }
  });

  testWidgets('a phone narrower than the reference: titles on one line', (
    tester,
  ) async {
    final small = testDevices.firstWhere((d) => d.id == 'phone_small');
    setDevice(tester, small, Orientation.portrait);
    for (final lang in ['ar', 'en']) {
      await pumpBenaaApp(
        tester,
        Locale(lang),
        startScreen: BenaaStartScreen.picker,
      );
      final title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('pickerTitle')),
          matching: find.byType(RichText),
        ),
      );
      // One line: less than two font sizes high.
      expect(
        title.size.height,
        lessThan(2 * _fontSize(tester, 'pickerTitle')),
        reason: 'picker title ($lang)',
      );
    }
  });
}
