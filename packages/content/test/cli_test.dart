import 'dart:io';

import 'package:benaa_content/benaa_content.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  ({int code, String out, String err}) run(List<String> args) {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = runCli(args, out: out, err: err);
    return (code: code, out: out.toString(), err: err.toString());
  }

  test('valid content exits 0', () {
    final r = run([repoContent.path]);
    expect(r.code, ExitCode.ok);
    expect(r.out, contains('0 error(s), 0 warning(s)'));
  });

  test('finds content/ from inside the repository', () {
    expect(
      findContentDir()?.resolveSymbolicLinksSync(),
      repoContent.resolveSymbolicLinksSync(),
    );
    expect(run(const []).code, ExitCode.ok);
  });

  test('broken content exits 1 with one line per error', () {
    final r = run([brokenFixture.path]);
    expect(r.code, ExitCode.invalid);
    expect(
      r.out,
      contains(
        'error   [engine-params] shared/activities/ACT-ODD-0901.json '
        r'$.engineParams.itemsPerTrial: expected integer, got string "4"',
      ),
    );
    expect(r.out, matches(RegExp(r'\d+ error\(s\)')));
  });

  test('--quiet hides warnings, --fatal-warnings fails on them', () {
    final dir = copyToTemp(repoContent);
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/shared/sounds/snd_extra.m4a').writeAsBytesSync([0]);
    expect(run([dir.path]).code, ExitCode.ok);
    expect(run(['--quiet', dir.path]).out, isNot(contains('warning ')));
    expect(run(['--fatal-warnings', dir.path]).code, ExitCode.invalid);
  });

  test('--fill-manifests writes bytes and sha256', () {
    final dir = copyToTemp(repoContent);
    addTearDown(() => dir.deleteSync(recursive: true));
    const rel = 'shared/content-sets/CS-STARTER-01.manifest.json';
    final m = readJson(dir, rel);
    final first = (m['assets']! as List).first as Map<String, Object?>;
    final sha = first['sha256'];
    first['sha256'] = null;
    first['bytes'] = null;
    first['widthPx'] = null;
    writeJson(dir, rel, m);
    final r = run(['--fill-manifests', dir.path]);
    expect(r.code, ExitCode.ok);
    expect(r.out, contains('Updated 1 manifest(s)'));
    final filled = (readJson(dir, rel)['assets']! as List).first as Map;
    expect(filled['sha256'], sha);
    expect(filled['widthPx'], 512);
  });

  test('usage errors exit 2', () {
    expect(run(['--nope']).code, ExitCode.usage);
    expect(run(['/no/such/folder']).code, ExitCode.usage);
    expect(run(['a', 'b']).code, ExitCode.usage);
    expect(run(['--help']).code, ExitCode.ok);
  });
}
