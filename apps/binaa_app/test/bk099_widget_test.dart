// Widget tests of BK-099: C01 and C02 rebuilt on the new references.
// - D61: text, buttons, avatar and counters have the 393-dp phone size on
//   every phone (a little less on narrower phones) and x1.5 on tablets.
// - The counters show the child's numbers with a screen-reader label.
// - The waves of the shell move, and stand still in low-stimulation mode.
// - C02: the 9 worlds in two rows (5 + 4), names from the taxonomy (ARB).
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk064_helpers.dart';
import 'helpers/devices.dart';
import 'helpers/pump_app.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);

double _fontSize(WidgetTester tester, Finder finder) =>
    tester.widget<Text>(finder).style!.fontSize!;

void main() {
  group('D61 fixed sizes on C01', () {
    final expected = {
      'phone_small': 30 * 360 / 393,
      'iphone': 30.0,
      'tablet_android': 45.0,
      'ipad11': 45.0,
      'ipad13': 45.0,
    };
    for (final device in testDevices) {
      testWidgets('greeting and button size on ${device.id}', (tester) async {
        setDevice(tester, device, Orientation.landscape);
        await pumpBinaaApp(
          tester,
          const Locale('ar'),
          startScreen: BinaaStartScreen.childHome,
        );
        final greeting = _fontSize(
          tester,
          find.byKey(const Key('childHomeHello')),
        );
        expect(greeting, moreOrLessEquals(expected[device.id]!));
        final button = tester.getSize(
          find.byKey(const Key('startTrainingButton')),
        );
        expect(button.height, greaterThanOrEqualTo(48));
        final avatar = tester.getSize(find.byKey(const Key('childAvatar')));
        expect(avatar.width, moreOrLessEquals(72 * greeting / 30));
      });
    }
  });

  testWidgets('C01 shows the texts of the reference and the counters', (
    tester,
  ) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    final handle = tester.ensureSemantics();
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.childHome,
    );
    expect(find.text('أهلًا يا بطل'), findsOneWidget);
    expect(find.text('تدريب اليوم'), findsOneWidget);
    expect(find.text('ابدأ'), findsOneWidget);
    expect(find.text('${demoChildProfile.stars}'), findsOneWidget);
    expect(find.text('${demoChildProfile.badges}'), findsOneWidget);
    expect(
      find.bySemanticsLabel('${demoChildProfile.stars} نجمة'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('${demoChildProfile.badges} أوسمة'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('C01 in English', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('en'),
      startScreen: BinaaStartScreen.childHome,
    );
    expect(find.text('Hello, hero'), findsOneWidget);
    expect(find.text("Today's training"), findsOneWidget);
    expect(find.text("Let's grow a new skill together"), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  CustomPaint waves(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.byKey(const Key('childShellWaves')));

  testWidgets('the waves move in standard mode', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.childHome,
    );
    final before = (waves(tester).painter! as WelcomeWavesPainter).phase;
    await tester.pump(const Duration(milliseconds: 500));
    final after = (waves(tester).painter! as WelcomeWavesPainter).phase;
    expect(after, isNot(before));
  });

  testWidgets('calm mode: no waves, plain background, small picture (U06)', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await pumpBinaaApp(
      tester,
      const Locale('ar'),
      startScreen: BinaaStartScreen.childHome,
      themeMode: BinaaThemeMode.lowStimulation,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byKey(const Key('childShellWaves')), findsNothing);
    expect(find.byKey(const Key('calmBackground')), findsOneWidget);
    expect(find.byKey(const Key('deco_trainingBoyTop')), findsNothing);
    final card = tester.getSize(find.byKey(const Key('todayTrainingCard')));
    final picture = tester.getSize(find.byKey(const Key('trainingPicture')));
    expect(picture.height, lessThan(card.height * 0.8));
    expect(picture.width, lessThanOrEqualTo(card.width / 2));
  });

  testWidgets('C02: worlds with games first and large, the others later '
      '(U14)', (tester) async {
    setDevice(tester, _device('iphone'), Orientation.landscape);
    // A plan with games in four worlds only.
    await pumpWorldsOfPlan(tester, const Locale('ar'), const [
      'ACT-SORT_COLOR-0001',
      'ACT-ODD_SHAPE-0001',
      'ACT-SOUND_WORD-0001',
      'ACT-EMOTION_FACE-0001',
    ]);
    const firstRow = ['thinking', 'shapesColours', 'speech', 'feelings'];
    const secondRow = [
      'focus',
      'sounds',
      'movement',
      'learning',
      'independence',
    ];
    final top = tester.getRect(find.byKey(const Key('world_thinking'))).top;
    final bottom = tester.getRect(find.byKey(const Key('world_movement'))).top;
    for (final w in firstRow) {
      expect(tester.getRect(find.byKey(Key('world_$w'))).top, top, reason: w);
    }
    for (final w in secondRow) {
      expect(
        tester.getRect(find.byKey(Key('world_$w'))).top,
        bottom,
        reason: w,
      );
    }
    expect(find.text('عالم المهارات'), findsOneWidget);
    expect(find.text('اكتشف المهارات وتدرّب عليها'), findsOneWidget);
    expect(find.text('عالم التفكير'), findsOneWidget);
    expect(find.text('نلعب هنا لاحقًا'), findsOneWidget);
    // Child game tiles are at least 64 dp (CLAUDE.md section 9).
    final tile = tester.getSize(find.byKey(const Key('world_thinking')));
    final later = tester.getSize(find.byKey(const Key('world_sounds')));
    expect(later.shortestSide, greaterThanOrEqualTo(64));
    expect(tile.width, greaterThan(later.width * 1.4));
    // A later world still opens, calmly.
    await tester.tap(find.byKey(const Key('world_sounds')));
    await settle(tester);
    expect(find.byKey(const Key('worldActivitiesScreen')), findsOneWidget);
  });
}
