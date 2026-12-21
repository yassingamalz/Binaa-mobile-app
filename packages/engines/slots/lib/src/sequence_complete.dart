import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';

/// Parameters of ENG.SEQUENCE_COMPLETE (`engineParams`).
typedef SequenceCompleteParams = ({
  String pattern,
  String patternBy,
  int visibleLength,
  int optionsCount,
});

/// ENG.SEQUENCE_COMPLETE (catalog §4.2 #3, family F3 Slots, BK-084): a
/// row of pictures repeats a pattern (AB AB …) from the start edge; the
/// last place is empty and the child chooses what comes next.
///
/// First mode: `sequenceType` `pattern`, `missingPositions` `last`,
/// `answerMode` `tapOption`. Drag-into-slot and other sequence types are
/// rejected as not supported yet.
class SequenceCompletePreset extends ChoiceBoardPreset {
  const SequenceCompletePreset();

  static final EngineId id = EngineId('ENG.SEQUENCE_COMPLETE');

  /// The chosen picture does not continue the pattern (catalog §4.2 #3).
  /// `wrong_position` belongs to the drag mode, not built yet.
  static const String wrongElement = 'wrong_element';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('COG.SEQ'), SkillId('COG.LOG')};

  static const _patterns = {'AB', 'ABB', 'AAB', 'ABC'};

  /// `engineParams`: `pattern` (`AB`, `ABB`, `AAB` or `ABC`), `patternBy`
  /// (the tag whose values differ between A, B and C, e.g. `shape`),
  /// `visibleLength` (pictures shown, the empty place included, 4–8),
  /// `optionsCount` (2–4).
  static SequenceCompleteParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final type = r.optString('sequenceType') ?? 'pattern';
    if (type != 'pattern') {
      throw r.error(
        'sequenceType',
        'sequenceType "$type" is not supported yet',
      );
    }
    final missing = r.optString('missingPositions') ?? 'last';
    if (missing != 'last') {
      throw r.error(
        'missingPositions',
        'missingPositions "$missing" is not supported yet',
      );
    }
    final mode = r.optString('answerMode') ?? 'tapOption';
    if (mode != 'tapOption') {
      throw r.error('answerMode', 'answerMode "$mode" is not supported yet');
    }
    final pattern = r.string('pattern');
    if (!_patterns.contains(pattern)) {
      throw r.error('pattern', 'expected one of ${_patterns.join(', ')}');
    }
    final visible = r.integer('visibleLength', min: 4, max: 8);
    if (visible <= pattern.length) {
      throw r.error(
        'visibleLength',
        'must be longer than the pattern (${pattern.length})',
      );
    }
    return (
      pattern: pattern,
      patternBy: r.string('patternBy'),
      visibleLength: visible,
      optionsCount: r.integer('optionsCount', min: 2, max: 4),
    );
  }

  /// One item per value of [SequenceCompleteParams.patternBy], from the
  /// items of `contentRef.itemTags`, in content order.
  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    String by,
  ) {
    final seen = <String>{};
    return [
      for (final item in content.items)
        if (item.matches(config.contentRef.itemTags) &&
            item.tags.containsKey(by) &&
            seen.add(item.tags[by]!))
          item,
    ];
  }

  static int _letters(String pattern) => pattern.split('').toSet().length;

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content, p.patternBy);
    final need = max(_letters(p.pattern), p.optionsCount);
    if (pool.length < need) {
      throw ActivityDataException(
        'engineParams.patternBy',
        'expected items with at least $need different "${p.patternBy}" '
            'values, found ${pool.length}',
      );
    }
  }

  @override
  List<ChoiceBoardTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.patternBy);
    final letters = _letters(p.pattern);
    final trials = <ChoiceBoardTrial>[];
    String? last;
    for (var t = 0; t < config.questionCount; t++) {
      final picked = pool.toList()..shuffle(random);
      // A new A each trial when the pool allows it.
      if (picked.first.itemId == last && picked.length > letters) {
        picked.add(picked.removeAt(0));
      }
      final units = picked.take(letters).toList();
      last = units.first.itemId;
      String at(int i) =>
          units[p.pattern.codeUnitAt(i % p.pattern.length) - 65].itemId;
      final row = [for (var i = 0; i < p.visibleLength; i++) at(i)];
      final answer = row.removeLast();
      // Options: the answer, the other letters of the pattern first (the
      // tempting ones), then other items.
      final others = [
        for (final u in units)
          if (u.itemId != answer) u.itemId,
        for (final i in picked.skip(letters)) i.itemId,
      ];
      final ids = [answer, ...others.take(p.optionsCount - 1)]..shuffle(random);
      final options = [
        for (var i = 0; i < ids.length; i++)
          ChoiceCard('t${t}_o$i', ItemFace(ids[i])),
      ];
      trials.add(
        ChoiceBoardTrial(
          itemId: answer,
          options: options,
          answerOptionId: options[ids.indexOf(answer)].optionId,
          stimulus: [for (final id in row) ItemFace(id), const CoveredFace()],
          defaultErrorType: wrongElement,
        ),
      );
    }
    return trials;
  }
}
