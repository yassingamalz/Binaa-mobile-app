// BK-147 (critique, group C): what the parent chooses reaches the child.
// FICTIONAL data.
// - C71: "play now" opens that game for that child.
// - C72: the settings of a child apply to that child's games.
// - C74, C75 (D66): a known girl is not asked "who plays?"; her home shows
//   the girl and «أهلًا يا بطلة».
// - C93: the parent pages of a girl show the girl.
// Goldens: flutter test --update-goldens test/bk147_parent_choices_test.dart
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/providers.dart';
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:binaa_app/src/features/auth/auth_models.dart';
import 'package:binaa_app/src/features/child/child_data.dart';
import 'package:binaa_app/src/features/parent/parent_providers.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'bk075_077_parent_test.dart' show pumpParent;
import 'helpers/devices.dart';
import 'helpers/layout_checks.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_identity.dart';
import 'helpers/test_fonts.dart';

TestDevice _device(String id) => testDevices.firstWhere((d) => d.id == id);
Finder _key(String k) => find.byKey(Key(k));

const _saraGame = 'a-demo-0001';

/// Taps and gives the content files time to load.
Future<void> _open(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.pump();
  await tester.tap(_key(key));
  await settleChildMode(tester);
}

bool _shows(IllustrationSpec spec) => find
    .byWidgetPredicate((w) => w is BinaaIllustration && w.spec == spec)
    .evaluate()
    .isNotEmpty;

void main() {
  setUpAll(loadTestFonts);

  testWidgets('C71: play now opens that game, nobody is asked again', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final h = await pumpParent(tester);
    await _open(tester, 'parentTodayPlay_$_saraGame');
    expect(
      location(tester),
      '/child/c-demo-0001/play/ACT-MEMORY_ANIMAL-0001?from=today',
    );
    expect(h.container.read(childGenderProvider), ChildGender.girl);
  });

  testWidgets('C71: on a phone the game waits for the phone to turn', (
    tester,
  ) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester);
    await _open(tester, 'parentTodayPlay_$_saraGame');
    expect(_key('choiceScreen'), findsNothing);
    expect(location(tester), startsWith('/rotate'));
    expect(location(tester), contains('play=ACT-MEMORY_ANIMAL-0001'));
  });

  testWidgets('C74, C75: start playing for a girl shows the girl', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    await pumpParent(tester, locale: const Locale('ar'));
    await _open(tester, 'parentStartPlaying');
    expect(_key('childHomeScreen'), findsOneWidget);
    expect(find.text('أهلًا يا بطلة'), findsOneWidget);
    expect(_shows(BinaaIllustrations.girlAvatar), isTrue);
    expect(_shows(BinaaIllustrations.girlCheer), isTrue);
    expect(_shows(BinaaIllustrations.childHomeTraining), isFalse);
  });

  testWidgets('C72: high contrast and no sound for this child', (tester) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final h = await pumpParent(tester);
    expect(h.container.read(effectiveSoundOnProvider), isTrue);
    await _open(tester, 'parentNavChildComfort');
    await tapVisible(tester, _key('comfortHighContrast'));
    await tapVisible(tester, _key('comfortSound'));
    await tapVisible(tester, _key('adultBackButton'));
    await _open(tester, 'parentTodayPlay_$_saraGame');
    expect(h.container.read(effectiveSoundOnProvider), isFalse);
    expect(
      BinaaTokens.of(tester.element(_key('playerScreen'))).mode,
      BinaaThemeMode.highContrast,
    );
    expect(h.container.read(comfortSettingsProvider).highContrast, isFalse);
  });

  testWidgets('C75: the parent corrects boy or girl in the settings', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final h = await pumpParent(tester);
    await _open(tester, 'parentNavChildComfort');
    await tapVisible(tester, _key('childGender_boy'));
    await tapVisible(tester, _key('adultBackButton'));
    await _open(tester, 'parentStartPlaying');
    expect(_key('childHomeScreen'), findsOneWidget);
    expect(h.container.read(childGenderProvider), ChildGender.boy);
  });

  testWidgets('C75: a child nobody described is asked once, not twice', (
    tester,
  ) async {
    setDevice(tester, _device('ipad11'), Orientation.landscape);
    final h = await pumpParent(
      tester,
      overrides: [
        parentChildrenProvider.overrideWithValue(const [
          LinkedChild(childRef: 'c-demo-0001', displayName: 'نور'),
        ]),
      ],
    );
    await _open(tester, 'parentTodayPlay_$_saraGame');
    expect(_key('choiceScreen'), findsOneWidget);
    await _open(tester, 'choiceCard_girl');
    expect(location(tester), contains('/play/ACT-MEMORY_ANIMAL-0001'));
    GoRouterLocation.router(tester.element(find.byType(Navigator).first))
        .go('/parent');
    await settle(tester);
    await _open(tester, 'parentStartPlaying');
    expect(_key('choiceScreen'), findsNothing);
    expect(_key('childHomeScreen'), findsOneWidget);
    expect(h.container.read(childGenderProvider), ChildGender.girl);
  });

  testWidgets('C93: the pages of a girl show the girl, of a boy the boy', (
    tester,
  ) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester);
    await _open(tester, 'parentNavActivities');
    expect(_shows(BinaaIllustrations.girlWave), isTrue);
    await tapVisible(tester, _key('adultBackButton'));
    await tapVisible(tester, _key('parentChild_c-demo-0002'));
    await _open(tester, 'parentNavActivities');
    expect(_shows(BinaaIllustrations.boyWave), isTrue);
    expect(_shows(BinaaIllustrations.girlWave), isFalse);
  });

  for (final (code, device) in [
    ('ar', 'phone_small'),
    ('en', 'phone_small'),
    ('ar', 'ipad11'),
  ]) {
    final name = 'BK-147_home_girl_${code}_${device}_landscape';
    testWidgets(name, (tester) async {
      setDevice(tester, _device(device), Orientation.landscape);
      await pumpBinaaApp(
        tester,
        Locale(code),
        startScreen: BinaaStartScreen.childHome,
        childGenderStore: MemoryChildGenderStore(ChildGender.girl),
      );
      expect(layoutProblems(tester), isEmpty);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }

  testWidgets('BK-147_settings_ar_phone_small_portrait', (tester) async {
    setDevice(tester, _device('phone_small'), Orientation.portrait);
    await pumpParent(tester, locale: const Locale('ar'));
    await _open(tester, 'parentNavChildComfort');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/BK-147_settings_ar_phone_small_portrait.png'),
    );
  });
}
