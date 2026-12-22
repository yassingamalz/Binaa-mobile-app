// BK-081: one smoke test of the real app on a phone, tablet or emulator, in
// the demo mode (no backend, fictional child): start, child home, open the
// first activity of today, come back. Run on a connected device with:
//   flutter test integration_test/smoke_test.dart --no-uninstall -d <device id>
// Keep --no-uninstall: on the first run the Flutter tool would otherwise
// remove com.binaacenter.mobile (the real app) instead of the dev app.
// Needs a build without a backend (no --dart-define, or config/dev.json with
// an empty URL).
import 'package:binaa_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

Finder _key(String key) => find.byKey(Key(key));

/// Widgets whose text key starts with [prefix].
Finder _keyStarting(String prefix) => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith(prefix);
});

/// Pumps real frames until [finder] can be tapped, then a little longer for
/// the end of the page change. `pumpAndSettle` cannot be used: some screens
/// never stop moving (waves).
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration limit = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(limit);
  while (finder.hitTestable().evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      fail('Not on screen after ${limit.inSeconds} s: $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.tap(finder.hitTestable().first);
  await tester.pump();
}

/// Swipes the cards of the picker (phones show some at a time) until the
/// Skill Building card is on screen.
Future<void> _showSkillBuildingCard(WidgetTester tester) async {
  final card = _key('pickerCard_skillBuilding');
  await _waitFor(tester, _keyStarting('pickerCard_'));
  // One way through all pages, then the other way.
  for (final direction in [1, 1, 1, -1, -1, -1, -1, -1, -1]) {
    if (card.hitTestable().evaluate().isNotEmpty) return;
    final carousel = _key('pickerCarousel');
    final width = tester.getSize(carousel).width;
    await tester.drag(carousel, Offset(direction * width * 0.6, 0));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('demo: child home, one activity and back', (tester) async {
    app.main();

    // Splash, welcome, picker, boy / girl.
    await _tap(tester, _key('getStartedButton'));
    await _showSkillBuildingCard(tester);
    await _tap(tester, _key('pickerCard_skillBuilding'));
    await _tap(tester, _key('choiceCard_boy'));

    // A phone in portrait asks to be turned first; «Continue» goes on.
    final home = _key('startTrainingButton');
    final turn = _key('rotatePhoneContinue');
    await _waitFor(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w.key == const Key('startTrainingButton') ||
            w.key == const Key('rotatePhoneContinue'),
      ),
    );
    if (home.evaluate().isEmpty) await _tap(tester, turn);
    await _waitFor(tester, home);
    expect(_key('childHomeScreen'), findsOneWidget);

    // Today's list, the first activity, its details, the player.
    await _tap(tester, home);
    await _tap(tester, _keyStarting('todayPlay_'));
    await _tap(tester, _key('detailsStart'));
    await _waitFor(tester, _key('playerPause'));
    expect(_key('playerScreen'), findsOneWidget);
    expect(_key('playerLoadError'), findsNothing);

    // Leaving in the middle asks an adult for a sum (FR-CM-09).
    await _tap(tester, _key('playerPause'));
    await _tap(tester, _key('playerLeave'));
    await _waitFor(tester, _key('adultGateQuestion'));
    final question = tester.widget<Text>(_key('adultGateQuestion')).data!;
    final sum = RegExp(r'\d+')
        .allMatches(question)
        .map((m) => int.parse(m.group(0)!))
        .reduce((a, b) => a + b);
    for (final digit in '$sum'.split('')) {
      await _tap(tester, _key('keypad_$digit'));
    }

    // Back in today's list, then home.
    await _waitFor(tester, _keyStarting('todayPlay_'));
    expect(_key('playerScreen'), findsNothing);
    await _tap(tester, _key('nav_home'));
    await _waitFor(tester, home);
    expect(_key('childHomeScreen'), findsOneWidget);
  });
}
