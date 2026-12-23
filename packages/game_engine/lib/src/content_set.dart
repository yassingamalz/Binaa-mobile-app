/// Content set of docs/04-game-engine-catalog.md §2.3 and the per-locale
/// content strings of D17. No Flutter imports.
library;

import 'package:binaa_core_models/binaa_core_models.dart';

import 'drawing.dart';
import 'json_reader.dart';

/// Shapes the engines can draw in code (D71 "Both": drawn shapes now,
/// pictures from asset requests later).
enum DrawnShape { circle, square, triangle, star, heart, diamond }

/// Colours of drawn items. The values are colour roles: the design system
/// gives each one a colour per mode (`BinaaPlayPalette`).
enum ItemColor { purple, orange, green, blue, magenta, yellow }

/// How an item looks.
sealed class ItemVisual {
  const ItemVisual();

  factory ItemVisual.fromJson(JsonFields r) {
    final kind = r.string('kind');
    return switch (kind) {
      'shape' => ShapeVisual(
        shape: r.field('shape', (v) => _enumByName(DrawnShape.values, v)),
        color: r.field('color', (v) => _enumByName(ItemColor.values, v)),
      ),
      'image' => ImageVisual(r.string('image')),
      'drawing' => DrawingVisual(Drawing.fromJson(r)),
      _ => throw r.error('kind', 'expected "shape", "image" or "drawing"'),
    };
  }
}

/// A shape drawn in code.
class ShapeVisual extends ItemVisual {
  const ShapeVisual({required this.shape, required this.color});

  final DrawnShape shape;
  final ItemColor color;
}

/// A picture of the content bundle (requested in ASSET_REQUESTS.md). A
/// missing file shows the labelled placeholder (development only).
class ImageVisual extends ItemVisual {
  const ImageVisual(this.path);

  /// Path inside the content bundle, e.g. `shared/images/apple.png`.
  final String path;
}

/// A picture made of named parts, drawn in code from the content set
/// (BK-130): each part can be coloured or put in place on its own.
class DrawingVisual extends ItemVisual {
  const DrawingVisual(this.drawing);

  final Drawing drawing;
}

/// One content item.
class ContentItem {
  const ContentItem({
    required this.itemId,
    required this.visual,
    required this.labelKey,
    this.tags = const {},
    this.audio = const {},
  });

  final String itemId;
  final ItemVisual visual;

  /// Key of the item's name in the content strings (screen readers, hints).
  final String labelKey;

  /// Tags that drive the engine logic (category, colour, shape …).
  final Map<String, String> tags;

  /// Spoken word of the item per locale (BK-056), relative to the content
  /// bundle, e.g. `ar/audio/words/fruit_apple.mp3`. Empty when the item
  /// has no recording; a locale without a file is left out.
  final Map<ContentLocale, String> audio;

  /// True when the item has all [wanted] tag values.
  bool matches(Map<String, String> wanted) =>
      wanted.entries.every((e) => tags[e.key] == e.value);
}

/// A versioned set of items.
class ContentSet {
  ContentSet({
    required this.contentSetId,
    required this.version,
    required List<ContentItem> items,
  }) : items = List.unmodifiable(items),
       _byId = {for (final i in items) i.itemId: i};

  final ContentSetId contentSetId;
  final int version;
  final List<ContentItem> items;
  final Map<String, ContentItem> _byId;

  ContentItem item(String itemId) =>
      _byId[itemId] ?? (throw StateError('unknown item $itemId'));

  factory ContentSet.fromJson(Object? json) {
    final r = JsonFields(json, '');
    final raw = r.list('items', minLength: 1);
    final items = <ContentItem>[];
    final seen = <String>{};
    for (var i = 0; i < raw.length; i++) {
      final f = JsonFields(raw[i], 'items[$i]');
      final id = f.string('itemId');
      if (!seen.add(id)) throw f.error('itemId', 'duplicate item $id');
      items.add(
        ContentItem(
          itemId: id,
          visual: ItemVisual.fromJson(f.object('visual')),
          labelKey: f.string('label'),
          tags: Map.unmodifiable(f.stringMap('tags')),
          audio: _audio(f),
        ),
      );
    }
    return ContentSet(
      contentSetId: r.field('contentSetId', (v) => ContentSetId(_text(v))),
      version: r.integer('version', min: 1),
      items: items,
    );
  }
}

/// Child the text is addressed to: Arabic verbs and adjectives change
/// (D70: «اختر» / «اختاري»).
enum Addressee { boy, girl }

/// The text of one locale's content (`content/<locale>/strings.json`).
/// A value is a string, or `{ "boy": …, "girl": … }` when it changes
/// with the child.
class ContentStrings {
  ContentStrings(this.locale, Map<String, Object> values)
    : _values = Map.unmodifiable(values);

  final ContentLocale locale;
  final Map<String, Object> _values;

  bool has(String key) => _values.containsKey(key);

  Iterable<String> get keys => _values.keys;

  /// Text of [key] for [addressee].
  String text(String key, {Addressee addressee = Addressee.boy}) {
    final v = _values[key];
    return switch (v) {
      final String s => s,
      final Map<String, String> m =>
        m[addressee.name] ?? m[Addressee.boy.name]!,
      _ => throw StateError('missing content string $key ($locale)'),
    };
  }

  factory ContentStrings.fromJson(ContentLocale locale, Object? json) {
    final r = JsonFields(json, '');
    final values = <String, Object>{};
    for (final e in r.raw.entries) {
      final v = e.value;
      if (v is String && v.trim().isNotEmpty) {
        values[e.key] = v;
      } else if (v is Map) {
        final f = JsonFields(v, e.key);
        values[e.key] = {'boy': f.string('boy'), 'girl': f.string('girl')};
      } else {
        throw ActivityDataException(e.key, 'expected text or {boy, girl}');
      }
    }
    return ContentStrings(locale, values);
  }
}

/// The optional `audio` object of an item: `{ "ar": path, "en": path }`,
/// each value a bundle path or null.
Map<ContentLocale, String> _audio(JsonFields item) {
  final o = item.optObject('audio');
  if (o == null) return const {};
  final audio = <ContentLocale, String>{};
  for (final e in o.raw.entries) {
    final locale = o.field(e.key, (_) => ContentLocale.fromWire(e.key));
    final path = o.optString(e.key);
    if (path != null) audio[locale] = path;
  }
  return Map.unmodifiable(audio);
}

T _enumByName<T extends Enum>(List<T> values, Object? v) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  throw 'expected one of ${values.map((e) => e.name).join(', ')}';
}

String _text(Object? v) => v is String ? v : throw 'expected a string';
