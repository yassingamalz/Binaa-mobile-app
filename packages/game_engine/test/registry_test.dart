import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/demo_engine.dart';

class _Twice implements EngineFamily {
  @override
  String get familyId => 'F0_TWICE';

  @override
  final List<EnginePreset> presets = [DemoTapPreset(), DemoTapPreset()];
}

void main() {
  final id = EngineId('ENG.DEMO_TAP');

  test('registers presets by engineId', () {
    final r = EngineRegistry()..registerFamily(DemoFamily());
    expect(r.lookup(id), isA<DemoTapPreset>());
    expect(r.familyOf(id), 'F0_DEMO');
    expect(r.engineIds, [id]);
  });

  test('availability: unknown engine and newer schema are not offered', () {
    final r = EngineRegistry()..registerFamily(DemoFamily());
    expect(r.availability(id, 1), EngineAvailability.playable);
    expect(r.availability(id, 2), EngineAvailability.schemaTooNew);
    expect(r.playable(id, 2), isNull);
    expect(
      r.availability(EngineId('ENG.MEMORY_CARDS'), 1),
      EngineAvailability.unknownEngine,
    );
  });

  test('duplicate engine IDs are refused, nothing half-registered', () {
    final r = EngineRegistry()..registerFamily(DemoFamily());
    expect(() => r.registerFamily(DemoFamily()), throwsStateError);
    final empty = EngineRegistry();
    expect(() => empty.registerFamily(_Twice()), throwsStateError);
    expect(empty.engineIds, isEmpty);
  });
}
