// Golden specimen sheets of the design system (BK-019, CLAUDE.md section 6).
// Sheets: colours, typography, components, child_elements (standard mode)
// and colours, components, child_elements in low-stimulation and
// high-contrast mode; ar + en; ipad11 and phone_small, landscape (D8).
// Files in test/goldens/. Regenerate with: flutter test --update-goldens
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/specimens.dart';
import 'helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  final devices = testDevices
      .where((d) => d.id == 'ipad11' || d.id == 'phone_small')
      .toList();
  final worldIcons = readWorldIcons();

  for (final mode in BenaaThemeMode.values) {
    for (final sheet in Sheet.values) {
      if (mode != BenaaThemeMode.standard && sheet == Sheet.typography) {
        continue;
      }
      for (final languageCode in ['ar', 'en']) {
        for (final device in devices) {
          const orientation = Orientation.landscape;
          final name =
              'BK-019_${sheetId(sheet)}${modeId(mode)}_${languageCode}_'
              '${device.id}_${orientation.name}';
          testWidgets(name, (tester) async {
            setDevice(tester, device, orientation);
            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: BenaaTheme.forMode(mode),
                home: SpecimenPage(
                  sheet: sheet,
                  ar: languageCode == 'ar',
                  worldIcons: worldIcons,
                ),
              ),
            );
            await tester.runAsync(() async {
              for (final element in find.byType(Image).evaluate()) {
                final image = element.widget as Image;
                await precacheImage(image.image, element);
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

  group('tokens', () {
    test('every mode attaches its tokens to the theme', () {
      for (final mode in BenaaThemeMode.values) {
        final tokens = BenaaTheme.forMode(mode).extension<BenaaTokens>();
        expect(tokens?.mode, mode);
      }
    });

    test('text colours meet WCAG AA (high contrast: AAA)', () {
      for (final mode in BenaaThemeMode.values) {
        final t = BenaaTokens.forMode(mode);
        final min = mode == BenaaThemeMode.highContrast ? 7.0 : 4.5;
        final pairs = {
          'onPrimary/primary': (t.onPrimary, t.primary),
          'onPrimary/primaryDark': (t.onPrimary, t.primaryDark),
          'onPrimary/secondaryDeep': (t.onPrimary, t.secondaryDeep),
          'onTertiary/tertiary': (t.onTertiary, t.tertiary),
          'ink/surface': (t.ink, t.surface),
          'ink/surfaceCard': (t.ink, t.surfaceCard),
          'ink/surfaceTint': (t.ink, t.surfaceTint),
          'inkMuted/surface': (t.inkMuted, t.surface),
          'inkMuted/surfaceCard': (t.inkMuted, t.surfaceCard),
          'primaryDark/surface': (t.primaryDark, t.surface),
          'primaryDark/surfaceCard': (t.primaryDark, t.surfaceCard),
        };
        for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(min),
            reason: '$mode $name',
          );
        }
      }
    });

    test('UI components and marks reach 3:1', () {
      for (final mode in BenaaThemeMode.values) {
        final t = BenaaTokens.forMode(mode);
        final pairs = {
          'outlineStrong/surfaceCard': (t.outlineStrong, t.surfaceCard),
          'outlineStrong/surface': (t.outlineStrong, t.surface),
          'progress/progressTrack': (t.progress, t.progressTrack),
          'success/surfaceCard': (t.success, t.surfaceCard),
          'focus/surfaceCard': (t.focus, t.surfaceCard),
        };
        for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(3.0),
            reason: '$mode $name',
          );
        }
      }
    });

    test('white icons on world accents reach 3:1 in every mode', () {
      for (final mode in BenaaThemeMode.values) {
        final t = BenaaTokens.forMode(mode);
        for (final world in BenaaWorldColors.all) {
          final accent = world.adaptTo(t).accent;
          expect(
            contrast(t.onPrimary, accent),
            greaterThanOrEqualTo(3.0),
            reason: '$mode ${hex(accent)}',
          );
        }
      }
    });

    test('resolve combines the comfort settings', () {
      final both = BenaaTokens.resolve(
        lowStimulation: true,
        highContrast: true,
      );
      expect(both.mode, BenaaThemeMode.highContrast);
      expect(both.idleAnimations, isFalse);
      expect(both.celebrationEffects, isFalse);
      expect(
        BenaaTokens.resolve(lowStimulation: false, highContrast: false),
        same(BenaaTokens.standard),
      );
    });
  });
}

/// Sets the test view to [device] in [orientation] (as in the app tests).
void setDevice(
  WidgetTester tester,
  TestDevice device,
  Orientation orientation,
) {
  final size = device.sizeFor(orientation);
  final insets = device.insetsFor(orientation);
  final padding = FakeViewPadding(
    left: insets.left * goldenPixelRatio,
    top: insets.top * goldenPixelRatio,
    right: insets.right * goldenPixelRatio,
    bottom: insets.bottom * goldenPixelRatio,
  );
  tester.view
    ..devicePixelRatio = goldenPixelRatio
    ..physicalSize = size * goldenPixelRatio
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}
