import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// BK-094: whole-hand and repeated taps (NFR-A11Y-10) and switch access
/// (NFR-A11Y-14) in the shared play components.
void main() {
  Future<List<String>> pumpCards(
    WidgetTester tester,
    MotorAccess access, {
    TextDirection direction = TextDirection.ltr,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: BenaaTheme.light(),
        home: Directionality(
          textDirection: direction,
          child: Center(
            child: MotorAccessScope(
              access: access,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final id in ['a', 'b', 'c']) ...[
                    AnswerCard(
                      key: Key('card_$id'),
                      size: 100,
                      state: AnswerCardState.normal,
                      semanticLabel: id,
                      onTap: () => taps.add(id),
                      child: const SizedBox.expand(),
                    ),
                    const SizedBox(width: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return taps;
  }

  Offset centre(WidgetTester tester, String id) =>
      tester.getCenter(find.byKey(Key('card_$id')));

  testWidgets('no accommodation: every tap counts', (tester) async {
    final taps = await pumpCards(tester, MotorAccess.none);
    await tester.tap(find.byKey(const Key('card_a')));
    await tester.tap(find.byKey(const Key('card_a')));
    expect(taps, ['a', 'a']);
    expect(find.byKey(const Key('scanFocusRing')), findsNothing);
  });

  testWidgets('whole hand: only the first finger counts', (tester) async {
    final taps = await pumpCards(
      tester,
      const MotorAccess(firstTouchOnly: true),
    );
    final first = await tester.startGesture(centre(tester, 'a'));
    // The palm lands on two other cards while the first finger is down.
    final palm = await tester.startGesture(centre(tester, 'b'), pointer: 7);
    final palm2 = await tester.startGesture(centre(tester, 'c'), pointer: 8);
    await palm.up();
    await palm2.up();
    await first.up();
    await tester.pump();
    expect(taps, ['a']);
    // The next touch, after the hand is lifted, counts again.
    await tester.tap(find.byKey(const Key('card_b')));
    expect(taps, ['a', 'b']);
  });

  testWidgets('repeated taps inside the interval are ignored', (tester) async {
    final taps = await pumpCards(
      tester,
      const MotorAccess(ignoreRepeat: Duration(milliseconds: 800)),
    );
    await tester.tap(find.byKey(const Key('card_a')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('card_a')), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('card_b')), warnIfMissed: false);
    expect(taps, ['a']);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.byKey(const Key('card_b')));
    expect(taps, ['a', 'b']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('two switches: Space moves the highlight, Enter selects', (
    tester,
  ) async {
    final taps = await pumpCards(
      tester,
      const MotorAccess(scan: SwitchScanMode.step),
    );
    await tester.pump();
    expect(find.byKey(const Key('scanFocusRing')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, ['a']);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, ['a', 'b']);
    expect(find.byKey(const Key('scanFocusRing')), findsOneWidget);
  });

  testWidgets('reading order: in Arabic the highlight starts on the right', (
    tester,
  ) async {
    final taps = await pumpCards(
      tester,
      const MotorAccess(scan: SwitchScanMode.step),
      direction: TextDirection.rtl,
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // The Row is mirrored: card "a" is on the right, first in reading order.
    expect(centre(tester, 'a').dx, greaterThan(centre(tester, 'c').dx));
    expect(taps, ['a']);
  });

  testWidgets('one switch: the highlight moves by itself, any press selects', (
    tester,
  ) async {
    final taps = await pumpCards(
      tester,
      const MotorAccess(
        scan: SwitchScanMode.auto,
        scanInterval: Duration(milliseconds: 1000),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(taps, ['b']);
    // A held switch does not run through the targets.
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    expect(taps, ['b']);
  });

  test('scan pace is clamped and wire values parse', () {
    expect(
      const MotorAccess(scanInterval: Duration(milliseconds: 10))
          .effectiveScanInterval,
      MotorAccess.minScanInterval,
    );
    expect(SwitchScanMode.fromWire('step'), SwitchScanMode.step);
    expect(SwitchScanMode.fromWire('nonsense'), SwitchScanMode.off);
    expect(MotorAccess.none.scanning, isFalse);
    expect(MotorAccess.none.filtersTouches, isFalse);
  });
}
