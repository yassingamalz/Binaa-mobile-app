// Unit tests of the world-tile tokens (BK-034): one pastel per skill world,
// desaturated in low-stimulation mode, white in high contrast.
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/specimens.dart';

void main() {
  group('BK-034 world-tile tokens', () {
    test('nine distinct pastels', () {
      final backgrounds = BenaaWorldColors.all.map((w) => w.background);
      expect(BenaaWorldColors.all, hasLength(9));
      expect(backgrounds.toSet(), hasLength(9));
      // Neighbouring tiles differ clearly (hue at least 10 degrees apart or
      // a visible lightness step).
      final list = backgrounds.toList();
      for (var i = 1; i < list.length; i++) {
        final a = HSLColor.fromColor(list[i - 1]);
        final b = HSLColor.fromColor(list[i]);
        final hue = (a.hue - b.hue).abs();
        final hueDistance = hue > 180 ? 360 - hue : hue;
        expect(
          hueDistance >= 10 || (a.lightness - b.lightness).abs() > 0.05,
          isTrue,
          reason: '${hex(list[i - 1])} vs ${hex(list[i])}',
        );
      }
    });

    test('tile text (ink) reaches AA on every tile in every mode', () {
      for (final mode in BenaaThemeMode.values) {
        final t = BenaaTokens.forMode(mode);
        for (final world in BenaaWorldColors.all) {
          final background = world.adaptTo(t).background;
          expect(
            contrast(t.ink, background),
            greaterThanOrEqualTo(mode == BenaaThemeMode.highContrast ? 7 : 4.5),
            reason: '$mode ${hex(background)}',
          );
        }
      }
    });

    test('accent is visible against its tile (3:1)', () {
      for (final mode in BenaaThemeMode.values) {
        final t = BenaaTokens.forMode(mode);
        for (final world in BenaaWorldColors.all) {
          final c = world.adaptTo(t);
          expect(
            contrast(c.accent, c.background),
            greaterThanOrEqualTo(3.0),
            reason: '$mode ${hex(c.accent)} on ${hex(c.background)}',
          );
        }
      }
    });

    test('low stimulation is less saturated than standard', () {
      for (final world in BenaaWorldColors.all) {
        final calm = world.adaptTo(BenaaTokens.lowStimulation);
        expect(
          HSLColor.fromColor(calm.background).saturation,
          lessThan(HSLColor.fromColor(world.background).saturation),
          reason: hex(world.background),
        );
        expect(
          HSLColor.fromColor(calm.accent).saturation,
          lessThan(HSLColor.fromColor(world.accent).saturation),
          reason: hex(world.accent),
        );
      }
    });

    test('high contrast tiles are white', () {
      for (final world in BenaaWorldColors.all) {
        expect(
          world.adaptTo(BenaaTokens.highContrast).background,
          BenaaTokens.highContrast.surfaceCard,
        );
      }
    });
  });
}
