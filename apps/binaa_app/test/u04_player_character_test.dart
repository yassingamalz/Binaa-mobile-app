// U04: beside an open question the character listens and never points: a
// finger next to the cards would lead to one of them.
import 'package:binaa_app/src/choice/child_gender.dart';
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_player.dart';

void main() {
  for (final gender in ChildGender.values) {
    testWidgets('${gender.name}: listens, then cheers', (tester) async {
      tester.view.physicalSize = const Size(852, 393);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String pose() => tester
          .widget<BinaaIllustration>(
            find.byKey(Key('playerCharacter_${gender.name}')),
          )
          .spec
          .fileName;
      await pumpPlayer(tester, const Locale('ar'), gender: gender);
      expect(pose(), '${gender.name}_listen.png');
      final options = currentOptions(tester);
      await tester.tap(answerCard(options.members.first));
      await tester.pump();
      expect(pose(), '${gender.name}_listen.png');
      await waitFeedback(tester);
      await tester.tap(answerCard(options.odd));
      await tester.pump();
      expect(pose(), '${gender.name}_cheer.png');
      await waitFeedback(tester);
      expect(pose(), '${gender.name}_listen.png');
    });
  }

  test('the pictures are in the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final spec in [
      BinaaIllustrations.boyListen,
      BinaaIllustrations.girlListen,
    ]) {
      expect((await rootBundle.load(spec.assetPath)).lengthInBytes, isPositive);
    }
  });
}
