import 'dart:convert';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads every font of the test asset bundle (Cairo from the design system
/// and the Material icons) so golden files show the real fonts instead of
/// the Ahem test font (solid boxes).
Future<void> loadTestFonts() async {
  if (_loaded) return;
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>;
  final families = <String>{};
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final family = entry['family']! as String;
    final loader = FontLoader(family);
    for (final font
        in (entry['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
    families.add(family);
  }
  if (!families.contains(BenaaFonts.qualifiedFamily)) {
    throw StateError(
      '${BenaaFonts.qualifiedFamily} missing from FontManifest.json: $families',
    );
  }
  _loaded = true;
}
