import 'dart:convert';
import 'dart:io';

import 'sha256.dart';
import 'validator.dart' show pngSize;

/// Writes `bytes`, `sha256` and, for PNG images, `widthPx` / `heightPx`
/// into every `*.manifest.json` under [contentRoot]/shared (docs/17 5.2:
/// these fields are filled by the tool, never by hand). Entries whose file
/// does not exist are left unchanged. Returns the manifests that changed
/// (paths relative to [contentRoot]).
List<String> fillManifests(Directory contentRoot) {
  final changed = <String>[];
  final shared = Directory('${contentRoot.path}/shared');
  if (!shared.existsSync()) return changed;
  final files =
      shared
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.manifest.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final m in files) {
    final text = m.readAsStringSync();
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      continue; // The validator reports it.
    }
    if (json is! Map<String, Object?> || json['assets'] is! List) continue;
    for (final entry in (json['assets']! as List)) {
      if (entry is! Map<String, Object?> || entry['file'] is! String) continue;
      final f = File('${contentRoot.path}/${entry['file']}');
      if (!f.existsSync()) continue;
      final bytes = f.readAsBytesSync();
      entry['bytes'] = bytes.length;
      entry['sha256'] = sha256Hex(bytes);
      final dims = pngSize(bytes);
      if (dims != null) {
        entry['widthPx'] = dims.width;
        entry['heightPx'] = dims.height;
      }
    }
    final out = '${const JsonEncoder.withIndent('  ').convert(json)}\n';
    if (out != text) {
      m.writeAsStringSync(out);
      changed.add(
        m.absolute.path.substring(contentRoot.absolute.path.length + 1),
      );
    }
  }
  return changed;
}
