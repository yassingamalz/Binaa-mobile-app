// BK-150: the demo library offers every game (C73) and the specialist home
// shows whole dates, apart from each other, on a laptop and a tablet (C88).
// The page fixes no direction, so a screen reader finds the buttons (C102).
import 'dart:convert';
import 'dart:io';

import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';
import 'helpers/test_fonts.dart';

const _laptop = Size(1280, 800);
const _sizes = {'laptop': _laptop, 'tablet': tabletLandscape};

/// Engines that stay drafts (D29): not in the child app either.
const _drafts = {
  'ENG.CAUSE_EFFECT',
  'ENG.RULE_SWITCH',
  'ENG.SOCIAL_CHOICE',
  'ENG.TAP_ONLY',
};

Map<String, Object?> _json(File f) =>
    jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

/// Texts inside [root] whose lines were cut or whose words were broken.
List<String> _cut(WidgetTester tester, Finder root) {
  final bad = <String>[];
  for (final e
      in find
          .descendant(of: root, matching: find.byType(RichText))
          .evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final text = p.text.toPlainText();
    final longest = p.getMinIntrinsicWidth(double.infinity);
    if (p.didExceedMaxLines || longest > p.size.width + 0.5) bad.add(text);
  }
  return bad;
}

void main() {
  setUpAll(loadTestFonts);

  test(
    'the demo library has every game of content/, with its titles',
    () async {
      final want = <String, (Object?, Object?)>{};
      for (final f in Directory(
        '../../content/shared/activities',
      ).listSync().whereType<File>()) {
        final a = _json(f);
        if (_drafts.contains(a['engineId'])) continue;
        final name = f.uri.pathSegments.last;
        Object? title(String locale) =>
            _json(File('../../content/$locale/activities/$name'))['title'];
        want['${a['activityId']}'] = (title('ar'), title('en'));
      }
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      final have = {
        for (final a in await backend.library())
          a.activityId: (a.title.ar as Object?, a.title.en as Object?),
      };
      expect(want, isNotEmpty);
      expect(have, want, reason: 'run python3 tool/bundle_content.py');
    },
  );

  test('the page of the dashboard fixes no direction', () {
    // `dir` moves the regions a screen reader uses away from the buttons;
    // Flutter sets the direction of each text itself (C102).
    final html = File('web/index.html').readAsStringSync();
    expect(RegExp(r'<(html|body)[^>]*\bdir=').hasMatch(html), isFalse);
  });

  for (final code in ['ar', 'en']) {
    for (final size in _sizes.entries) {
      testWidgets('every library card fits, $code ${size.key}', (tester) async {
        await pumpDashboard(
          tester,
          signInAs: DemoAccounts.specialist,
          location: '/library?child=${DemoDashboardBackend.childNour}',
          locale: Locale(code),
          size: size.value,
        );
        final grid = find.byKey(const Key('libraryGrid'));
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: grid, matching: find.byType(Scrollable)),
            )
            .position;
        while (true) {
          expect(tester.takeException(), isNull);
          if (position.pixels >= position.maxScrollExtent) break;
          position.jumpTo(
            (position.pixels + 400).clamp(0, position.maxScrollExtent),
          );
          await tester.pump();
        }
      });

      testWidgets('home and children show whole dates, $code ${size.key}', (
        tester,
      ) async {
        await pumpDashboard(
          tester,
          signInAs: DemoAccounts.specialist,
          location: '/home',
          locale: Locale(code),
          size: size.value,
        );
        final table = find.byKey(const Key('homeChildren'));
        expect(_cut(tester, table), isEmpty);
        // The two dates of a child do not touch.
        final row = find.byKey(
          const Key('homeChild_${DemoDashboardBackend.childNour}'),
        );
        final texts = [
          for (final e
              in find
                  .descendant(of: row, matching: find.byType(RichText))
                  .evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        for (final (i, a) in texts.indexed) {
          final wide = Rect.fromLTRB(a.left - 4, a.top, a.right + 4, a.bottom);
          for (final b in texts.skip(i + 1)) {
            expect(wide.overlaps(b), isFalse, reason: '$a touches $b');
          }
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/BK-150_home_${code}_${size.key}.png'),
        );

        await pumpDashboard(
          tester,
          signInAs: DemoAccounts.specialist,
          location: '/children',
          locale: Locale(code),
          size: size.value,
        );
        for (final id in [
          DemoDashboardBackend.childNour,
          DemoDashboardBackend.childSalma,
        ]) {
          expect(_cut(tester, find.byKey(Key('child_$id'))), isEmpty);
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/BK-150_children_${code}_${size.key}.png'),
        );
      });
    }
  }
}
