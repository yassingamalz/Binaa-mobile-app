// BK-136 (D82): W07 with the ready answers of the parent, FICTIONAL data.
//   flutter test --update-goldens test/bk136_said_golden_test.dart
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);
  for (final code in ['ar', 'en']) {
    for (final (size, value) in [
      ('web', webWide),
      ('tablet', tabletLandscape),
    ]) {
      testWidgets('BK-136 parent said $code $size', (tester) async {
        await pumpDashboard(
          tester,
          signInAs: DemoAccounts.specialist,
          location: '/children/${DemoDashboardBackend.childNour}/results',
          locale: Locale(code),
          size: value,
        );
        final said = find.byKey(const Key('parentSaid_asg-nour-1'));
        await tester.scrollUntilVisible(
          said,
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        await tester.ensureVisible(said);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/BK-136_w07_said_${code}_$size.png'),
        );
      });
    }
  }
}
