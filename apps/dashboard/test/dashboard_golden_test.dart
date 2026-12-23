// Golden screenshots of the dashboard (BK-045..048, CLAUDE.md section 6):
// sign-in, W01, W02, W03 (Nour), W04 (Nour), W05 (for Nour), W07 (Nour),
// W08, W09 (Nour), W10, W11, the activity builder (BK-092) and the tabs of
// W12 (BK-030) x Arabic (RTL) and English (LTR) x web wide and tablet
// landscape = 76, BK-144 included.
// Files in test/goldens/. Linux CI is the reference: the PNGs are made by
// the "Update goldens" workflow, never on Windows. Regenerate with:
//   flutter test --update-goldens test/dashboard_golden_test.dart
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';
import 'helpers/test_fonts.dart';

class _Screen {
  const _Screen(
    this.id,
    this.account,
    this.location, {
    this.readsFiles = false,
    this.taps = const [],
  });
  final String id;
  final String? account;
  final String? location;

  /// The screen reads the bundled content with real file IO first.
  final bool readsFiles;

  /// Keys tapped one after another before the screenshot.
  final List<String> taps;
}

const _screens = [
  _Screen('sign_in', null, null),
  _Screen('w02_children', DemoAccounts.specialist, '/children'),
  _Screen(
    'w03_profile',
    DemoAccounts.specialist,
    '/children/${DemoDashboardBackend.childNour}',
  ),
  _Screen('w08_users', DemoAccounts.admin, '/admin/users'),
  _Screen(
    'w09_children_admin',
    DemoAccounts.admin,
    '/admin/children/${DemoDashboardBackend.childNour}',
  ),
  _Screen('w11_settings', DemoAccounts.lead, '/settings'),
  // Wave B1 (BK-062, BK-068, BK-069, BK-073).
  _Screen('w01_home', DemoAccounts.specialist, '/home'),
  _Screen(
    'w04_plan',
    DemoAccounts.specialist,
    '/children/${DemoDashboardBackend.childNour}/plan',
  ),
  _Screen(
    'w05_library',
    DemoAccounts.specialist,
    '/library?child=${DemoDashboardBackend.childNour}',
  ),
  _Screen('w10_content', DemoAccounts.specialist, '/content'),
  // Wave B4 (BK-072).
  _Screen(
    'w07_results',
    DemoAccounts.specialist,
    '/children/${DemoDashboardBackend.childNour}/results',
  ),
  // Wave C2 (BK-092).
  _Screen(
    'w10_builder',
    DemoAccounts.specialist,
    '/content/builder',
    readsFiles: true,
  ),
  // Contact with families (BK-030, D81).
  _Screen(
    'w12_messages',
    DemoAccounts.specialist,
    '/contact?child=${DemoDashboardBackend.childNour}',
  ),
  // An administrator, before and after giving the reason (BK-144, D83).
  _Screen('w12_admin_list', DemoAccounts.admin, '/contact'),
  _Screen(
    'w12_admin_messages',
    DemoAccounts.admin,
    '/contact?child=${DemoDashboardBackend.childNour}',
    taps: ['purpose_specialist_absence', 'purposeOpen'],
  ),
  _Screen('w12_announcements', DemoAccounts.admin, '/contact/announcements'),
  _Screen('w12_appointments', DemoAccounts.lead, '/contact/appointments'),
  _Screen('w12_documents', DemoAccounts.admin, '/contact/documents'),
  _Screen('w12_forms', DemoAccounts.admin, '/contact/forms'),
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
          if (screen.readsFiles) {
            for (var i = 0; i < 20; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pump(const Duration(milliseconds: 100));
            }
          }
          for (final key in screen.taps) {
            await tester.ensureVisible(find.byKey(Key(key)));
            await tester.tap(find.byKey(Key(key)));
            await tester.pumpAndSettle();
          }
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
