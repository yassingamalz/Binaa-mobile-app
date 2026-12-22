// BK-124: the names shown for skills, domains and games are the ones of the
// docs (one source, no drift).
import 'dart:io';

import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;

  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('domains and skills of docs/03', () {
    final doc = File('../../docs/03-skill-taxonomy.md').readAsStringSync();
    final domains = RegExp(
      r'^\| [A-I] \| ([^|]+) \| `([A-Z]{3})` \| ([^|\d]+) \|$',
      multiLine: true,
    ).allMatches(doc).toList();
    expect(domains, hasLength(9));
    for (final m in domains) {
      expect(domainName(en, m[2]!), m[1]!.trim());
      expect(domainName(ar, m[2]!), m[3]!.trim());
    }
    final skills = <String>{};
    for (final m in RegExp(
      r'^\| `([A-Z]{3}\.[A-Z]{3})` \| ([^|]+) \| ([^|]+) \| [^|]+ \| [^|]+ \|$',
      multiLine: true,
    ).allMatches(doc)) {
      if (!skills.add(m[1]!)) continue;
      expect(skillName(en, m[1]!), m[2]!.trim(), reason: m[1]);
      expect(
        skillName(ar, m[1]!),
        m[3]!.replaceAll('†', '').trim(),
        reason: m[1],
      );
    }
    expect(skills, hasLength(64));
  });

  test('every game of docs/04 has a name in both languages', () {
    final doc = File('../../docs/04-game-engine-catalog.md').readAsStringSync();
    final engines = {
      for (final m in RegExp(r'`(ENG\.[A-Z_]+)`').allMatches(doc)) m[1]!,
    };
    expect(engines.length, greaterThanOrEqualTo(28));
    for (final e in engines) {
      expect(gameTypeName(en, e), isNot(en.gameNameOther), reason: e);
      expect(gameTypeName(ar, e), isNot(ar.gameNameOther), reason: e);
    }
  });
}
