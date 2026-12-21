// Gate G3 (BK-060, NFR-MAINT-03): a new activity for an existing preset
// is JSON only. Every content bundle in tool/content/fixtures/g3/bundles/
// (written by tool/content/publish.py, BUNDLE_FORMAT.md) is read with
// ActivityBundle, resolved by the child app's registry and played from
// start to end through the ActivityRunner. No activity ID is named here:
// adding a bundle file needs no .dart change. No goldens.
import 'dart:io';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/engine_contract.dart';

/// The G3 bundles, from the app folder (flutter test runs in
/// apps/benaa_app).
const String _bundleDir = '../../tool/content/fixtures/g3/bundles';

List<File> _bundles() {
  final dir = Directory(_bundleDir);
  if (!dir.existsSync()) return const [];
  return [
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.json')) f,
  ]..sort((a, b) => a.path.compareTo(b.path));
}

void main() {
  final bundles = _bundles();
  final registry = appEngineRegistry();

  test('the G3 folder has at least one bundle', () {
    expect(bundles, isNotEmpty, reason: 'no bundle in $_bundleDir');
  });

  for (final file in bundles) {
    final name = file.uri.pathSegments.last;
    test('$name plays in the child app from JSON only', () {
      final bundle = ActivityBundle.parse(file.readAsStringSync());
      final config = bundle.config;
      expect(
        name,
        '${config.activityId.value}@${config.version}.json',
        reason: 'file name is <activityId>@<version>.json',
      );
      final preset = registry.resolve(config, bundle.content);
      expect(preset.engineId, config.engineId);
      for (final locale in config.locales) {
        final key = config.instructions[locale]!.textKey;
        expect(
          bundle.stringsFor(locale).has(key),
          isTrue,
          reason: 'instruction text "$key" ($locale)',
        );
      }
      checkTrialContract(preset, config, bundle.content);
      final events = playThrough(preset, config, bundle.content);
      expect(events, isNotEmpty);
      checkEvents(config, events);
    });
  }
}
