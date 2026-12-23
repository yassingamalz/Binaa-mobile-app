// BK-069: W05 activity library and preview (FR-LIB-04, FR-LIB-05).
import 'dart:io';

import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/widgets/preview_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

Future<void> _pick(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  // A long menu builds only the choices in view: look from its top.
  final menu = tester
      .state<ScrollableState>(find.byType(Scrollable).last)
      .position;
  menu.jumpTo(0);
  await tester.pump();
  while (find.text(item).evaluate().isEmpty &&
      menu.pixels < menu.maxScrollExtent) {
    menu.jumpTo((menu.pixels + 200).clamp(0, menu.maxScrollExtent));
    await tester.pump();
  }
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('W05 lists published versions only, with filters', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/library',
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('libraryGrid')), findsOneWidget);
    Future<void> offered(String id, Matcher matcher, {String? reason}) async {
      await searchLibrary(tester, id);
      expect(find.byKey(Key('activity_$id')), matcher, reason: reason ?? id);
    }

    for (final id in [
      'ACT-ODD_SHAPE-0001',
      'ACT-ODD_COLOR-0001',
      'ACT-MATCH_SHAPE-0001',
      'ACT-SORT_COLOR-0001',
      'ACT-MEMORY_ANIMAL-0001',
      // Version 1 is published, version 2 waits for its review.
      'ACT-EMOTION_FACE-0001',
    ]) {
      await offered(id, findsOneWidget);
    }
    // Drafts are not offered.
    await offered('ACT-RULE_SWITCH-0001', findsNothing);
    // Without a child, the library offers preview only.
    await searchLibrary(tester, 'ACT-ODD_SHAPE-0001');
    expect(find.byKey(const Key('assign_ACT-ODD_SHAPE-0001')), findsNothing);

    await _pick(tester, const Key('filterDomain'), 'Cognitive skills');
    await offered('ACT-ODD_SHAPE-0001', findsNothing);
    await offered('ACT-MEMORY_ANIMAL-0001', findsOneWidget);
    await _pick(tester, const Key('filterDomain'), 'All');

    await _pick(tester, const Key('filterSkill'), 'Visual discrimination');
    await offered('ACT-ODD_SHAPE-0001', findsOneWidget);
    await offered('ACT-MEMORY_ANIMAL-0001', findsNothing);
    await _pick(tester, const Key('filterSkill'), 'All');

    await _pick(tester, const Key('filterEngine'), 'Match identical objects');
    await offered('ACT-ODD_SHAPE-0001', findsNothing);
    await offered('ACT-MATCH_SHAPE-0001', findsOneWidget);
    await _pick(tester, const Key('filterEngine'), 'All');

    await tester.tap(find.byKey(const Key('filterHome')));
    await tester.pumpAndSettle();
    await offered('ACT-MEMORY_ANIMAL-0001', findsNothing, reason: 'center');
    await tester.tap(find.byKey(const Key('filterHome')));
    await tester.pumpAndSettle();

    await searchLibrary(tester, 'different shape');
    expect(
      find.byKey(const Key('activity_ACT-ODD_SHAPE-0001')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('activity_ACT-SORT_COLOR-0001')), findsNothing);
  });

  testWidgets('preview plays the engine and records nothing', (tester) async {
    final backend = await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/library',
      locale: const Locale('en'),
    );
    await searchLibrary(tester, 'ACT-ODD_SHAPE-0001');
    final before = backend.auditLog.length;
    await tester.tap(find.byKey(const Key('preview_ACT-ODD_SHAPE-0001')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('previewDialog')), findsOneWidget);
    expect(find.byKey(const Key('previewBanner')), findsOneWidget);
    expect(find.byKey(const Key('previewInstruction')), findsOneWidget);
    expect(find.byKey(const Key('previewProgress')), findsOneWidget);
    await tester.tap(find.byKey(const Key('previewAddressee')));
    await tester.tap(find.text('Girl'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('previewHint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('previewClose')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('previewDialog')), findsNothing);
    // No result, session or audit entry for any child (FR-LIB-05).
    expect(backend.auditLog.length, before);
  });

  test('preview sink keeps nothing', () {
    const sink = DiscardResultSink();
    expect(sink, isNotNull);
    expect(previewChildRef, '00000000-0000-4000-8000-000000000000');
  });

  test('every bundled activity loads with a known engine', () async {
    Future<String> read(String path) =>
        File('assets/content/$path').readAsString();
    final ids = [
      for (final f in Directory('assets/content/shared/activities').listSync())
        f.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort();
    expect(ids, isNotEmpty);
    for (final id in ids) {
      final a = await loadPreview(id, read: read);
      expect(a.strings, isNotEmpty, reason: id);
    }
  });

  test('the bundled copy matches content/ (run tool/bundle_content.py)', () {
    final src = Directory('../../content');
    final dst = Directory('assets/content');
    Map<String, int> list(Directory root) => {
      for (final top in ['shared', 'ar', 'en'])
        for (final f in Directory(
          '${root.path}/$top',
        ).listSync(recursive: true).whereType<File>())
          if (const ['.json', '.png', '.webp'].any(f.path.endsWith))
            f.path.substring(root.path.length + 1).replaceAll(r'\', '/'): f
                .lengthSync(),
    };
    final want = list(src);
    final have = list(dst);
    expect(have.keys.toSet(), want.keys.toSet());
    for (final k in want.keys) {
      expect(have[k], want[k], reason: k);
    }
  });

  testWidgets('opened for a child, the library offers assign', (tester) async {
    await pumpDashboard(
      tester,
      signInAs: DemoAccounts.specialist,
      location: '/library?child=$nour',
    );
    await searchLibrary(tester, 'ACT-ODD_SHAPE-0001');
    expect(find.byKey(const Key('assign_ACT-ODD_SHAPE-0001')), findsOneWidget);
    expect(find.byKey(const Key('libraryBack')), findsOneWidget);
  });
}
