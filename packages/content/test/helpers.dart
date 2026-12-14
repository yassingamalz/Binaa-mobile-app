import 'dart:convert';
import 'dart:io';

/// The repository's `content/` folder (tests run in packages/content).
final Directory repoContent = Directory('../../content');

/// The broken fixture.
final Directory brokenFixture = Directory('test/fixtures/broken');

/// Copies [src] into a new temporary folder and returns the copy.
Directory copyToTemp(Directory src) {
  final tmp = Directory.systemTemp.createTempSync('benaa_content_');
  final base = src.absolute.path;
  for (final e in src.listSync(recursive: true)) {
    final rel = e.absolute.path.substring(base.length + 1);
    if (e is Directory) {
      Directory('${tmp.path}/$rel').createSync(recursive: true);
    } else if (e is File) {
      File('${tmp.path}/$rel').parent.createSync(recursive: true);
      e.copySync('${tmp.path}/$rel');
    }
  }
  return tmp;
}

/// Reads a JSON object from [root]/[rel].
Map<String, Object?> readJson(Directory root, String rel) =>
    jsonDecode(File('${root.path}/$rel').readAsStringSync())
        as Map<String, Object?>;

/// Writes a JSON object to [root]/[rel].
void writeJson(Directory root, String rel, Object? json) {
  File('${root.path}/$rel')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));
}
