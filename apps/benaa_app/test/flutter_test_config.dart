import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:benaa_app/src/welcome/welcome_waves.dart';
import 'package:flutter_test/flutter_test.dart';

/// Allowed share of differing pixels in golden comparisons (0.05 %).
///
/// Absorbs one-pixel anti-aliasing differences between machines (local vs
/// CI) while still catching any visible layout or colour change.
const double _goldenTolerance = 0.0005;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = _TolerantComparator(
      Uri.parse('${current.basedir}placeholder_test.dart'),
    );
  }
  // Every test starts the waves from the same place (WelcomeWaves.phase is
  // shared by the screens and would carry over from the test before).
  setUp(WelcomeWaves.resetPhase);
  await testMain();
}

class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _goldenTolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
