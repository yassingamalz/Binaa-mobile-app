// Font loading for the specimen goldens (BK-019), adapted from
// apps/benaa_app/test/helpers/test_fonts.dart.
import 'dart:convert';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads every font of the test asset bundle (Cairo and the Material icons)
/// so golden files show the real fonts instead of the Ahem test font.
///
/// In this package's own tests Cairo is declared by the root package, so the
/// manifest lists it as `Cairo`; the theme asks for the package-qualified
/// family (`packages/benaa_design_system/Cairo`), so it is registered under
/// both names.
Future<void> loadTestFonts() async {
  if (_loaded) return;
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>;
  final families = <String>{};
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final family = entry['family']! as String;
    final fonts = (entry['fonts']! as List<Object?>)
        .cast<Map<String, Object?>>();
    final names = {
      family,
      if (family == BenaaFonts.family) BenaaFonts.qualifiedFamily,
    };
    for (final name in names) {
      final loader = FontLoader(name);
      for (final font in fonts) {
        loader.addFont(rootBundle.load(font['asset']! as String));
      }
      await loader.load();
      families.add(name);
    }
  }
  if (!families.contains(BenaaFonts.qualifiedFamily)) {
    throw StateError(
      '${BenaaFonts.qualifiedFamily} missing from FontManifest.json: $families',
    );
  }
  _loaded = true;
}
