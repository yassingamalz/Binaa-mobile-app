/// Content bundle reader (BK-060, `tool/content/BUNDLE_FORMAT.md`): one
/// published activity version with its config, content set, the texts of
/// every declared locale and the list of asset files. The device plays a
/// bundle with the same rules as the bundled content (docs/12 §8.4
/// "device" step). No Flutter imports.
library;

import 'dart:convert';

import 'package:benaa_core_models/benaa_core_models.dart';

import 'activity_config.dart';
import 'content_set.dart';
import 'json_reader.dart';

/// Bundle format this framework reads (`bundleFormat`).
const int activityBundleFormat = 1;

/// The texts of one locale as the app loader builds them: the content-set
/// texts (item names), then the activity texts on top, so an activity key
/// wins over an item key with the same name.
ContentStrings mergeContentStrings(
  ContentLocale locale, {
  required Map<String, Object?> contentSetTexts,
  required Map<String, Object?> activityTexts,
}) => ContentStrings.fromJson(locale, {...contentSetTexts, ...activityTexts});

/// One file of the bundle's `assets` list.
class BundleAsset {
  const BundleAsset({
    required this.file,
    required this.storagePath,
    required this.kind,
    required this.locale,
    required this.bytes,
    required this.sha256,
  });

  /// Path inside `content/`, e.g. `shared/images/fruit/apple_red.webp`.
  final String file;

  /// Path in storage, `global/<sha256>.<ext>`.
  final String storagePath;

  /// `image` or `audio`.
  final String kind;

  /// Null for `shared/…` files.
  final ContentLocale? locale;
  final int bytes;
  final String sha256;

  static const Set<String> kinds = {'image', 'audio'};

  factory BundleAsset.fromJson(JsonFields r) {
    final kind = r.string('kind');
    if (!kinds.contains(kind)) {
      throw r.error('kind', 'expected "image" or "audio"');
    }
    final locale = r.optString('locale');
    return BundleAsset(
      file: r.string('file'),
      storagePath: r.string('storagePath'),
      kind: kind,
      locale: locale == null
          ? null
          : r.field('locale', (_) => ContentLocale.fromWire(locale)),
      bytes: r.integer('bytes', min: 0),
      sha256: r.field('sha256', _hex64),
    );
  }
}

/// A parsed and checked content bundle.
class ActivityBundle {
  ActivityBundle({
    required this.config,
    required this.content,
    required Map<ContentLocale, ContentStrings> strings,
    required this.configSha256,
    required List<BundleAsset> assets,
  }) : strings = Map.unmodifiable(strings),
       assets = List.unmodifiable(assets);

  final ActivityConfig config;
  final ContentSet content;

  /// Texts per locale, one entry for each of `config.locales`.
  final Map<ContentLocale, ContentStrings> strings;

  /// `configSha256` of the bundle (not recomputed here).
  final String configSha256;
  final List<BundleAsset> assets;

  /// Texts of [locale], or of the first locale the activity has.
  ContentStrings stringsFor(ContentLocale locale) =>
      strings[locale] ?? strings[config.locales.first]!;

  /// Parses the text of a bundle file.
  factory ActivityBundle.parse(String source) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException catch (e) {
      throw ActivityDataException(r'$', 'not JSON: ${e.message}');
    }
    return ActivityBundle.fromJson(json);
  }

  /// Parses [json] (one bundle). Throws [ActivityDataException] with the
  /// path of the first wrong field; fields of the embedded files get the
  /// prefix of their bundle key (`activity.questionCount`,
  /// `texts.ar.activity.title`).
  factory ActivityBundle.fromJson(Object? json) {
    final r = JsonFields(json, '');
    final format = r.integer('bundleFormat', min: 1);
    if (format != activityBundleFormat) {
      throw r.error(
        'bundleFormat',
        'this app reads bundle format $activityBundleFormat',
      );
    }
    final config = _nested(
      'activity',
      () => ActivityConfig.fromJson(r.object('activity').raw),
    );
    final activityId = r.string('activityId');
    if (activityId != config.activityId.value) {
      throw r.error(
        'activityId',
        'does not match activity.activityId ${config.activityId}',
      );
    }
    final version = r.integer('version', min: 1);
    if (version != config.version) {
      throw r.error(
        'version',
        'does not match activity.version ${config.version}',
      );
    }
    final configSha256 = r.field('configSha256', _hex64);
    final content = _nested(
      'contentSet',
      () => ContentSet.fromJson(r.object('contentSet').raw),
    );
    if (content.contentSetId != config.contentRef.contentSetId) {
      throw ActivityDataException(
        'contentSet.contentSetId',
        'does not match activity.contentRef.contentSetId '
            '${config.contentRef.contentSetId}',
      );
    }
    final texts = r.object('texts');
    final wanted = {for (final l in config.locales) l.wire};
    for (final key in texts.raw.keys) {
      if (!wanted.contains(key)) {
        throw texts.error(key, 'locale not declared in activity.locales');
      }
    }
    final strings = <ContentLocale, ContentStrings>{};
    for (final locale in config.locales) {
      final t = texts.object(locale.wire);
      final activityTexts = t.object('activity').raw;
      final setTexts = t.object('contentSet').raw;
      strings[locale] = _nested(
        t.prefix,
        () => mergeContentStrings(
          locale,
          contentSetTexts: setTexts,
          activityTexts: activityTexts,
        ),
      );
    }
    final rawAssets = r.list('assets');
    final assets = [
      for (var i = 0; i < rawAssets.length; i++)
        BundleAsset.fromJson(JsonFields(rawAssets[i], 'assets[$i]')),
    ];
    return ActivityBundle(
      config: config,
      content: content,
      strings: strings,
      configSha256: configSha256,
      assets: assets,
    );
  }
}

/// Runs [parse] and puts [prefix] in front of the path of its error.
T _nested<T>(String prefix, T Function() parse) {
  try {
    return parse();
  } on ActivityDataException catch (e) {
    if (e.path.startsWith('$prefix.') || e.path == prefix) rethrow;
    final path = e.path == r'$' ? prefix : '$prefix.${e.path}';
    throw ActivityDataException(path, e.message);
  }
}

final RegExp _hex64Pattern = RegExp(r'^[0-9a-f]{64}$');

String _hex64(Object? v) => v is String && _hex64Pattern.hasMatch(v)
    ? v
    : throw 'expected 64 lowercase hex digits';
