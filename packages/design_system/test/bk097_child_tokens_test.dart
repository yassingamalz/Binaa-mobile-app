// BK-097: mode tokens for the light brand tints, the wave and sky
// gradients, and the child type scale and layout metrics.
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

void main() {
  group('colours and gradients', () {
    test('standard mode has the brand values', () {
      const t = BinaaTokens.standard;
      expect(t.primaryLight, BinaaColors.primaryLight);
      expect(t.tertiaryLight, BinaaColors.tertiaryLight);
      expect(t.wavePurple, BinaaGradients.wavePurple);
      expect(t.waveOrange, BinaaGradients.waveOrange);
      expect(t.waveLilac, BinaaGradients.waveLilac);
      expect(t.paintedSky, BinaaGradients.paintedSky);
      // BinaaWaveBackground paints the background from the tokens.
      expect(t.backgroundGradient, BinaaGradients.background);
    });

    for (final mode in [
      BinaaThemeMode.lowStimulation,
      BinaaThemeMode.highContrast,
    ]) {
      test('${mode.name}: waves and sky are flat and add nothing', () {
        final t = BinaaTokens.forMode(mode);
        for (final wave in [t.wavePurple, t.waveOrange, t.waveLilac]) {
          expect(wave.colors.toSet(), {t.backgroundTop});
          expect(wave.colors.toSet(), {t.backgroundBottom});
        }
        expect(t.paintedSky.colors.toSet(), {t.surfaceCard});
      });
    }

    test('primaryLight carries onPrimary text in every mode', () {
      for (final mode in BinaaThemeMode.values) {
        final t = BinaaTokens.forMode(mode);
        expect(
          _contrast(t.primaryLight, t.onPrimary),
          greaterThanOrEqualTo(mode == BinaaThemeMode.highContrast ? 7 : 4.5),
          reason: mode.name,
        );
      }
    });

    test('copyWith and lerp keep the new tokens', () {
      const a = BinaaTokens.standard;
      const b = BinaaTokens.lowStimulation;
      final copy = a.copyWith(
        primaryLight: b.primaryLight,
        tertiaryLight: b.tertiaryLight,
        wavePurple: b.wavePurple,
        waveOrange: b.waveOrange,
        waveLilac: b.waveLilac,
        paintedSky: b.paintedSky,
      );
      final same = a.copyWith();
      for (final (got, want) in [
        (copy, b),
        (same, a),
        (a.lerp(b, 0), a),
        (a.lerp(b, 1), b),
      ]) {
        expect(got.primaryLight, want.primaryLight);
        expect(got.tertiaryLight, want.tertiaryLight);
        expect(got.wavePurple, want.wavePurple);
        expect(got.waveOrange, want.waveOrange);
        expect(got.waveLilac, want.waveLilac);
        expect(got.paintedSky, want.paintedSky);
      }
    });
  });

  group('child sizes (D61)', () {
    test('factor: 1 on phones, less on narrow ones, 1.5 on tablets', () {
      expect(BinaaFixedSizes.factor(const Size(852, 393)), 1);
      expect(BinaaFixedSizes.factor(const Size(956, 440)), 1);
      expect(BinaaFixedSizes.factor(const Size(800, 360)), 360 / 393);
      expect(BinaaFixedSizes.factor(const Size(1194, 834)), 1.5);
    });

    test('no text below the child minimum on the smallest phone', () {
      final f = BinaaFixedSizes.factor(const Size(800, 360));
      for (final size in [
        BinaaChildTypeScale.tileLabel,
        BinaaChildTypeScale.railLabelPhone,
        BinaaChildTypeScale.railLabelTablet,
      ]) {
        expect(size * f, greaterThanOrEqualTo(BinaaTypeScale.childMinimum));
      }
    });
  });
}
