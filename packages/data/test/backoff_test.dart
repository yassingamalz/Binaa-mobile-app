import 'dart:math';

import 'package:benaa_data/benaa_data.dart';
import 'package:test/test.dart';

void main() {
  test('delay doubles per failure and stops at the cap', () {
    const p = BackoffPolicy(
      base: Duration(seconds: 5),
      max: Duration(minutes: 15),
      jitter: 0,
    );
    final r = Random(1);
    expect(p.delay(1, r), const Duration(seconds: 5));
    expect(p.delay(2, r), const Duration(seconds: 10));
    expect(p.delay(5, r), const Duration(seconds: 80));
    expect(p.delay(9, r), const Duration(minutes: 15));
    expect(p.delay(100, r), const Duration(minutes: 15));
  });

  test('jitter stays within [delay·(1−jitter), delay]', () {
    const p = BackoffPolicy(base: Duration(seconds: 10), jitter: 0.5);
    final r = Random(7);
    for (var i = 0; i < 200; i++) {
      final d = p.delay(1, r);
      expect(d.inMilliseconds, inInclusiveRange(5000, 10000));
    }
  });
}
