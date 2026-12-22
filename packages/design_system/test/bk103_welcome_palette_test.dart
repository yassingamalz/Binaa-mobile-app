// Unit tests of the welcome palette (BK-103): one palette per mode, muted
// in low-stimulation mode, white background, black texts and outlined
// waves in high contrast, readable texts in every mode.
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

List<Color> _tints(BinaaWelcomePalette p) => [
  p.cornerPurple,
  p.cornerMagenta,
  p.cornerOrange,
  p.bandLilac,
  p.bandLilacDeep,
  p.bandPink,
  p.bandPurple,
  p.bandYellow,
  p.bandOrange,
  p.dotActive,
];

const _all = [
  BinaaWelcomePalette.standard,
  BinaaWelcomePalette.lowStimulation,
  BinaaWelcomePalette.highContrast,
];

void main() {
  group('BK-103 welcome palette', () {
    test('one palette per mode, resolved from the tokens', () {
      expect(
        BinaaWelcomePalette.forMode(BinaaThemeMode.standard),
        same(BinaaWelcomePalette.standard),
      );
      expect(
        BinaaWelcomePalette.of(BinaaTokens.lowStimulation),
        same(BinaaWelcomePalette.lowStimulation),
      );
      expect(
        BinaaWelcomePalette.of(BinaaTokens.highContrast),
        same(BinaaWelcomePalette.highContrast),
      );
      expect(
        BinaaWelcomePalette.of(
          BinaaTokens.resolve(lowStimulation: true, highContrast: true),
        ),
        same(BinaaWelcomePalette.highContrast),
      );
    });

    test('texts are readable on the background (AA, 7:1 in high '
        'contrast)', () {
      for (final p in _all) {
        for (final bg in [
          p.backgroundCenter,
          p.backgroundEdge,
          p.backgroundEdgeOpposite,
        ]) {
          expect(_contrast(p.heading, bg), greaterThanOrEqualTo(4.5));
          expect(_contrast(p.body, bg), greaterThanOrEqualTo(4.5));
        }
      }
      const hc = BinaaWelcomePalette.highContrast;
      expect(
        _contrast(hc.heading, hc.backgroundCenter),
        greaterThanOrEqualTo(7),
      );
      expect(_contrast(hc.body, hc.backgroundCenter), greaterThanOrEqualTo(7));
    });

    test('the current page dot stands out (at least 3:1)', () {
      for (final p in _all) {
        expect(
          _contrast(p.dotActive, p.backgroundCenter),
          greaterThanOrEqualTo(3),
        );
      }
    });

    test('low stimulation is less saturated than standard', () {
      final standard = _tints(BinaaWelcomePalette.standard);
      final calm = _tints(BinaaWelcomePalette.lowStimulation);
      for (var i = 0; i < standard.length; i++) {
        expect(
          HSLColor.fromColor(calm[i]).saturation,
          lessThanOrEqualTo(HSLColor.fromColor(standard[i]).saturation),
          reason: 'tint $i',
        );
      }
    });

    test('high contrast: white background, outlined waves and dots, flat '
        'token button; standard: glossy button, no outlines', () {
      const hc = BinaaWelcomePalette.highContrast;
      expect(hc.backgroundCenter, const Color(0xFFFFFFFF));
      expect(hc.waveOutline, const Color(0xFF000000));
      expect(hc.secondaryButtonOutline, const Color(0xFF000000));
      expect(hc.primaryButtonGradient, isNull);
      expect(BinaaWelcomePalette.lowStimulation.primaryButtonGradient, isNull);
      expect(BinaaWelcomePalette.lowStimulation.waveOutline, isNull);
      expect(BinaaWelcomePalette.standard.waveOutline, isNull);
      expect(BinaaWelcomePalette.standard.primaryButtonGradient, isNotNull);
    });
  });
}
