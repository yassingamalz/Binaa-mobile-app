// Golden screenshots of wave C1 (BK-088, BK-091; CLAUDE.md section 6): the
// printable child report (from W07), the admin usage report, the audit log
// viewer and data retention and export x Arabic (RTL) and English (LTR) x
// web wide and tablet landscape = 16.
// Files in test/goldens/. Linux CI is the reference: the PNGs are made by
// the "Update goldens" workflow, never on Windows. Regenerate with:
//   flutter test --update-goldens test/c1_reports_golden_test.dart
import 'package:benaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';
import 'helpers/test_fonts.dart';

class _Screen {
  const _Screen(this.id, this.account, this.location);
  final String id;
  final String? account;
  final String? location;
}

const _screens = [
  _Screen(
    'w07_report',
    DemoAccounts.specialist,
    '/children/${DemoDashboardBackend.childNour}/report',
  ),
  _Screen('w08_reports_usage', DemoAccounts.admin, '/admin/reports'),
  _Screen('w08_reports_audit', DemoAccounts.admin, '/admin/reports/audit'),
  _Screen('w08_reports_data', DemoAccounts.admin, '/admin/reports/data'),
];

const _sizes = {'web': webWide, 'tablet': tabletLandscape};

void main() {
  setUpAll(loadTestFonts);

  for (final screen in _screens) {
    for (final languageCode in ['ar', 'en']) {
      for (final size in _sizes.entries) {
        final name = 'dashboard_${screen.id}_${languageCode}_${size.key}';
        testWidgets(name, (tester) async {
          await pumpDashboard(
            tester,
            signInAs: screen.account,
            location: screen.location,
            locale: Locale(languageCode),
            size: size.value,
          );
          await tester.runAsync(() async {
            for (final element in find.byType(Image).evaluate()) {
              final image = element.widget as Image;
              await precacheImage(image.image, element, onError: (_, _) {});
            }
          });
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
  }
}
