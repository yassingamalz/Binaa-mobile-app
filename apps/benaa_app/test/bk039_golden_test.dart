// Golden screenshots of BK-039 (standard screen states, CLAUDE.md
// section 6):
// - every state (loading, empty, error, offline, permission denied) in
//   the adult and the child variant, 2 languages, on phone_small and ipad11
//   (child variants landscape as child mode (D8); adult variants portrait
//   on the phone, landscape on the tablet) = 40;
// - one sheet with all 10 variants per visual mode (standard, low
//   stimulation, high contrast), ipad11 landscape, 2 languages = 6.
// Files in test/goldens/BK-039_*. Regenerate with:
//   flutter test --update-goldens test/bk039_golden_test.dart
import 'package:benaa_app/src/common/states/benaa_state_view.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/state_host.dart';
import 'helpers/test_fonts.dart';

/// File name part of a state.
String stateName(BenaaScreenState state) => switch (state) {
  BenaaScreenState.permissionDenied => 'permission_denied',
  _ => state.name,
};

BenaaStateView stateView(BenaaScreenState state, BenaaStateAudience audience) =>
    BenaaStateView(
      state: state,
      audience: audience,
      onRetry: state == BenaaScreenState.error ? () {} : null,
    );

/// All 10 variants on one sheet (two rows: adult, child).
class StateSheet extends StatelessWidget {
  const StateSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(BenaaSpacing.md),
      child: Column(
        children: [
          for (final audience in BenaaStateAudience.values) ...[
            if (audience != BenaaStateAudience.values.first)
              const SizedBox(height: BenaaSpacing.md),
            Expanded(
              child: Row(
                children: [
                  for (final state in BenaaScreenState.values) ...[
                    if (state != BenaaScreenState.values.first)
                      const SizedBox(width: BenaaSpacing.md),
                    Expanded(
                      child: DecoratedBox(
                        decoration: tokens.cardDecoration(),
                        child: FittedBox(
                          child: SizedBox(
                            width: 360,
                            height: 480,
                            child: stateView(state, audience),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

void main() {
  setUpAll(loadTestFonts);

  final phone = testDevices.firstWhere((d) => d.id == 'phone_small');
  final ipad11 = testDevices.firstWhere((d) => d.id == 'ipad11');

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required TestDevice device,
    required Orientation orientation,
    required String languageCode,
    required Widget child,
    BenaaThemeMode mode = BenaaThemeMode.standard,
  }) async {
    setDevice(tester, device, orientation);
    await tester.pumpWidget(
      stateHost(locale: Locale(languageCode), mode: mode, child: child),
    );
    // No pumpAndSettle: the loading ring animates forever. A fixed time
    // shows a visible arc in the goldens.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    expect(layoutProblems(tester), isEmpty);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final audience in BenaaStateAudience.values) {
    final child = audience == BenaaStateAudience.child;
    final targets = [
      (phone, child ? Orientation.landscape : Orientation.portrait),
      (ipad11, Orientation.landscape),
    ];
    for (final state in BenaaScreenState.values) {
      for (final languageCode in ['ar', 'en']) {
        for (final (device, orientation) in targets) {
          final name =
              'BK-039_${stateName(state)}_${audience.name}_${languageCode}_'
              '${device.id}_${orientation.name}';
          testWidgets(
            name,
            (tester) => golden(
              tester,
              name: name,
              device: device,
              orientation: orientation,
              languageCode: languageCode,
              child: stateView(state, audience),
            ),
          );
        }
      }
    }
  }

  const modes = {
    'standard': BenaaThemeMode.standard,
    'lowstim': BenaaThemeMode.lowStimulation,
    'highcontrast': BenaaThemeMode.highContrast,
  };
  for (final MapEntry(key: modeName, value: mode) in modes.entries) {
    for (final languageCode in ['ar', 'en']) {
      final name = 'BK-039_sheet_${modeName}_${languageCode}_ipad11_landscape';
      testWidgets(
        name,
        (tester) => golden(
          tester,
          name: name,
          device: ipad11,
          orientation: Orientation.landscape,
          languageCode: languageCode,
          mode: mode,
          child: const StateSheet(),
        ),
      );
    }
  }
}
