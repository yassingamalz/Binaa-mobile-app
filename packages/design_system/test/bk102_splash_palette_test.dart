// Unit tests of the splash palette (BK-102): one palette per mode, muted in
// low-stimulation mode, outlined and high-contrast bar in high contrast.
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

List<Color> _tints(BinaaSplashPalette p) => [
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
        BinaaSplashPalette.forMode(BinaaThemeMode.standard),
        same(BinaaSplashPalette.standard),
      );
      expect(
        BinaaSplashPalette.of(BinaaTokens.lowStimulation),
        same(BinaaSplashPalette.lowStimulation),
      );
      expect(
        BinaaSplashPalette.of(BinaaTokens.highContrast),
        same(BinaaSplashPalette.highContrast),
      );
      // High contrast + low stimulation keeps the high-contrast colours.
      expect(
        BinaaSplashPalette.of(
          BinaaTokens.resolve(lowStimulation: true, highContrast: true),
        ),
        same(BinaaSplashPalette.highContrast),
      );
    });

    test('the bar fill stands out from its track (at least 3:1)', () {
      for (final p in [
        BinaaSplashPalette.standard,
        BinaaSplashPalette.lowStimulation,
        BinaaSplashPalette.highContrast,
      ]) {
        expect(_contrast(p.barFill, p.barTrack), greaterThanOrEqualTo(3));
      }
      expect(
        _contrast(
          BinaaSplashPalette.highContrast.barFill,
          BinaaSplashPalette.highContrast.barTrack,
        ),
        greaterThanOrEqualTo(7),
      );
    });

    test('low stimulation is less saturated and flat', () {
      final standard = _tints(BinaaSplashPalette.standard);
      final calm = _tints(BinaaSplashPalette.lowStimulation);
      for (var i = 0; i < standard.length; i++) {
        expect(
          HSLColor.fromColor(calm[i]).saturation,
          lessThanOrEqualTo(HSLColor.fromColor(standard[i]).saturation),
          reason: 'tint $i',
        );
      }
      const p = BinaaSplashPalette.lowStimulation;
      expect(p.hasBarShadow, isFalse);
      expect(p.barFillHighlight, p.barFill);
      expect(p.barFillShade, p.barFill);
    });

    test('high contrast has a black outline and no shadow; standard has a '
        'soft shadow and no outline', () {
      expect(
        BinaaSplashPalette.highContrast.barOutline,
        const Color(0xFF000000),
      );
      expect(BinaaSplashPalette.highContrast.hasBarShadow, isFalse);
      expect(BinaaSplashPalette.standard.barOutline, isNull);
      expect(BinaaSplashPalette.standard.hasBarShadow, isTrue);
    });
  });
}
