import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'choice_util.dart';

/// ENG.TAP_ONLY – gap engine #27 (catalog §6.2, BK-086): "tap only the
/// …" (go / no-go). One picture per trial and a "not this one" card: the
/// child taps the picture when it is a target (`goTag` = `goValue`) and
/// "not this one" when it is not. **Untimed** (no reaction-time scoring,
/// no time pressure). **Draft**: D29 adds the gap engines after the
/// pilot, with clinical-owner approval; the child app does not register
/// it and the validator accepts only `draft` activities [pending D6].
class TapOnlyPreset extends ChoiceBoardPreset {
  const TapOnlyPreset();

  static final EngineId id = EngineId('ENG.TAP_ONLY');

  /// A picture that is not a target was tapped [Suggestion].
  static const String tappedNoGo = 'tapped_no_go';

  /// "Not this one" was tapped for a target [Suggestion].
  static const String skippedGo = 'skipped_go';

  /// Option id of the "not this one" card (the same in every trial).
  static const String notThisOneId = 'not_this_one';

  /// Internal string key of the "not this one" label (from the app ARB).
  static const String _notThisOneKey = '__play_not_this_one';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F1_CHOICE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('ATT.INH')};

  static ({String goTag, String goValue, int goPercent}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    return (
      goTag: r.string('goTag'),
      goValue: r.string('goValue'),
      goPercent: r.integer('goPercent', min: 30, max: 80),
    );
  }

  static ({List<ContentItem> go, List<ContentItem> noGo}) _split(
    ActivityConfig config,
    ContentSet content,
  ) {
    final p = params(config);
    final pool = choicePool(config, content, p.goTag);
    return (
      go: [
        for (final i in pool)
          if (i.tags[p.goTag] == p.goValue) i,
      ],
      noGo: [
        for (final i in pool)
          if (i.tags[p.goTag] != p.goValue) i,
      ],
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final s = _split(config, content);
    if (s.go.isEmpty) {
      throw ActivityDataException('engineParams.goValue', 'no target item');
    }
    if (s.noGo.isEmpty) {
      throw ActivityDataException(
        'engineParams.goValue',
        'needs items whose goTag is another value',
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
    final s = _split(config, content);
    final n = config.questionCount;
    final goCount = (n * p.goPercent / 100).round().clamp(1, max(1, n - 1));
    final kinds = [for (var i = 0; i < n; i++) i < goCount]..shuffle(random);
    final trials = <ChoiceBoardTrial>[];
    String? last;
    for (var t = 0; t < n; t++) {
      final go = kinds[t];
      final from = go ? s.go : s.noGo;
      final options = [
        for (final i in from)
          if (i.itemId != last || from.length == 1) i,
      ];
      final item = options[random.nextInt(options.length)];
      final itemCard = 't${t}_item';
      trials.add(
        ChoiceBoardTrial(
          itemId: item.itemId,
          options: List.unmodifiable([
            ChoiceCard(itemCard, ItemFace(item.itemId)),
            const ChoiceCard(
              notThisOneId,
              IconFace(Icons.not_interested_rounded),
              labelKey: _notThisOneKey,
            ),
          ]),
          answerOptionId: go ? itemCard : notThisOneId,
          defaultErrorType: go ? skippedGo : tappedNoGo,
          errorDetails: {if (!go) itemCard: item.itemId},
        ),
      );
      last = item.itemId;
    }
    return trials;
  }

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) {
    final label = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    )?.playNotThisOne;
    if (label == null) return ChoiceBoard(props: props);
    final s = props.strings;
    final values = <String, Object>{
      for (final k in s.keys)
        k: s.text(k) == s.text(k, addressee: Addressee.girl)
            ? s.text(k)
            : {
                Addressee.boy.name: s.text(k),
                Addressee.girl.name: s.text(k, addressee: Addressee.girl),
              },
      _notThisOneKey: label,
    };
    return ChoiceBoard(
      props: PlayAreaProps(
        trial: props.trial,
        phase: props.phase,
        hintLevel: props.hintLevel,
        wrongOptionId: props.wrongOptionId,
        content: props.content,
        strings: ContentStrings(s.locale, values),
        addressee: props.addressee,
        onChoose: props.onChoose,
        targetSize: props.targetSize,
        assetRoot: props.assetRoot,
        easternNumerals: props.easternNumerals,
      ),
    );
  }
}
