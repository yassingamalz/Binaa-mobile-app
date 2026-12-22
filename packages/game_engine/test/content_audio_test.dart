import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// BK-056: the optional per-locale `audio` object of a content item.
ContentSet _set(Object? audio, {bool include = true}) => ContentSet.fromJson({
  'contentSetId': 'CS-WORDS-99',
  'version': 1,
  'items': [
    {
      'itemId': 'fruit_apple',
      'visual': {'kind': 'shape', 'shape': 'circle', 'color': 'purple'},
      'label': 'fruit_apple',
      'audio': ?(include ? audio : null),
    },
  ],
});

void main() {
  test('items without audio keep parsing, with an empty map', () {
    expect(_set(null, include: false).item('fruit_apple').audio, isEmpty);
    expect(_set(null).item('fruit_apple').audio, isEmpty);
  });

  test('audio is read per locale; null values are skipped', () {
    final both = _set({
      'ar': 'ar/audio/words/fruit_apple.mp3',
      'en': 'en/audio/words/fruit_apple.mp3',
    }).item('fruit_apple');
    expect(both.audio, {
      ContentLocale.ar: 'ar/audio/words/fruit_apple.mp3',
      ContentLocale.en: 'en/audio/words/fruit_apple.mp3',
    });
    final arOnly = _set({'ar': 'ar/audio/words/fruit_apple.mp3', 'en': null})
        .item('fruit_apple');
    expect(arOnly.audio.keys, [ContentLocale.ar]);
  });

  test('a bad audio object is refused with its path', () {
    expect(
      () => _set('ar/audio/words/fruit_apple.mp3'),
      throwsA(isA<ActivityDataException>()),
    );
    expect(
      () => _set({'fr': 'fr/audio/x.mp3'}),
      throwsA(
        isA<ActivityDataException>().having(
          (e) => e.path,
          'path',
          'items[0].audio.fr',
        ),
      ),
    );
    expect(
      () => _set({'ar': 7}),
      throwsA(
        isA<ActivityDataException>().having(
          (e) => e.path,
          'path',
          'items[0].audio.ar',
        ),
      ),
    );
  });

  test('play area props default to sound on and no replay', () {
    final props = PlayAreaProps(
      trial: const _T(),
      phase: RunnerPhase.play,
      hintLevel: 0,
      wrongOptionId: null,
      content: _set(null),
      strings: ContentStrings(ContentLocale.ar, const {}),
      addressee: Addressee.boy,
      onChoose: (_) {},
      targetSize: 100,
    );
    expect(props.soundOn, isTrue);
    expect(props.onReplayPrompt, isNull);
  });
}

class _T extends Trial {
  const _T();

  @override
  String get itemId => 'fruit_apple';
}
