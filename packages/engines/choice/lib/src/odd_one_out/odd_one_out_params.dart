import 'package:flutter/foundation.dart';

import '../choice_content.dart';

/// What the odd item differs in (`engineParams.basis`, docs/04 4.2 #2).
/// The value names the content tag that is compared.
enum OddOneOutBasis {
  /// Perceptual: colour tag.
  colour('colour'),

  /// Perceptual: shape tag.
  shape('shape'),

  /// Perceptual: size tag.
  size('size'),

  /// Perceptual: orientation tag.
  orientation('orientation'),

  /// Conceptual: category tag.
  category('category'),

  /// Conceptual: function tag.
  function('function');

  const OddOneOutBasis(this.wire);

  /// Value in `engineParams` and the content tag key.
  final String wire;

  /// Basis for [wire], or null.
  static OddOneOutBasis? fromWire(Object? wire) {
    for (final b in values) {
      if (b.wire == wire) return b;
    }
    return null;
  }
}

/// `engineParams` of `ENG.ODD_ONE_OUT`, read strictly as the schema
/// `packages/content/schemas/v1/engine-params/ENG.ODD_ONE_OUT.schema.json`
/// says: every key required, no extra keys, no default values
/// (NFR-CONT-06).
@immutable
class OddOneOutParams {
  /// Creates parameters. Throws [ChoiceContentException] if
  /// [itemsPerTrial] is below [minItemsPerTrial].
  OddOneOutParams({
    required this.itemsPerTrial,
    required this.basis,
    required this.askWhy,
  }) {
    if (itemsPerTrial < minItemsPerTrial) {
      throw ChoiceContentException(
        'itemsPerTrial must be >= $minItemsPerTrial (got $itemsPerTrial)',
      );
    }
  }

  /// Parses `engineParams`. Throws [ChoiceContentException] for a missing,
  /// extra or wrongly typed key.
  factory OddOneOutParams.fromJson(Map<String, Object?> json) {
    final extra = json.keys.where((k) => !keys.contains(k)).toList();
    if (extra.isNotEmpty) {
      throw ChoiceContentException('unknown engineParams: ${extra.join(', ')}');
    }
    final items = json['itemsPerTrial'];
    final basis = OddOneOutBasis.fromWire(json['basis']);
    final askWhy = json['askWhy'];
    if (items is! int) {
      throw const ChoiceContentException('itemsPerTrial must be an integer');
    }
    if (basis == null) {
      throw ChoiceContentException('unknown basis ${json['basis']}');
    }
    if (askWhy is! bool) {
      throw const ChoiceContentException('askWhy must be a boolean');
    }
    return OddOneOutParams(itemsPerTrial: items, basis: basis, askWhy: askWhy);
  }

  /// Structural minimum: an odd item needs at least two items that belong
  /// together (not a clinical value).
  static const int minItemsPerTrial = 3;

  /// Every key of the schema (all required).
  static const List<String> keys = ['itemsPerTrial', 'basis', 'askWhy'];

  /// Items shown per trial, odd item included.
  final int itemsPerTrial;

  /// What the odd item differs in.
  final OddOneOutBasis basis;

  /// Second step: pick the picture of the reason.
  final bool askWhy;

  /// JSON form (same keys as the schema).
  Map<String, Object?> toJson() => {
    'itemsPerTrial': itemsPerTrial,
    'basis': basis.wire,
    'askWhy': askWhy,
  };
}
