import 'dart:convert';
import 'dart:io';

import 'package:benaa_content/benaa_content.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// A temporary git repository with a copy of the sample library in
/// `content/` (a sub-folder, like the real repository), committed on
/// `main`, with `origin/main` pointing at that commit.
final class TempRepo {
  TempRepo() : root = Directory.systemTemp.createTempSync('benaa_git_') {
    final copy = copyToTemp(repoContent);
    copy.renameSync('${root.path}/content');
    git(['init', '-q', '-b', 'main']);
    commitAll('base');
    git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
  }

  final Directory root;
  Directory get content => Directory('${root.path}/content');

  String git(List<String> args) {
    final r = Process.runSync('git', [
      '-c',
      'user.name=Test',
      '-c',
      'user.email=test@example.invalid',
      '-c',
      'commit.gpgsign=false',
      '-C',
      root.path,
      ...args,
    ]);
    if (r.exitCode != 0) fail('git ${args.join(' ')}: ${r.stderr}');
    return (r.stdout as String).trim();
  }

  void commitAll(String message) {
    git(['add', '-A']);
    git(['commit', '-q', '-m', message]);
  }

  void edit(String rel, void Function(Map<String, Object?> json) change) {
    final j = readJson(content, rel);
    change(j);
    writeJson(content, rel, j);
  }

  /// Sets `version` of ACT-MEM-0001 in the shared and both locale files.
  void setMemVersion(int v) {
    for (final f in memFiles) {
      edit(f, (j) => j['version'] = v);
    }
  }

  void setStatus(String rel, String status) =>
      edit(rel, (j) => (j['review']! as Map)['status'] = status);

  void delete() => root.deleteSync(recursive: true);
}

const mem = 'shared/activities/ACT-MEM-0001.json';
const memAr = 'ar/activities/ACT-MEM-0001.json';
const memFiles = [mem, memAr, 'en/activities/ACT-MEM-0001.json'];
const csStarter = 'shared/content-sets/CS-STARTER-01.json';

void main() {
  late TempRepo repo;

  /// Repo whose base has ACT-MEM-0001 with [status].
  TempRepo repoWith(String status) {
    final r = TempRepo();
    r.setStatus(mem, status);
    r.commitAll('status $status');
    r.git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
    return r;
  }

  tearDown(() => repo.delete());

  VersionCheckResult check({String ref = defaultBaseRef}) =>
      checkVersionsAgainstBase(repo.content, baseRef: ref);

  test('unchanged content: no issue, everything compared', () {
    repo = TempRepo();
    final r = check();
    expect(r.skipped, isNull);
    expect(r.base, 'origin/main');
    expect(r.issues, isEmpty);
    expect(r.compared, 4);
    expect(r.changed, 0);
  });

  test('changed locale text of an in_review activity needs a new version', () {
    repo = repoWith('in_review');
    repo.edit(memAr, (j) => j['objective'] = 'نص جديد');
    final r = check();
    expect(r.changed, 1);
    expect(r.issues, hasLength(1));
    final i = r.issues.single;
    expect(i.isError, isTrue);
    expect(
      i.format(),
      startsWith(
        r'error   [version] shared/activities/ACT-MEM-0001.json $.version: ',
      ),
    );
    expect(i.message, contains('changed: $memAr'));
    expect(i.message, contains('version is still 1 (old version 1'));
    expect(i.message, contains('"in_review"'));
    expect(i.message, contains('set version to 2'));

    repo.setMemVersion(2);
    expect(check().issues, isEmpty);
  });

  test('approved content set changed without a new version', () {
    repo = TempRepo();
    repo.setStatus(csStarter, 'approved');
    repo.commitAll('approve set');
    repo.git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
    repo.edit(csStarter, (j) {
      final item = (j['items']! as List).first as Map;
      (item['tags']! as Map)['colour'] = 'green';
    });
    final r = check();
    expect(r.issues.single.file, csStarter);
    expect(r.issues.single.message, startsWith('content set changed'));
    expect(r.issues.single.message, contains('"approved"'));
  });

  test('manifest change counts as a change', () {
    repo = repoWith('approved');
    repo.edit('shared/activities/ACT-MEM-0001.manifest.json', (j) {
      final a = (j['assets']! as List).first as Map;
      a['licence'] = 'changed';
    });
    expect(check().issues.single.message, contains('.manifest.json'));
  });

  test('adding a locale file counts as a change', () {
    repo = repoWith('in_review');
    final ar = File('${repo.content.path}/$memAr');
    ar.renameSync('${repo.content.path}/ar/activities/tmp.txt');
    repo.commitAll('remove ar');
    repo.git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
    File('${repo.content.path}/ar/activities/tmp.txt').renameSync(ar.path);
    expect(check().issues.single.message, contains('changed: $memAr'));
  });

  test('draft changes need no new version [Suggestion]', () {
    repo = repoWith('draft');
    repo.edit(memAr, (j) => j['objective'] = 'نص جديد');
    repo.edit(mem, (j) => j['questionCount'] = 2);
    final r = check();
    expect(r.changed, 1);
    expect(r.issues, isEmpty);
    expect(versionBumpRequired('draft'), isFalse);
    for (final s in ['in_review', 'changes_requested', 'approved', null]) {
      expect(versionBumpRequired(s), isTrue, reason: '$s');
    }
  });

  test('a lower version is an error even for drafts', () {
    repo = repoWith('draft');
    repo.setMemVersion(3);
    repo.commitAll('v3');
    repo.git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
    repo.setMemVersion(2);
    final i = check().issues.single;
    expect(i.file, mem);
    expect(i.message, contains('version 2 is lower than version 3'));
  });

  test('moving through review is not a change; editing approved review is', () {
    repo = repoWith('in_review');
    repo.edit(mem, (j) {
      j['review'] = {
        'status': 'approved',
        'approvedBy': 'SPEC-REF-001',
        'date': '2026-12-01',
      };
    });
    expect(check().issues, isEmpty);
    repo.commitAll('approve');
    repo.git(['update-ref', 'refs/remotes/origin/main', 'HEAD']);
    repo.setStatus(mem, 'draft');
    expect(check().issues, hasLength(1));
  });

  test('key order and formatting are not changes', () {
    repo = repoWith('approved');
    final f = File('${repo.content.path}/$mem');
    final j = readJson(repo.content, mem);
    final reversed = Map.fromEntries(j.entries.toList().reversed);
    writeJson(repo.content, mem, reversed);
    f.writeAsStringSync('${f.readAsStringSync()}\n\n');
    expect(check().issues, isEmpty);
  });

  test('new activities are fine; uncommitted and committed changes count', () {
    repo = repoWith('approved');
    for (final f in memFiles) {
      final src = File('${repo.content.path}/$f');
      src.copySync(src.path.replaceAll('ACT-MEM-0001', 'ACT-MEM-0002'));
    }
    expect(check().issues, isEmpty);
    repo.edit(memAr, (j) => j['objective'] = 'x');
    expect(check().issues, hasLength(1), reason: 'uncommitted');
    repo.commitAll('edit');
    expect(check().issues, hasLength(1), reason: 'committed');
    expect(check(ref: 'HEAD').issues, isEmpty);
  });

  test('missing base ref or no git repository: skipped, no crash', () {
    repo = TempRepo();
    final r = check(ref: 'origin/does-not-exist');
    expect(r.skipped, contains('"origin/does-not-exist" not found'));
    expect(r.issues, isEmpty);

    final plain = copyToTemp(repoContent);
    addTearDown(() => plain.deleteSync(recursive: true));
    expect(
      checkVersionsAgainstBase(plain).skipped,
      contains('not inside a git work tree'),
    );
    expect(
      checkVersionsAgainstBase(
        plain,
        history: GitContentHistory(plain, executable: 'no-such-git-binary'),
      ).skipped,
      contains('git could not be run'),
    );
  });

  test('first commit: HEAD~1 does not exist', () {
    repo = TempRepo();
    expect(check(ref: 'HEAD~1').skipped, isNotNull);
  });

  test('works with a fake history (no git)', () {
    repo = TempRepo();
    final base = readJson(repo.content, mem)
      ..['version'] = 5
      ..['review'] = {'status': 'approved', 'approvedBy': 'X', 'date': 'Y'};
    final r = checkVersionsAgainstBase(
      repo.content,
      history: _FakeHistory({mem: base}),
    );
    expect(
      r.issues.single.message,
      contains('version 1 is lower than version 5'),
    );
    expect(r.base, 'fake');
  });

  group('CLI', () {
    ({int code, String out}) run(List<String> args) {
      final out = StringBuffer();
      final code = runCli(args, out: out, err: StringBuffer());
      return (code: code, out: out.toString());
    }

    test('reports the version error and exits 1', () {
      // The sample uses TTS placeholders, so it must be a draft now to
      // pass the other checks; it was in review on the base.
      repo = repoWith('in_review');
      repo.setStatus(mem, 'draft');
      repo.edit(memAr, (j) => j['objective'] = 'نص جديد');
      final r = run(['--base-ref', 'origin/main', repo.content.path]);
      expect(r.code, ExitCode.invalid);
      expect(
        r.out,
        contains(
          r'error   [version] shared/activities/ACT-MEM-0001.json $.version: '
          'activity changed since origin/main',
        ),
      );
      expect(r.out, contains('Version check against origin/main: 4'));
      expect(r.out, contains('1 error(s)'));
      expect(run(['--no-version-check', repo.content.path]).code, ExitCode.ok);
      repo.setMemVersion(2);
      expect(
        run(['--base-ref=HEAD', '--fatal-warnings', repo.content.path]).code,
        ExitCode.ok,
      );
    });

    test(
      'missing base ref warns, does not fail even with --fatal-warnings',
      () {
        repo = TempRepo();
        final r = run([
          '--fatal-warnings',
          '--quiet',
          '--base-ref',
          'origin/nope',
          repo.content.path,
        ]);
        expect(r.code, ExitCode.ok);
        expect(
          r.out,
          contains('warning: version check against origin/nope skipped: '),
        );
      },
    );

    test('--base-ref without a value is a usage error', () {
      repo = TempRepo();
      expect(run(['--base-ref']).code, ExitCode.usage);
      expect(run(['--base-ref=']).code, ExitCode.usage);
    });
  });
}

final class _FakeHistory implements ContentHistory {
  _FakeHistory(this.files);
  final Map<String, Map<String, Object?>> files;

  @override
  BaseContent open(String ref) => _FakeBase(files);
}

final class _FakeBase implements BaseContent {
  _FakeBase(this._files);
  final Map<String, Map<String, Object?>> _files;

  @override
  String get label => 'fake';

  @override
  Set<String> get files => _files.keys.toSet();

  @override
  bool mayDiffer(String path) => true;

  @override
  String? read(String path) {
    final j = _files[path];
    return j == null ? null : jsonEncode(j);
  }
}
