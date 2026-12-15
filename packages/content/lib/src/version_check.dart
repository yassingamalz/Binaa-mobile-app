import 'dart:convert';
import 'dart:io';

import 'issue.dart';

/// The base ref the version check compares with when none is given.
const defaultBaseRef = 'origin/main';

/// Thrown by [ContentHistory.open] when the base ref cannot be used: not a
/// git repository, git not installed, or the ref does not exist (shallow
/// clone, first commit, remote not fetched).
final class BaseRefUnavailable implements Exception {
  /// Creates the exception.
  const BaseRefUnavailable(this.reason);

  /// Why the base cannot be read.
  final String reason;

  @override
  String toString() => reason;
}

/// Read access to the content folder as it was at a base ref.
abstract interface class ContentHistory {
  /// Opens the content folder at [ref]. Throws [BaseRefUnavailable].
  BaseContent open(String ref);
}

/// The content folder at one base ref. Paths are relative to the content
/// folder and use `/` separators.
abstract interface class BaseContent {
  /// Text that names the base in messages, e.g. `origin/main`.
  String get label;

  /// All `*.json` files under the content folder at the base.
  Set<String> get files;

  /// False only if [path] is certainly identical at the base and in the
  /// working tree (a cheap pre-filter; `true` is always safe).
  bool mayDiffer(String path);

  /// Text of [path] at the base, or null if it does not exist there.
  String? read(String path);
}

/// [ContentHistory] backed by the `git` command line.
final class GitContentHistory implements ContentHistory {
  /// Reads history of the git repository that contains [contentDir].
  GitContentHistory(this.contentDir, {this.executable = 'git'});

  /// The content folder (inside a git work tree).
  final Directory contentDir;

  /// The git executable.
  final String executable;

  ProcessResult _git(List<String> args, {bool utf8Out = true}) {
    try {
      return Process.runSync(
        executable,
        ['-C', contentDir.path, ...args],
        stdoutEncoding: utf8Out ? utf8 : systemEncoding,
        stderrEncoding: utf8,
      );
    } on ProcessException catch (e) {
      throw BaseRefUnavailable('git could not be run (${e.message})');
    }
  }

  @override
  BaseContent open(String ref) {
    final inside = _git(['rev-parse', '--is-inside-work-tree']);
    if (inside.exitCode != 0 || (inside.stdout as String).trim() != 'true') {
      throw BaseRefUnavailable(
        '${contentDir.path} is not inside a git work tree',
      );
    }
    final prefix = (_git(['rev-parse', '--show-prefix']).stdout as String)
        .trim();
    final verify = _git(['rev-parse', '--verify', '--quiet', '$ref^{commit}']);
    if (verify.exitCode != 0) {
      throw BaseRefUnavailable(
        'base ref "$ref" not found (shallow clone, first commit or remote '
        'not fetched?)',
      );
    }
    final sha = (verify.stdout as String).trim();

    List<String> relPaths(String nulSeparated) => [
      for (final p in nulSeparated.split('\u0000'))
        if (p.isNotEmpty && p.startsWith(prefix) && p.endsWith('.json'))
          p.substring(prefix.length),
    ];

    final tree = _git([
      'ls-tree',
      '-r',
      '-z',
      '--name-only',
      '--full-tree',
      sha,
    ]);
    if (tree.exitCode != 0) {
      throw BaseRefUnavailable('git ls-tree failed: ${tree.stderr}'.trim());
    }
    final diff = _git([
      'diff',
      '--name-only',
      '-z',
      '--no-renames',
      sha,
      '--',
      '.',
    ]);
    if (diff.exitCode != 0) {
      throw BaseRefUnavailable('git diff failed: ${diff.stderr}'.trim());
    }
    return _GitBase(
      this,
      label: ref,
      sha: sha,
      prefix: prefix,
      files: relPaths(tree.stdout as String).toSet(),
      changed: relPaths(diff.stdout as String).toSet(),
    );
  }
}

final class _GitBase implements BaseContent {
  _GitBase(
    this._history, {
    required this.label,
    required this.sha,
    required this.prefix,
    required this.files,
    required this.changed,
  });

  final GitContentHistory _history;
  @override
  final String label;
  final String sha;
  final String prefix;
  @override
  final Set<String> files;
  final Set<String> changed;

  @override
  bool mayDiffer(String path) =>
      !files.contains(path) || changed.contains(path);

  @override
  String? read(String path) {
    if (!files.contains(path)) return null;
    final r = _history._git(['show', '$sha:$prefix$path']);
    return r.exitCode == 0 ? r.stdout as String : null;
  }
}

/// Whether a changed file needs a higher `version`, given its
/// `review.status` at the base ref.
///
/// [Suggestion] Only `draft` may change without a new version: a draft
/// was never reviewed or published, so authors can iterate on it. Once a
/// version has been `in_review`, `changes_requested` or `approved`, review
/// records and results refer to it (docs/17 7.4, FR-LIB-06, NFR-CONT-02),
/// so any change needs a new version. A missing or unreadable status
/// counts as not draft.
bool versionBumpRequired(String? baseStatus) => baseStatus != 'draft';

/// One activity or content set: its shared file, manifest and locale files.
final class _Unit {
  _Unit(this.kind, this.id);
  final String kind; // activities | content-sets
  final String id;
  final Set<String> files = {};

  String get shared => 'shared/$kind/$id.json';
  String get what => kind == 'activities' ? 'activity' : 'content set';
}

final _unitFile = RegExp(
  r'^(shared|[a-z]{2,3})/(activities|content-sets)/([^/]+?)(\.manifest)?\.json$',
);

/// Result of [checkVersionsAgainstBase].
final class VersionCheckResult {
  /// Creates a result.
  const VersionCheckResult({
    required this.issues,
    this.skipped,
    this.base,
    this.compared = 0,
    this.changed = 0,
  });

  /// `version` errors.
  final List<ContentIssue> issues;

  /// Why the check was skipped, or null if it ran.
  final String? skipped;

  /// The base label (null when skipped).
  final String? base;

  /// Activities and content sets that exist at the base and now.
  final int compared;

  /// Of those, how many changed.
  final int changed;
}

/// docs/12-architecture.md 8.4 step 8: every activity or content set that
/// changed since [baseRef] (shared file, manifest or a locale file) and
/// was not a draft there must have a higher `version`; a `version` lower
/// than at the base is always an error. New activities and content sets
/// are fine. A missing base ref skips the check (see
/// [VersionCheckResult.skipped]).
VersionCheckResult checkVersionsAgainstBase(
  Directory contentRoot, {
  String baseRef = defaultBaseRef,
  ContentHistory? history,
}) {
  final BaseContent base;
  try {
    base = (history ?? GitContentHistory(contentRoot)).open(baseRef);
  } on BaseRefUnavailable catch (e) {
    return VersionCheckResult(issues: const [], skipped: e.reason);
  }

  final current = <String>{};
  final root = contentRoot.absolute.path;
  if (contentRoot.existsSync()) {
    for (final e in contentRoot.listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      current.add(
        e.absolute.path.substring(root.length + 1).replaceAll(r'\', '/'),
      );
    }
  }

  Map<String, _Unit> unitsOf(Iterable<String> files) {
    final units = <String, _Unit>{};
    for (final f in files) {
      final m = _unitFile.firstMatch(f);
      if (m == null) continue;
      units
          .putIfAbsent('${m[2]}/${m[3]}', () => _Unit(m[2]!, m[3]!))
          .files
          .add(f);
    }
    return units;
  }

  final now = unitsOf(current);
  final then = unitsOf(base.files);
  final issues = <ContentIssue>[];
  var compared = 0;
  var changedCount = 0;

  String? readNow(String rel) {
    final f = File('$root/$rel');
    return f.existsSync() ? f.readAsStringSync() : null;
  }

  for (final key in now.keys.toList()..sort()) {
    final u = now[key]!;
    final old = then[key];
    if (old == null || !old.files.contains(u.shared)) continue; // new
    if (!u.files.contains(u.shared)) continue; // locale/manifest without config
    final allFiles = {...u.files, ...old.files};
    final sameSet =
        u.files.length == old.files.length && u.files.containsAll(old.files);
    if (sameSet && !allFiles.any(base.mayDiffer)) {
      compared++;
      continue;
    }
    final newShared = _decodeMap(readNow(u.shared));
    final oldShared = _decodeMap(base.read(u.shared));
    final newVersion = newShared?['version'];
    final oldVersion = oldShared?['version'];
    if (newVersion is! int || oldVersion is! int) continue; // schema errors
    compared++;
    final review = oldShared!['review'];
    final oldStatus = review is Map ? review['status'] as Object? : null;
    final statusText = oldStatus is String ? oldStatus : null;

    if (newVersion < oldVersion) {
      issues.add(
        ContentIssue(
          severity: Severity.error,
          code: 'version',
          file: u.shared,
          path: r'$.version',
          message:
              'version $newVersion is lower than version $oldVersion on '
              '${base.label}; versions never go down (NFR-CONT-02)',
        ),
      );
      continue;
    }

    final changedFiles = <String>[
      for (final f in allFiles.toList()..sort())
        if (_differs(
          f,
          base.read(f),
          readNow(f),
          ignoreReview: f == u.shared && statusText != 'approved',
        ))
          f,
    ];
    if (changedFiles.isEmpty) continue;
    changedCount++;
    if (newVersion > oldVersion) continue;
    if (!versionBumpRequired(statusText)) continue;
    issues.add(
      ContentIssue(
        severity: Severity.error,
        code: 'version',
        file: u.shared,
        path: r'$.version',
        message:
            '${u.what} changed since ${base.label} '
            '(changed: ${changedFiles.join(', ')}) but version is still '
            '$newVersion (old version $oldVersion, review.status '
            '"${statusText ?? 'unknown'}" there); set version to '
            '${oldVersion + 1} in ${u.shared} and its locale files '
            '(docs/12 8.4 step 8, NFR-CONT-02)',
      ),
    );
  }
  return VersionCheckResult(
    issues: issues,
    base: base.label,
    compared: compared,
    changed: changedCount,
  );
}

Map<String, Object?>? _decodeMap(String? text) {
  if (text == null) return null;
  try {
    final j = jsonDecode(text);
    return j is Map<String, Object?> ? j : null;
  } on FormatException {
    return null;
  }
}

/// Whether [path] changed in content. JSON is compared after parsing (key
/// order and formatting do not count); `version` is ignored, and so is
/// `review` when [ignoreReview] (moving a draft or in-review version
/// through review is not a content change). A file that exists on only one
/// side has changed.
bool _differs(
  String path,
  String? before,
  String? after, {
  required bool ignoreReview,
}) {
  if (before == null || after == null) return before != after;
  Object? norm(String text) {
    try {
      final j = jsonDecode(text);
      if (j is Map<String, Object?>) {
        return {
          for (final e in j.entries)
            if (e.key != 'version' && !(ignoreReview && e.key == 'review'))
              e.key: e.value,
        };
      }
      return j;
    } on FormatException {
      return text;
    }
  }

  return _canonical(norm(before)) != _canonical(norm(after));
}

String _canonical(Object? v) => switch (v) {
  final Map<Object?, Object?> m =>
    '{${(m.keys.map((k) => '$k').toList()..sort()).map((k) => '${jsonEncode(k)}:${_canonical(m[k])}').join(',')}}',
  final List<Object?> l => '[${l.map(_canonical).join(',')}]',
  _ => jsonEncode(v),
};
