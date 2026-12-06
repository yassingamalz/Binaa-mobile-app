// BK-039: standard screen states and design tokens in app code.
import 'dart:io';

import 'package:benaa_app/src/common/states/benaa_state_view.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/state_host.dart';

void main() {
  group('state widgets', () {
    const adultTitles = {
      BenaaScreenState.loading: ('Loading…', 'جارٍ التحميل…'),
      BenaaScreenState.empty: ('Nothing here yet', 'لا يوجد شيء هنا بعد'),
      BenaaScreenState.error: ('Something went wrong', 'حدث خطأ ما'),
      BenaaScreenState.offline: ('You are offline', 'لا يوجد اتصال بالإنترنت'),
      BenaaScreenState.permissionDenied: ('No access', 'لا تملك صلاحية الوصول'),
    };

    for (final MapEntry(key: state, value: (en, ar)) in adultTitles.entries) {
      testWidgets('adult ${state.name}: title in en and ar', (tester) async {
        for (final (code, title) in [('en', en), ('ar', ar)]) {
          await tester.pumpWidget(
            stateHost(
              locale: Locale(code),
              child: BenaaStateView(state: state),
            ),
          );
          await tester.pump();
          expect(find.text(title), findsOneWidget);
          final hasMessage = state != BenaaScreenState.loading;
          expect(
            find.byKey(const Key('stateMessage')),
            hasMessage ? findsOneWidget : findsNothing,
          );
        }
      });
    }

    testWidgets('offline says the changes sync later (D4)', (tester) async {
      await tester.pumpWidget(
        stateHost(
          locale: const Locale('en'),
          child: const BenaaStateView(state: BenaaScreenState.offline),
        ),
      );
      expect(find.textContaining('sync later'), findsOneWidget);
    });

    for (final audience in BenaaStateAudience.values) {
      testWidgets('retry button (${audience.name}) calls back and is big '
          'enough', (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          stateHost(
            locale: const Locale('en'),
            child: BenaaStateView(
              state: BenaaScreenState.error,
              audience: audience,
              onRetry: () => retries++,
            ),
          ),
        );
        final button = find.byKey(const Key('stateRetryButton'));
        final size = tester.getSize(button);
        expect(
          size.height,
          greaterThanOrEqualTo(
            audience == BenaaStateAudience.child
                ? BenaaSizes.childTouchTarget
                : BenaaSizes.minTouchTarget,
          ),
        );
        await tester.tap(button);
        expect(retries, 1);
      });
    }

    testWidgets('child states: one short line, a big picture, no '
        'explanation text', (tester) async {
      for (final state in BenaaScreenState.values) {
        await tester.pumpWidget(
          stateHost(
            locale: const Locale('ar'),
            child: BenaaStateView(
              state: state,
              audience: BenaaStateAudience.child,
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('stateTitle')), findsOneWidget);
        expect(find.byKey(const Key('stateMessage')), findsNothing);
        final picture = tester.getSize(find.byKey(const Key('statePicture')));
        expect(picture.shortestSide, BenaaSizes.childTouchTarget * 2);
      }
    });

    testWidgets('picture follows the mode tokens', (tester) async {
      for (final mode in BenaaThemeMode.values) {
        await tester.pumpWidget(
          stateHost(
            locale: const Locale('en'),
            mode: mode,
            child: const BenaaStateView(state: BenaaScreenState.empty),
          ),
        );
        // Theme changes animate.
        await tester.pumpAndSettle();
        final tokens = BenaaTokens.forMode(mode);
        final box = tester.widget<Container>(
          find.byKey(const Key('statePicture')),
        );
        final decoration = box.decoration! as BoxDecoration;
        expect(decoration.color, tokens.surfaceTint);
        expect(decoration.border != null, mode == BenaaThemeMode.highContrast);
      }
    });
  });

  group('design tokens in app code (CLAUDE.md section 10)', () {
    // Standard-mode-only decorations that use design-system brand values
    // without a mode token yet (reported as missing tokens, BK-039).
    const allowed = {
      'scene_waves.dart': {
        'BenaaColors.primaryLight',
        'BenaaColors.tertiaryLight',
        'BenaaGradients.waveLilac',
      },
      'painted_decor.dart': {'BenaaGradients.paintedSky'},
    };
    final forbidden = [
      RegExp(r'Color\(0x'),
      RegExp(r'Color\.from(ARGB|RGBO)'),
      RegExp(r'\bColors\.'),
      RegExp(r'#[0-9A-Fa-f]{6}\b'),
      RegExp(r'fontSize:\s*[0-9]'),
    ];
    final staticTokens = RegExp(r'Benaa(Colors|Shadows|Gradients)\.\w+');

    test('no raw colours or font sizes; mode tokens instead of static '
        'colours', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      final problems = <String>[];
      for (final file in files) {
        final name = file.uri.pathSegments.last;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          for (final pattern in forbidden) {
            if (pattern.hasMatch(line)) {
              problems.add('${file.path}:${i + 1}: $line');
            }
          }
          for (final match in staticTokens.allMatches(line)) {
            if (!(allowed[name]?.contains(match[0]) ?? false)) {
              problems.add('${file.path}:${i + 1}: ${match[0]}');
            }
          }
        }
      }
      expect(problems, isEmpty);
    });
  });
}
