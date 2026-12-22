// BK-060: the content bundle reader (tool/content/BUNDLE_FORMAT.md).
import 'dart:convert';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

const _sha = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Map<String, Object?> _activity() => {
  'schemaVersion': 1,
  'activityId': 'ACT-TEST-0001',
  'version': 3,
  'engineId': 'ENG.TEST_PICK',
  'locales': ['ar', 'en'],
  'domain': 'VIS',
  'targetSkills': {'primary': 'VIS.DSC', 'secondary': <String>[]},
  'instructions': {
    'ar': {'text': 'instruction'},
    'en': {'text': 'instruction'},
  },
  'questionCount': 2,
  'engineParams': <String, Object?>{},
  'contentRef': {'contentSetId': 'CS-TEST-01'},
  'review': {'status': 'approved'},
};

Map<String, Object?> _contentSet() => {
  'contentSetId': 'CS-TEST-01',
  'version': 1,
  'items': [
    {
      'itemId': 'apple',
      'visual': {'kind': 'image', 'image': 'shared/images/apple.webp'},
      'label': 'apple',
    },
  ],
};

/// A valid bundle; [edit] changes it before it is parsed.
Map<String, Object?> _bundle() => {
  'bundleFormat': 1,
  'activityId': 'ACT-TEST-0001',
  'version': 3,
  'configSha256': _sha,
  'activity': _activity(),
  'contentSet': _contentSet(),
  'texts': {
    'ar': {
      'activity': {
        'title': 'عنوان',
        'instruction': {'boy': 'اختر', 'girl': 'اختاري'},
        // Same key as an item: the activity text wins.
        'apple': 'تفاحة النشاط',
      },
      'contentSet': {'apple': 'تفاحة'},
    },
    'en': {
      'activity': {'title': 'Title', 'instruction': 'Choose'},
      'contentSet': {'apple': 'Apple'},
    },
  },
  'assets': [
    {
      'file': 'shared/images/apple.webp',
      'storagePath': 'global/$_sha.webp',
      'kind': 'image',
      'locale': null,
      'bytes': 1234,
      'sha256': _sha,
      'widthPx': 512,
      'heightPx': 512,
      'audioOrigin': null,
      'origin': 'test',
      'licence': 'test',
      'aiGenerated': true,
    },
  ],
};

/// Path of the error [bundle] raises.
String _errorPath(Map<String, Object?> bundle) {
  try {
    ActivityBundle.fromJson(bundle);
  } on ActivityDataException catch (e) {
    return e.path;
  }
  fail('no ActivityDataException');
}

Map<String, Object?> _obj(Object? v) => v! as Map<String, Object?>;

void main() {
  test('a valid bundle gives config, content and merged texts', () {
    final b = ActivityBundle.fromJson(_bundle());
    expect(b.config.activityId.value, 'ACT-TEST-0001');
    expect(b.config.version, 3);
    expect(b.content.items.single.itemId, 'apple');
    expect(b.strings.keys, unorderedEquals(ContentLocale.values));
    final ar = b.strings[ContentLocale.ar]!;
    expect(ar.text('title'), 'عنوان');
    expect(ar.text('instruction', addressee: Addressee.girl), 'اختاري');
    expect(ar.text('apple'), 'تفاحة النشاط', reason: 'activity on top');
    expect(b.stringsFor(ContentLocale.en).text('apple'), 'Apple');
    expect(b.configSha256, _sha);
    expect(b.assets.single.kind, 'image');
    expect(b.assets.single.locale, isNull);
  });

  test('merge rule matches the app loader: set texts, then activity', () {
    final s = mergeContentStrings(
      ContentLocale.en,
      contentSetTexts: {'a': 'set', 'b': 'set'},
      activityTexts: {'a': 'activity'},
    );
    expect(s.text('a'), 'activity');
    expect(s.text('b'), 'set');
  });

  test('parse reads the file text', () {
    final b = ActivityBundle.parse(jsonEncode(_bundle()));
    expect(b.config.questionCount, 2);
    expect(
      () => ActivityBundle.parse('{'),
      throwsA(isA<ActivityDataException>()),
    );
  });

  group('refuses with the field path', () {
    test('another bundle format', () {
      expect(_errorPath(_bundle()..['bundleFormat'] = 2), 'bundleFormat');
      expect(_errorPath(_bundle()..remove('bundleFormat')), 'bundleFormat');
    });

    test('activityId or version not those of the activity', () {
      expect(
        _errorPath(_bundle()..['activityId'] = 'ACT-OTHER-0001'),
        'activityId',
      );
      expect(_errorPath(_bundle()..['version'] = 4), 'version');
    });

    test('a bad configSha256', () {
      expect(_errorPath(_bundle()..['configSha256'] = 'abc'), 'configSha256');
    });

    test('a wrong field of the activity, prefixed', () {
      final b = _bundle();
      _obj(b['activity'])['questionCount'] = 0;
      expect(_errorPath(b), 'activity.questionCount');
      expect(_errorPath(_bundle()..remove('activity')), 'activity');
    });

    test('a wrong content set, prefixed, or of another ID', () {
      final b = _bundle();
      _obj(b['contentSet'])['items'] = <Object?>[];
      expect(_errorPath(b), 'contentSet.items');
      final other = _bundle();
      _obj(other['contentSet'])['contentSetId'] = 'CS-OTHER-01';
      expect(_errorPath(other), 'contentSet.contentSetId');
    });

    test('texts missing for a declared locale', () {
      final b = _bundle();
      _obj(b['texts']).remove('en');
      expect(_errorPath(b), 'texts.en');
      final noActivity = _bundle();
      _obj(_obj(noActivity['texts'])['ar']).remove('activity');
      expect(_errorPath(noActivity), 'texts.ar.activity');
    });

    test('texts of a locale the activity does not declare', () {
      final b = _bundle();
      _obj(b['activity'])['locales'] = ['ar'];
      _obj(_obj(b['activity'])['instructions']).remove('en');
      expect(_errorPath(b), 'texts.en');
    });

    test('a text that is not a string or {boy, girl}', () {
      final b = _bundle();
      _obj(_obj(_obj(b['texts'])['ar'])['activity'])['title'] = 3;
      expect(_errorPath(b), 'texts.ar.title');
    });

    test('an asset of an unknown kind or without its fields', () {
      final b = _bundle();
      _obj((b['assets']! as List).first)['kind'] = 'video';
      expect(_errorPath(b), 'assets[0].kind');
      final noBytes = _bundle();
      _obj((noBytes['assets']! as List).first).remove('bytes');
      expect(_errorPath(noBytes), 'assets[0].bytes');
      expect(_errorPath(_bundle()..remove('assets')), 'assets');
    });
  });
}
