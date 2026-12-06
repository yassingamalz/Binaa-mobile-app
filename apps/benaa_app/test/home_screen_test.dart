import 'package:benaa_app/src/app.dart';
import 'package:benaa_app/src/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TextDirection _directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(HomeScreen)));

void main() {
  testWidgets('default locale is Arabic and the layout is RTL', (tester) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();

    expect(
      Localizations.localeOf(tester.element(find.byType(HomeScreen))),
      const Locale('ar'),
    );
    expect(_directionOf(tester), TextDirection.rtl);
    expect(find.text('بناء'), findsOneWidget);
    expect(find.text('تنمية المهارات'), findsOneWidget);
  });

  testWidgets('switching to English gives an LTR layout and back', (
    tester,
  ) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('languageEn')));
    await tester.pumpAndSettle();
    expect(_directionOf(tester), TextDirection.ltr);
    expect(find.text('Benaa'), findsOneWidget);
    expect(find.text('Skill Building'), findsOneWidget);

    await tester.tap(find.byKey(const Key('languageAr')));
    await tester.pumpAndSettle();
    expect(_directionOf(tester), TextDirection.rtl);
  });

  testWidgets('Skill Building tile shows a placeholder message', (
    tester,
  ) async {
    await tester.pumpWidget(const BenaaApp(initialLocale: Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('skillBuildingTile')));
    await tester.pump();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('interactive elements meet the 48 dp touch target', (
    tester,
  ) async {
    await tester.pumpWidget(const BenaaApp());
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
