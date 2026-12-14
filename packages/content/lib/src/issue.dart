/// Severity of a [ContentIssue].
enum Severity {
  /// Fails validation (non-zero exit code).
  error,

  /// Reported but does not fail validation unless `--fatal-warnings`.
  warning,
}

/// One problem found in the content library: the file (relative to the
/// content root, `/` separators), the JSON path inside it (`$` for the whole
/// file) and a message. [code] groups issues by check, e.g. `schema`,
/// `engine-params`, `skill`, `asset-missing`, `tts-status`, `budget`.
final class ContentIssue implements Comparable<ContentIssue> {
  /// Creates an issue.
  const ContentIssue({
    required this.severity,
    required this.code,
    required this.file,
    required this.path,
    required this.message,
  });

  /// Error or warning.
  final Severity severity;

  /// Check that found the issue.
  final String code;

  /// File relative to the content root, e.g. `shared/activities/ACT-MEM-0001.json`.
  final String file;

  /// JSON path inside [file], e.g. `$.engineParams.pairCount`.
  final String path;

  /// Human-readable message.
  final String message;

  /// Whether this is an error.
  bool get isError => severity == Severity.error;

  /// One line: `error [code] file $.path: message`.
  String format() =>
      '${severity == Severity.error ? 'error  ' : 'warning'} [$code] $file $path: $message';

  @override
  int compareTo(ContentIssue other) {
    final f = file.compareTo(other.file);
    if (f != 0) return f;
    final p = path.compareTo(other.path);
    if (p != 0) return p;
    return message.compareTo(other.message);
  }

  @override
  String toString() => format();
}

/// Builds JSON paths in the `$.a.b[0]` style. Keys that are not plain
/// identifiers use bracket notation: `$['ENG.X']`.
final class JsonPath {
  const JsonPath._(this._text);

  /// The root path `$`.
  static const JsonPath root = JsonPath._(r'$');

  final String _text;

  static final RegExp _plainKey = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$');

  /// Path of an object member.
  JsonPath key(String key) => JsonPath._(
    _plainKey.hasMatch(key)
        ? '$_text.$key'
        : "$_text['${key.replaceAll("'", r"\'")}']",
  );

  /// Path of an array element.
  JsonPath index(int index) => JsonPath._('$_text[$index]');

  /// Path built from keys and indexes, e.g. `JsonPath.of(['items', 2, 'tags'])`.
  static JsonPath of(Iterable<Object> segments) {
    var p = root;
    for (final s in segments) {
      p = s is int ? p.index(s) : p.key(s.toString());
    }
    return p;
  }

  @override
  String toString() => _text;

  @override
  bool operator ==(Object other) => other is JsonPath && other._text == _text;

  @override
  int get hashCode => _text.hashCode;
}
