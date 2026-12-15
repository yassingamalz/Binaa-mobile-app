import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Thrown when content cannot be played by a choice preset (missing tags,
/// too few items, a step without pictures). The content validator
/// (`benaa_content`) catches these before release; the host shows its
/// "activity unavailable" screen.
class ChoiceContentException implements Exception {
  /// Creates the exception.
  const ChoiceContentException(this.message);

  /// What is wrong, for logs (never shown to the child).
  final String message;

  @override
  String toString() => 'ChoiceContentException: $message';
}

/// One picture item of a content set (`content/shared/content-sets/`,
/// content-set.schema.json v1), with the label of the child's locale
/// (`content/<locale>/content-sets/`) if the host merged it.
@immutable
class ChoiceItem {
  /// Creates an item.
  ChoiceItem({
    required this.itemId,
    this.image,
    Map<String, String> tags = const {},
    this.label,
  }) : tags = Map<String, String>.unmodifiable(tags);

  /// Parses one entry of the shared content set's `items` list. Tags that
  /// are not strings are ignored.
  factory ChoiceItem.fromJson(Map<String, Object?> json) {
    final id = json['itemId'];
    if (id is! String || id.isEmpty) {
      throw const ChoiceContentException('item without itemId');
    }
    final tags = json['tags'];
    return ChoiceItem(
      itemId: id,
      image: json['image'] as String?,
      tags: {
        if (tags is Map<String, Object?>)
          for (final e in tags.entries)
            if (e.value is String) e.key: e.value! as String,
      },
    );
  }

  /// Item ID, unique in its content set (e.g. `apple`).
  final String itemId;

  /// Picture path relative to `content/` (e.g.
  /// `shared/images/starter/img_starter_apple.png`); resolved by the host.
  final String? image;

  /// Tags (e.g. `category: fruit`, `colour: red`).
  final Map<String, String> tags;

  /// Label in the child's locale, used only as the screen-reader label.
  final String? label;

  /// Copy with the locale label.
  ChoiceItem withLabel(String? label) =>
      ChoiceItem(itemId: itemId, image: image, tags: tags, label: label);

  @override
  bool operator ==(Object other) =>
      other is ChoiceItem &&
      other.itemId == itemId &&
      other.image == image &&
      other.label == label &&
      mapEquals(other.tags, tags);

  @override
  int get hashCode => Object.hash(itemId, image, label);

  @override
  String toString() => 'ChoiceItem($itemId)';
}

/// The parts of a content set a choice preset reads: items and category
/// pictures (content-set.schema.json v1).
@immutable
class ChoiceContentSet {
  /// Creates a content set.
  ChoiceContentSet({
    required this.contentSetId,
    required this.version,
    required List<ChoiceItem> items,
    List<ChoiceItem> categories = const [],
  }) : items = List<ChoiceItem>.unmodifiable(items),
       categories = List<ChoiceItem>.unmodifiable(categories);

  /// Parses the shared content-set JSON
  /// (`content/shared/content-sets/<CS-ID>.json`). [labels] is the locale
  /// file (`content/<locale>/content-sets/<CS-ID>.json`), optional; its
  /// labels become screen-reader labels.
  ///
  /// Categories become items with ID `category:<categoryId>` and the tag
  /// `category`, so the same picture hook shows them.
  factory ChoiceContentSet.fromJson(
    Map<String, Object?> json, {
    Map<String, Object?>? labels,
  }) {
    final id = json['contentSetId'];
    final version = json['version'];
    if (id is! String || version is! int) {
      throw const ChoiceContentException(
        'content set without contentSetId or version',
      );
    }
    String? labelOf(String section, String key) {
      final s = labels?[section];
      if (s is! Map<String, Object?>) return null;
      final entry = s[key];
      return entry is Map<String, Object?> ? entry['label'] as String? : null;
    }

    final items = [
      for (final raw in (json['items'] as List<Object?>? ?? const []))
        if (raw is Map<String, Object?>) ChoiceItem.fromJson(raw),
    ];
    final categories = <ChoiceItem>[
      for (final raw in (json['categories'] as List<Object?>? ?? const []))
        if (raw case {'categoryId': final String c})
          ChoiceItem(
            itemId: categoryItemId(c),
            image: raw['image'] as String?,
            tags: {'category': c},
            label: labelOf('categories', c),
          ),
    ];
    return ChoiceContentSet(
      contentSetId: id,
      version: version,
      items: [for (final i in items) i.withLabel(labelOf('items', i.itemId))],
      categories: categories,
    );
  }

  /// Item ID given to the picture of category [categoryId].
  static String categoryItemId(String categoryId) => 'category:$categoryId';

  /// Content set ID (e.g. `CS-STARTER-01`).
  final String contentSetId;

  /// Content set version.
  final int version;

  /// Items in file order.
  final List<ChoiceItem> items;

  /// Category pictures (see [ChoiceContentSet.fromJson]).
  final List<ChoiceItem> categories;

  /// Items whose tags contain every entry of [itemTags]
  /// (`contentRef.itemTags` of the activity).
  List<ChoiceItem> select(Map<String, String> itemTags) => [
    for (final item in items)
      if (itemTags.entries.every((t) => item.tags[t.key] == t.value)) item,
  ];
}

/// Builds the picture of [item] inside a child target of side [size].
///
/// Supplied by the host (the app resolves content paths to cached files);
/// engines never load files themselves (docs/12-architecture.md 5.2).
typedef ChoicePictureBuilder = Widget Function(
  BuildContext context,
  ChoiceItem item,
  double size,
);

/// Image provider hook of the host: the picture of [item], or null if it
/// is not available (then a neutral placeholder box is shown).
typedef ChoiceImageResolver = ImageProvider<Object>? Function(ChoiceItem item);

/// A [ChoicePictureBuilder] that shows the [ImageProvider] the host
/// resolves for each item (scaled to fit, no text), or a neutral
/// placeholder box from the design tokens if there is none.
ChoicePictureBuilder imageChoicePictures(ChoiceImageResolver resolve) =>
    (context, item, size) {
      final image = resolve(item);
      if (image == null) return ChoicePlaceholder(size: size);
      return Image(
        image: image,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) => ChoicePlaceholder(size: size),
      );
    };

/// Neutral placeholder for a missing picture (never ships: content with a
/// missing picture fails validation).
class ChoicePlaceholder extends StatelessWidget {
  /// Creates the placeholder.
  const ChoicePlaceholder({super.key, required this.size});

  /// Side of the target.
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    return SizedBox.square(
      dimension: size * 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.placeholder,
          borderRadius: BorderRadius.circular(size * 0.08),
        ),
      ),
    );
  }
}
