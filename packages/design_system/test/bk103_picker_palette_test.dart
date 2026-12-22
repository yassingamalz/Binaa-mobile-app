// Unit tests of the picker palette (BK-103 part 2): one palette per mode,
// the waves shared with the welcome palette of the same mode, readable
// titles in every mode, muted in low-stimulation mode, outlines and a
// text panel in high contrast.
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

const _all = [
  BinaaPickerPalette.standard,
  BinaaPickerPalette.lowStimulation,
  BinaaPickerPalette.highContrast,
];

List<Color> _tints(BinaaPickerPalette p) => [
  p.bandMagenta,
  p.bandMagentaDeep,
  p.bandGold,
  p.bandOrangeDeep,
  p.accent,
  p.dotActive,
];

void main() {
  group('BK-103 picker palette', () {
    test('one palette per mode; waves shared with the welcome palette', () {
      expect(
        BinaaPickerPalette.forMode(BinaaThemeMode.standard),
        same(BinaaPickerPalette.standard),
      );
      expect(
        BinaaPickerPalette.of(BinaaTokens.lowStimulation),
        same(BinaaPickerPalette.lowStimulation),
      );
      expect(
        BinaaPickerPalette.of(BinaaTokens.highContrast),
        same(BinaaPickerPalette.highContrast),
      );
      expect(
        BinaaPickerPalette.standard.waves,
        same(BinaaWelcomePalette.standard),
      );
      expect(
        BinaaPickerPalette.lowStimulation.waves,
        same(BinaaWelcomePalette.lowStimulation),
      );
      expect(
        BinaaPickerPalette.highContrast.waves,
        same(BinaaWelcomePalette.highContrast),
      );
    });

    test('title and subtitle readable on the background (AA, 7:1 in high '
        'contrast); back arrow readable on its button', () {
      for (final p in _all) {
        for (final bg in [
          p.backgroundCenter,
          p.backgroundEdge,
          p.backgroundEdgeOpposite,
        ]) {
          expect(_contrast(p.title, bg), greaterThanOrEqualTo(4.5));
          expect(_contrast(p.subtitle, bg), greaterThanOrEqualTo(4.5));
        }
        expect(
          _contrast(p.backButtonIcon, p.backButtonFill),
          greaterThanOrEqualTo(4.5),
        );
      }
      const hc = BinaaPickerPalette.highContrast;
      expect(_contrast(hc.title, hc.backgroundCenter), greaterThanOrEqualTo(7));
    });

    test('low stimulation is less saturated than standard', () {
      final standard = _tints(BinaaPickerPalette.standard);
      final calm = _tints(BinaaPickerPalette.lowStimulation);
      for (var i = 0; i < standard.length; i++) {
        expect(
          HSLColor.fromColor(calm[i]).saturation,
          lessThanOrEqualTo(HSLColor.fromColor(standard[i]).saturation),
          reason: 'tint $i',
        );
      }
    });

    test('high contrast: outlines and a panel behind the card titles; '
        'none in the other modes', () {
      const hc = BinaaPickerPalette.highContrast;
      expect(hc.cardOutline, const Color(0xFF000000));
      expect(hc.cardTextScrim, isNotNull);
      expect(_contrast(hc.title, hc.cardTextScrim!), greaterThanOrEqualTo(7));
      for (final p in [
        BinaaPickerPalette.standard,
        BinaaPickerPalette.lowStimulation,
      ]) {
        expect(p.cardOutline, isNull);
        expect(p.cardTextScrim, isNull);
      }
    });
  });
}
