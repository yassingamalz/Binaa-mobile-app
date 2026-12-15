import 'dart:io';

import 'manifest_filler.dart';
import 'mini_schema.dart';
import 'registry.dart';
import 'validator.dart';
import 'version_check.dart';

/// Exit codes of the validator CLI.
abstract final class ExitCode {
  /// No error (warnings allowed unless `--fatal-warnings`).
  static const ok = 0;

  /// The content has errors.
  static const invalid = 1;

  /// Wrong usage, missing folder or broken schema/registry files.
  static const usage = 2;
}

const _usage = '''
Benaa content validator (BK-053, docs/12-architecture.md 8.4).

Usage: dart run benaa_content:validate [options] [content-dir]

  content-dir         The content/ folder (default: content/ of the
                      repository that contains the current folder).
  --fatal-warnings    Exit with 1 on warnings too.
  --quiet             Print errors and the summary only.
  --fill-manifests    Write bytes, sha256 and PNG size into every
                      *.manifest.json, then validate.
  --base-ref <ref>    Git ref to compare versions with (default:
                      origin/main). Every activity or content set that
                      changed since <ref> and was not a draft there needs
                      a higher "version". If <ref> is missing (shallow
                      clone, first commit) the check is skipped with a
                      warning.
  --no-version-check  Skip the version check against the base ref.
  -h, --help          Show this help.

Output: one line per issue, "error|warning [check] <file> <json-path>: <message>".
Exit codes: 0 valid, 1 errors found, 2 usage or setup error.''';

/// Runs the CLI with [args]; writes to [out] and [err]; returns the exit code.
int runCli(List<String> args, {StringSink? out, StringSink? err}) {
  final o = out ?? stdout;
  final e = err ?? stderr;
  var fatalWarnings = false;
  var quiet = false;
  var fill = false;
  var versionCheck = true;
  var baseRef = defaultBaseRef;
  String? dir;
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    switch (a) {
      case '-h' || '--help':
        o.writeln(_usage);
        return ExitCode.ok;
      case '--fatal-warnings':
        fatalWarnings = true;
      case '--quiet':
        quiet = true;
      case '--fill-manifests':
        fill = true;
      case '--no-version-check':
        versionCheck = false;
      case '--base-ref':
        if (i + 1 >= args.length || args[i + 1].isEmpty) {
          e.writeln('--base-ref needs a git ref\n\n$_usage');
          return ExitCode.usage;
        }
        baseRef = args[++i];
      case _ when a.startsWith('--base-ref='):
        baseRef = a.substring('--base-ref='.length);
        if (baseRef.isEmpty) {
          e.writeln('--base-ref needs a git ref\n\n$_usage');
          return ExitCode.usage;
        }
      default:
        if (a.startsWith('-') || dir != null) {
          e.writeln('Unknown argument: $a\n\n$_usage');
          return ExitCode.usage;
        }
        dir = a;
    }
  }
  final contentDir = dir != null ? Directory(dir) : findContentDir();
  if (contentDir == null || !contentDir.existsSync()) {
    e.writeln(
      'Content folder not found${dir != null ? ': $dir' : ''}. '
      'Pass the path of content/.',
    );
    return ExitCode.usage;
  }

  final ContentRegistry registry;
  try {
    registry = ContentRegistry.bundled();
  } on SchemaDefinitionException catch (x) {
    e.writeln(x);
    return ExitCode.usage;
  }

  if (fill) {
    final changed = fillManifests(contentDir);
    o.writeln(
      changed.isEmpty
          ? 'Manifests already up to date.'
          : 'Updated ${changed.length} manifest(s): ${changed.join(', ')}',
    );
  }

  var report = ContentValidator(registry).validate(contentDir);
  String? versionLine;
  if (versionCheck) {
    final v = checkVersionsAgainstBase(contentDir, baseRef: baseRef);
    if (v.skipped != null) {
      // Printed even with --quiet and not counted for --fatal-warnings: a
      // shallow clone must not fail the build.
      versionLine =
          'warning: version check against $baseRef skipped: ${v.skipped}';
    } else {
      versionLine =
          'Version check against ${v.base}: ${v.compared} activity(ies) and '
          'content set(s) also on the base, ${v.changed} changed.';
      report = ValidationReport([...report.issues, ...v.issues], report.counts);
    }
  }
  for (final i in report.issues) {
    if (quiet && !i.isError) continue;
    o.writeln(i.format());
  }
  if (versionLine != null) o.writeln(versionLine);
  final errors = report.errors.length;
  final warnings = report.warnings.length;
  final c = report.counts;
  o.writeln(
    'Checked ${contentDir.path}: ${c['activities'] ?? 0} activity(ies) '
    '(${c['activityLocaleFiles'] ?? 0} locale files), '
    '${c['contentSets'] ?? 0} content set(s) '
    '(${c['contentSetLocaleFiles'] ?? 0} locale files), '
    '${c['manifests'] ?? 0} manifest(s), ${c['assets'] ?? 0} asset(s). '
    '$errors error(s), $warnings warning(s).',
  );
  if (errors > 0 || (fatalWarnings && warnings > 0)) return ExitCode.invalid;
  return ExitCode.ok;
}

/// Looks for the repository's `content/` folder from the current folder
/// upwards (a folder that has both `content/` and `packages/content/`).
Directory? findContentDir() {
  var d = Directory.current.absolute;
  while (true) {
    if (Directory('${d.path}/content').existsSync() &&
        Directory('${d.path}/packages/content').existsSync()) {
      return Directory('${d.path}/content');
    }
    final parent = d.parent;
    if (parent.path == d.path) return null;
    d = parent;
  }
}
