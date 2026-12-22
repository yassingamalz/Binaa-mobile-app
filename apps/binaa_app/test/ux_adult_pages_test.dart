// UX U20 and U13: the adult pages share the look of the welcome screen
// (top wave, square back button, small logo, one picture), use the width of
// tablets and follow the text size of the phone up to 200 %. FICTIONAL
// accounts.
import 'dart:math' as math;

import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/child/adult_gate_dialog.dart';
import 'package:binaa_app/src/common/binaa_logo.dart';
import 'package:binaa_app/src/common/portrait_backdrop.dart';
import 'package:binaa_app/src/features/common/adult_widgets.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);
final TestDevice _phone = _device('phone_small');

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

  group('text size of the phone (UX U13)', () {
    void setTextScale(WidgetTester tester, double scale) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    double scaleAt(WidgetTester tester, Finder finder) =>
        MediaQuery.textScalerOf(tester.element(finder.first)).scale(1);

    testWidgets('adult pages and dialogs follow it to 200 %; welcome, '
        'and picker stay at 115 %', (tester) async {
      setTextScale(tester, 3);
      setDevice(tester, _phone, Orientation.portrait);
      final h = await pumpIdentityApp(tester);
      expect(scaleAt(tester, find.byType(WholeWordsText)), 2);
      await signInAs(tester, 'both@example.test');
      h.container.read(routerProvider).go('/picker');
      await settle(tester);
      expect(scaleAt(tester, find.byKey(const Key('pickerTitle'))), 1.15);
      h.container.read(routerProvider).go('/settings');
      await settle(tester);
      await tapVisible(tester, find.byKey(const Key('signOutButton')));
      expect(scaleAt(tester, find.byKey(const Key('signOutCancel'))), 2);
      await tapVisible(tester, find.byKey(const Key('signOutConfirm')));
      expect(scaleAt(tester, find.byKey(const Key('getStartedButton'))), 1.15);
    });

    testWidgets('the child area and the gate over it stay at 115 %', (
      tester,
    ) async {
      setTextScale(tester, 3);
      setDevice(tester, _phone, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        const Locale('en'),
        startScreen: BinaaStartScreen.childHome,
      );
      expect(scaleAt(tester, find.byKey(const Key('childNavRail'))), 1.15);
      final context = tester.element(find.byKey(const Key('childNavRail')));
      showAdultGate(context);
      await settle(tester);
      expect(scaleAt(tester, find.byKey(const Key('keypad_1'))), 1.15);
    });

    testWidgets('a smaller text size is followed too; tablets read a '
        'little larger', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      setTextScale(tester, 0.9);
      await pumpIdentityApp(tester);
      expect(scaleAt(tester, find.byType(WholeWordsText)), 0.9);
      setTextScale(tester, 1);
      setDevice(tester, _device('ipad11'), Orientation.portrait);
      await settle(tester);
      expect(scaleAt(tester, find.byType(WholeWordsText)), 1.15);
    });

    // Every adult page at 200 % on a small phone: nothing overflows, is
    // cut or broken inside a word, from the top to the end of the page.
    for (final code in ['ar', 'en']) {
      Future<IdentityHarness> signedIn(
        WidgetTester tester,
        String email,
        String? location, {
        int unsent = 0,
      }) async {
        final h = IdentityHarness(
          deviceData: MemoryDeviceChildData(unsent: unsent),
        );
        h.repository.presetPin('u-specialist-1', '5937');
        await pumpIdentityApp(tester, locale: Locale(code), harness: h);
        await signInAs(tester, email);
        if (location != null) {
          h.container.read(routerProvider).go(location);
          await settle(tester);
        }
        return h;
      }

      Future<void> settings(WidgetTester tester, String button) async {
        await signedIn(tester, 'both@example.test', '/settings', unsent: 11);
        await tapVisible(tester, find.byKey(Key(button)));
      }

      Future<void> parent(WidgetTester tester, String location) =>
          pumpParent(tester, location: location, locale: Locale(code));

      final pages = <String, Future<void> Function(WidgetTester)>{
        'sign-in': (t) => pumpIdentityApp(t, locale: Locale(code)),
        'forgotten password': (t) async {
          await pumpIdentityApp(t, locale: Locale(code));
          await tapVisible(t, find.byKey(const Key('forgotPasswordLink')));
        },
        'invitation': (t) async {
          await pumpIdentityApp(t, locale: Locale(code));
          await tapVisible(t, find.byKey(const Key('invitationLink')));
        },
        'consent': (t) => signedIn(t, 'guardian@example.test', null),
        'children': (t) => signedIn(t, 'guardian@example.test', '/children'),
        'admin only': (t) => signedIn(t, 'admin@example.test', null),
        'settings': (t) => signedIn(t, 'both@example.test', '/settings'),
        'sign-out dialog': (t) => settings(t, 'signOutButton'),
        'PIN dialog': (t) => settings(t, 'settingsChangePin'),
        'withdraw dialog': (t) => settings(t, 'withdrawConsent_c-demo-0005'),
        'specialist PIN': (t) => signedIn(t, 'specialist@example.test', null),
        'specialist children': (t) async {
          await signedIn(t, 'specialist@example.test', null);
          for (final d in ['5', '9', '3', '7', 'ok']) {
            await tapVisible(t, find.byKey(Key('keypad_$d')));
          }
        },
        for (final location in [
          '/parent',
          '/parent/activities',
          '/parent/progress',
          '/parent/progress/export',
          '/parent/notes',
          '/parent/notifications',
          '/parent/child-settings',
        ])
          location: (t) => parent(t, location),
      };
      for (final MapEntry(key: name, value: open) in pages.entries) {
        testWidgets('200 % on a small phone: $name ($code)', (tester) async {
          setDevice(tester, _phone, Orientation.portrait);
          setTextScale(tester, 2);
          await open(tester);
          final adult = find.byWidgetPredicate(
            (w) => w is AdultPage || w is AlertDialog,
          );
          expect(adult, findsWidgets);
          expect(
            scaleAt(tester, find.descendant(of: adult.last, matching: _text)),
            2,
          );
          final scroll = find.descendant(
            of: adult.last,
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          );
          for (var i = 0; i < 40; i++) {
            expect(tester.takeException(), isNull);
            expect(
              layoutProblems(
                tester,
                dialog: tester.widget(adult.last) is AlertDialog
                    ? adult.last
                    : null,
              ),
              isEmpty,
            );
            expect(_brokenWords(tester), isEmpty);
            if (scroll.evaluate().isEmpty) break;
            final position = tester
                .state<ScrollableState>(scroll.first)
                .position;
            if (position.extentAfter < 1) break;
            position.jumpTo(
              math.min(position.pixels + 400, position.maxScrollExtent),
            );
            await settle(tester);
          }
        });
      }
    }
  });
}

final Finder _text = find.byType(RichText);

/// Words split over two lines (the line is too narrow for them); e-mail
/// addresses may split.
List<String> _brokenWords(WidgetTester tester) => [
  for (final element in _text.evaluate())
    if (element.renderObject case final RenderParagraph p when p.hasSize)
      for (final word in RegExp(r'[^\s-]+').allMatches(p.text.toPlainText()))
        if (!word[0]!.contains('@') &&
            {
                  for (final box in p.getBoxesForSelection(
                    TextSelection(
                      baseOffset: word.start,
                      extentOffset: word.end,
                    ),
                  ))
                    (box.bottom / 8).round(),
                }.length >
                1)
          word[0]!,
];
