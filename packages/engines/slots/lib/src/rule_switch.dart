import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'category_sort.dart';

/// One trial of ENG.RULE_SWITCH: a category-sort trial that also knows
/// the rule in force and the bin of the rule before.
class RuleSwitchTrial extends CategorySortTrial {
  const RuleSwitchTrial({
    required super.sortItemId,
    required super.bins,
    required super.rightOptionId,
    required this.rule,
    required this.ruleLabelKey,
    required this.ruleIndex,
    this.oldRuleOptionId,
  });

  /// Tag the child sorts by now, e.g. `color`.
  final String rule;

  /// Text key of the rule cue shown above the bins.
  final String ruleLabelKey;

  /// 0 before the switch, 1 after it.
  final int ruleIndex;

  /// After the switch: the bin the item belongs in under the first rule
  /// (a choice of it is `perseveration`). Null before the switch.
  final String? oldRuleOptionId;
}

/// Parameters of ENG.RULE_SWITCH (`engineParams`).
typedef RuleSwitchParams = ({
  List<String> rules,
  List<String> binSamples,
  int switchAfter,
  Map<String, String> ruleLabels,
});

/// ENG.RULE_SWITCH — gap draft #26 (BK-086), attention shifting
/// (ATT.SHF). A two-bin category sort whose rule changes inside the
/// activity: first by the first rule (e.g. colour), then by the second
/// (e.g. shape). Each bin shows one sample that has a value on both
/// rules; every sort item belongs in one bin by the first rule and in the
/// other by the second, so keeping the old rule shows as
/// `perseveration`.
///
/// D29: gap engines come after the pilot, with the clinical owner's
/// approval; until then this preset is registered only with
/// `gapDrafts: true` and its activities stay review status `draft`
/// [pending D6].
class RuleSwitchPreset extends EnginePreset<RuleSwitchTrial> {
  const RuleSwitchPreset();

  static final EngineId id = EngineId('ENG.RULE_SWITCH');

  /// The item went into the wrong bin by both rules (or before the
  /// switch).
  static const String wrongBin = CategorySortPreset.wrongBin;

  /// After the switch, the item went into its bin by the old rule.
  static const String perseveration = 'perseveration';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F3_SLOTS';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('ATT.SHF')};

  /// `engineParams`:
  /// - `rules`: two tag keys, the first rule then the second, e.g.
  ///   `["color", "shape"]`.
  /// - `binSamples`: two item IDs, the sample of each bin; they differ on
  ///   both rules.
  /// - `switchAfter`: trials by the first rule before the switch (1–10,
  ///   below `questionCount`).
  /// - `ruleLabels`: rule → text key of the rule cue.
  static RuleSwitchParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final rules = _strings(r, 'rules');
    if (rules[0] == rules[1]) {
      throw ActivityDataException(
        '${r.path('rules')}[1]',
        'the two rules must differ',
      );
    }
    final samples = _strings(r, 'binSamples');
    if (samples[0] == samples[1]) {
      throw ActivityDataException(
        '${r.path('binSamples')}[1]',
        'the two bins need different samples',
      );
    }
    final switchAfter = r.integer('switchAfter', min: 1, max: 10);
    if (switchAfter >= config.questionCount) {
      throw r.error('switchAfter', 'must be smaller than questionCount');
    }
    final labels = r.stringMap('ruleLabels');
    for (final rule in rules) {
      if (!labels.containsKey(rule)) {
        throw r.error('ruleLabels', 'expected a label for rule "$rule"');
      }
    }
    return (
      rules: rules,
      binSamples: samples,
      switchAfter: switchAfter,
      ruleLabels: Map.unmodifiable(labels),
    );
  }

  static List<String> _strings(JsonFields r, String key) {
    final raw = r.list(key);
    if (raw.length != 2) throw r.error(key, 'expected exactly 2 values');
    return [
      for (var i = 0; i < 2; i++)
        if (raw[i] is String && (raw[i]! as String).trim().isNotEmpty)
          raw[i]! as String
        else
          throw ActivityDataException(
            '${r.path(key)}[$i]',
            'expected a non-empty string',
          ),
    ];
  }

  /// The bin index of [item] under [rule], or null when it fits no bin.
  static int? _binOf(ContentItem item, String rule, List<ContentItem> samples) {
    final v = item.tags[rule];
    if (v == null) return null;
    final i = samples.indexWhere((s) => s.tags[rule] == v);
    return i < 0 ? null : i;
  }

  /// Sort items: they fit one bin by each rule, a different bin each time.
  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    RuleSwitchParams p,
    List<ContentItem> samples,
  ) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags) &&
          !p.binSamples.contains(item.itemId))
        if (_binOf(item, p.rules[0], samples) case final a?)
          if (_binOf(item, p.rules[1], samples) case final b? when a != b) item,
  ];

  static List<ContentItem> _samples(ContentSet content, RuleSwitchParams p) {
    final ids = {for (final i in content.items) i.itemId};
    return [
      for (var i = 0; i < 2; i++)
        if (ids.contains(p.binSamples[i]))
          content.item(p.binSamples[i])
        else
          throw ActivityDataException(
            'engineParams.binSamples[$i]',
            'no item "${p.binSamples[i]}" in ${content.contentSetId}',
          ),
    ];
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final samples = _samples(content, p);
    for (final rule in p.rules) {
      final a = samples[0].tags[rule];
      final b = samples[1].tags[rule];
      if (a == null || b == null || a == b) {
        throw ActivityDataException(
          'engineParams.binSamples',
          'the samples need different "$rule" values',
        );
      }
    }
    if (_pool(config, content, p, samples).isEmpty) {
      throw ActivityDataException(
        'contentRef.itemTags',
        'no item fits one bin by "${p.rules[0]}" and the other by '
            '"${p.rules[1]}"',
      );
    }
  }

  @override
  List<RuleSwitchTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final samples = _samples(content, p);
    final pool = _pool(config, content, p, samples);
    final trials = <RuleSwitchTrial>[];
    String? last;
    for (var t = 0; t < config.questionCount; t++) {
      final ruleIndex = t < p.switchAfter ? 0 : 1;
      final rule = p.rules[ruleIndex];
      final fresh = [
        for (final i in pool)
          if (i.itemId != last) i,
      ];
      final from = fresh.isEmpty ? pool : fresh;
      final item = from[random.nextInt(from.length)];
      last = item.itemId;
      final bins = [
        for (var b = 0; b < 2; b++)
          SortBin(
            optionId: 't${t}_b$b',
            value: samples[b].tags[rule]!,
            sampleItemId: samples[b].itemId,
          ),
      ];
      final right = _binOf(item, rule, samples)!;
      final old = _binOf(item, p.rules[0], samples)!;
      trials.add(
        RuleSwitchTrial(
          sortItemId: item.itemId,
          bins: List.unmodifiable(bins),
          rightOptionId: bins[right].optionId,
          rule: rule,
          ruleLabelKey: p.ruleLabels[rule]!,
          ruleIndex: ruleIndex,
          oldRuleOptionId: ruleIndex == 1 ? bins[old].optionId : null,
        ),
      );
    }
    return trials;
  }

  @override
  TrialResponse evaluate(RuleSwitchTrial trial, String optionId) {
    if (optionId == trial.rightOptionId) return const TrialResponse.correct();
    if (optionId == trial.oldRuleOptionId) {
      return const TrialResponse.incorrect(perseveration);
    }
    return const TrialResponse.incorrect(wrongBin);
  }

  @override
  String answerOf(RuleSwitchTrial trial) => trial.rightOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      RuleSwitchPlayArea(props: props);
}

/// The rule cue chip ("by colour", "by shape") above the category-sort
/// board. The chip changes when the rule changes.
class RuleSwitchPlayArea extends StatelessWidget {
  const RuleSwitchPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as RuleSwitchTrial;
    final key = trial.ruleLabelKey;
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final chip = min(area.height * 0.18, props.targetSize * 0.42);
        final gap = max(6.0, props.targetSize * 0.12);
        return Column(
          children: [
            if (props.strings.has(key) && chip > 0) ...[
              PromptChip(
                key: Key('ruleCue_${trial.rule}'),
                text: props.strings.text(key, addressee: props.addressee),
                height: chip,
                maxWidth: area.width,
              ),
              SizedBox(height: gap),
            ],
            Expanded(child: CategorySortPlayArea(props: props)),
          ],
        );
      },
    );
  }
}
