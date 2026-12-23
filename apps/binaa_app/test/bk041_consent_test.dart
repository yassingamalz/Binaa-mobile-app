// BK-041: consent per child at the first guardian sign-in (A05), view and
// withdraw in A06; a child without consent cannot open child mode
// (FR-ID-09, NFR-PRIV-01). FICTIONAL accounts.
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/auth/session.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

final _tablet = testDevices.firstWhere((d) => d.id == 'ipad11');
final _phone = testDevices.firstWhere((d) => d.id == 'phone_small');

void main() {
  // Real fonts: the phone layouts need their widths.
  setUpAll(loadTestFonts);

  testWidgets('first guardian sign-in asks consent for the child without it; '
      'the placeholder text is marked as such', (tester) async {
    setDevice(tester, _tablet, Orientation.portrait);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    expect(find.byKey(const Key('consentScreen')), findsOneWidget);
    expect(find.text('Draft – needs legal review'), findsOneWidget);
    // Only the child without consent is asked.
    expect(find.byKey(const Key('consentCard_c-demo-0002')), findsOneWidget);
    expect(find.byKey(const Key('consentCard_c-demo-0001')), findsNothing);
    expect(find.text('Text version: 2027-01-placeholder'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('consentAgree_c-demo-0002')));
    expect(find.byKey(const Key('consentGiven_c-demo-0002')), findsOneWidget);
    expect(h.repository.consentLog, [
      (childRef: 'c-demo-0002', given: true, version: '2027-01-placeholder'),
    ]);
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    expect(find.byKey(const Key('pickerScreen')), findsOneWidget);
  });

  testWidgets('a child without consent cannot be opened in child mode', (
    tester,
  ) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    // "Not now"
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await settle(tester);
    expect(find.text('Needs your consent'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('child_c-demo-0002')));
    expect(find.byKey(const Key('consentScreen')), findsOneWidget);
    expect(h.container.read(sessionProvider).activeChild, isNull);

    // The session refuses it too, and so does the route guard.
    final controller = h.container.read(sessionProvider.notifier);
    expect(
      await controller.startChildMode(
        const LinkedChild(childRef: 'c-demo-0002', displayName: 'يوسف'),
        ChildModeOwner.guardian,
      ),
      isFalse,
    );
    h.container.read(routerProvider).go('/child/c-demo-0002/home');
    await settle(tester);
    expect(find.byKey(const Key('childHomeScreen')), findsNothing);
  });

  testWidgets('a child with consent opens child mode', (tester) async {
    setDevice(tester, _tablet, Orientation.landscape);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    await tapVisible(tester, find.byKey(const Key('consentDone')));
    await tester.tap(find.byKey(const Key('pickerCard_skillBuilding')));
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('child_c-demo-0001')));
    // Sara is a girl: nobody asks (D66, BK-147).
    await settleChildMode(
      tester,
      until: find.byKey(const Key('childHomeScreen')),
    );
    expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    expect(location(tester), '/child/c-demo-0001/home');
    expect(
      h.container.read(sessionProvider).activeChild?.childRef,
      'c-demo-0001',
    );
  });

  testWidgets('A06 shows consent per child and withdraws it', (tester) async {
    setDevice(tester, _tablet, Orientation.portrait);
    final h = await pumpIdentityApp(tester);
    await signInAs(tester, 'guardian@example.test');
    h.container.read(routerProvider).go('/settings');
    await settle(tester);
    expect(find.byKey(const Key('settingsScreen')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('withdrawConsent_c-demo-0001')),
      200,
    );
    expect(find.byKey(const Key('consentStatus_c-demo-0001')), findsOneWidget);
    expect(find.text('Consent given'), findsOneWidget);
    expect(find.text('No consent'), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const Key('withdrawConsent_c-demo-0001')),
    );
    expect(find.byKey(const Key('withdrawConsentDialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('withdrawConsentConfirm')));
    await settle(tester);
    expect(find.text('Consent given'), findsNothing);
    expect(h.repository.consentLog.last.given, isFalse);
    expect(
      h.container
          .read(sessionProvider)
          .account!
          .guardianChildren
          .every((c) => c.consentGiven != true),
      isTrue,
    );
  });

  group('no real consent to a draft (UX U18)', () {
    test('open only for a signed-off text that this build shows', () {
      bool open(BinaaFlavor flavor, String version, String shown) =>
          ConsentText(
            id: 'x',
            version: version,
          ).isOpenIn(flavor, shownVersion: shown);
      for (final v in ['', '2027-01-placeholder', '2027-01-draft-1']) {
        expect(open(BinaaFlavor.prod, v, v), isFalse, reason: v);
        expect(open(BinaaFlavor.dev, v, 'other'), isTrue, reason: v);
        expect(open(BinaaFlavor.staging, v, 'other'), isTrue, reason: v);
      }
      expect(open(BinaaFlavor.prod, '2027-01-v1', '2027-01-v1'), isTrue);
      // A signed-off text on the server, but this build still shows
      // another one.
      expect(open(BinaaFlavor.prod, '2027-01-v1', '2027-01-draft-1'), isFalse);
    });

    for (final code in ['ar', 'en']) {
      testWidgets('prod: a calm "not open yet" with a way back, nothing '
          'recorded ($code)', (tester) async {
        setDevice(tester, _phone, Orientation.portrait);
        final h = await pumpIdentityApp(
          tester,
          locale: Locale(code),
          flavor: BinaaFlavor.prod,
        );
        await signInAs(tester, 'guardian@example.test');
        expect(find.byKey(const Key('consentNotOpen')), findsOneWidget);
        expect(find.byKey(const Key('consentPlaceholderNotice')), findsNothing);
        expect(find.byKey(const Key('consentCard_c-demo-0002')), findsNothing);
        expect(find.byKey(const Key('consentAgree_c-demo-0002')), findsNothing);
        expect(find.textContaining('placeholder'), findsNothing);
        await tapVisible(tester, find.byKey(const Key('consentDone')));
        expect(find.byKey(const Key('pickerScreen')), findsOneWidget);

        // A06 cannot give it either; withdrawing still works.
        h.container.read(routerProvider).go('/settings');
        await settle(tester);
        await tapVisible(
          tester,
          find.byKey(const Key('giveConsent_c-demo-0002')),
        );
        expect(
          find.text(lookupAppLocalizations(Locale(code)).consentNotOpen),
          findsOneWidget,
        );
        expect(h.repository.consentLog, isEmpty);
        await h.container
            .read(sessionProvider.notifier)
            .recordConsent(
              h.container
                  .read(sessionProvider)
                  .account!
                  .guardianChildren
                  .firstWhere((c) => c.consentGiven == true),
              given: false,
            );
        expect(h.repository.consentLog.single.given, isFalse);
      });
    }

    testWidgets('the text is shown as short points', (tester) async {
      setDevice(tester, _phone, Orientation.portrait);
      await pumpIdentityApp(tester);
      await signInAs(tester, 'guardian@example.test');
      for (final title in [
        'What we keep',
        'Who sees it',
        'What we never record',
        'How to withdraw',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
    });
  });
}
