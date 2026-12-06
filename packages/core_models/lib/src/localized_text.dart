import 'enums.dart';
import 'exceptions.dart';

/// Text stored per locale as `jsonb` `{ "ar": "...", "en": "..." }`
/// (docs/11 section 1, Language row): e.g. `goals.parent_text`,
/// `assignments.task_text`, `assignments.parent_guidance`.
///
/// At least one locale is required. Keys other than `ar` and `en` are
/// rejected. [toString] does not print the text (it may be staff free text).
final class LocalizedText {
  /// Creates a text with one entry per locale.
  LocalizedText(Map<ContentLocale, String> values)
    : values = Map<ContentLocale, String>.unmodifiable(values) {
    if (values.isEmpty) {
      throw ModelValidationException(
        'LocalizedText',
        'values',
        'at least one locale is required',
      );
    }
  }

  /// Parses `{ "ar": "...", "en": "..." }`.
  factory LocalizedText.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw ModelValidationException(
        'LocalizedText',
        'value',
        'expected a JSON object',
      );
    }
    final values = <ContentLocale, String>{};
    for (final entry in json.entries) {
      final ContentLocale locale;
      try {
        locale = ContentLocale.fromWire(entry.key);
      } on ModelValidationException {
        throw ModelValidationException(
          'LocalizedText',
          entry.key,
          'unknown locale',
        );
      }
      final text = entry.value;
      if (text is! String) {
        throw ModelValidationException(
          'LocalizedText',
          entry.key,
          'expected text',
        );
      }
      values[locale] = text;
    }
    return LocalizedText(values);
  }

  /// Text per locale.
  final Map<ContentLocale, String> values;

  /// Text for [locale], or null if missing.
  String? operator [](ContentLocale locale) => values[locale];

  /// JSON form.
  Map<String, Object?> toJson() => {
    for (final locale in ContentLocale.values)
      if (values.containsKey(locale)) locale.wire: values[locale],
  };

  @override
  bool operator ==(Object other) {
    if (other is! LocalizedText || other.values.length != values.length) {
      return false;
    }
    for (final entry in values.entries) {
      if (other.values[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered(
    values.entries.map((e) => Object.hash(e.key, e.value)),
  );

  @override
  String toString() =>
      'LocalizedText(${values.keys.map((l) => l.wire).join(', ')})';
}
