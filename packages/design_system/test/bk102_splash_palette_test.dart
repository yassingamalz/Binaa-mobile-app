// Unit tests of the splash palette (BK-102): one palette per mode, muted in
// low-stimulation mode, outlined and high-contrast bar in high contrast.
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

List<Color> _tints(BenaaSplashPalette p) => [
  p.skyTop,
  p.skyMiddle,
  p.hill,
  p.cream,
  p.yellow,
  p.lilac,
  p.magentaLight,
  p.purple,
  p.purpleDeep,
  p.barTrack,
  p.barFill,
];

void main() {
  group('BK-102 splash palette', () {
    test('one palette per mode, resolved from the tokens', () {
      expect(
        BenaaSplashPalette.forMode(BenaaThemeMode.standard),
        same(BenaaSplashPalette.standard),
      );
      expect(
        BenaaSplashPalette.of(BenaaTokens.lowStimulation),
        same(BenaaSplashPalette.lowStimulation),
      );
      expect(
        BenaaSplashPalette.of(BenaaTokens.highContrast),
        same(BenaaSplashPalette.highContrast),
      );
      // High contrast + low stimulation keeps the high-contrast colours.
      expect(
        BenaaSplashPalette.of(
          BenaaTokens.resolve(lowStimulation: true, highContrast: true),
        ),
        same(BenaaSplashPalette.highContrast),
      );
    });

    test('the bar fill stands out from its track (at least 3:1)', () {
      for (final p in [
        BenaaSplashPalette.standard,
        BenaaSplashPalette.lowStimulation,
        BenaaSplashPalette.highContrast,
      ]) {
        expect(_contrast(p.barFill, p.barTrack), greaterThanOrEqualTo(3));
      }
      expect(
        _contrast(
          BenaaSplashPalette.highContrast.barFill,
          BenaaSplashPalette.highContrast.barTrack,
        ),
        greaterThanOrEqualTo(7),
      );
    });

    test('low stimulation is less saturated and flat', () {
      final standard = _tints(BenaaSplashPalette.standard);
      final calm = _tints(BenaaSplashPalette.lowStimulation);
      for (var i = 0; i < standard.length; i++) {
        expect(
          HSLColor.fromColor(calm[i]).saturation,
          lessThanOrEqualTo(HSLColor.fromColor(standard[i]).saturation),
          reason: 'tint $i',
        );
      }
      const p = BenaaSplashPalette.lowStimulation;
      expect(p.hasBarShadow, isFalse);
      expect(p.barFillHighlight, p.barFill);
      expect(p.barFillShade, p.barFill);
    });

    test('high contrast has a black outline and no shadow; standard has a '
        'soft shadow and no outline', () {
      expect(
        BenaaSplashPalette.highContrast.barOutline,
        const Color(0xFF000000),
      );
      expect(BenaaSplashPalette.highContrast.hasBarShadow, isFalse);
      expect(BenaaSplashPalette.standard.barOutline, isNull);
      expect(BenaaSplashPalette.standard.hasBarShadow, isTrue);
    });
  });
}
