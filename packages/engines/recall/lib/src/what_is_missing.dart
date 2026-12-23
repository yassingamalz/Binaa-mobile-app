import 'dart:async';
import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'recall_widgets.dart';

/// One trial of ENG.WHAT_IS_MISSING: the child studies [shown], then
/// chooses the item that went away. The answer step is a
/// [ChoiceBoardTrial] whose stimulus is [shown] with the missing place
/// covered.
class WhatIsMissingTrial extends ChoiceBoardTrial {
  WhatIsMissingTrial({
    required List<String> shown,
    required this.missingIndex,
    required this.studySeconds,
    required super.options,
    required super.answerOptionId,
    required super.errorTypes,
  }) : shown = List.unmodifiable(shown),
       super(
         itemId: shown[missingIndex],
         stimulus: [
           for (var i = 0; i < shown.length; i++)
             i == missingIndex ? const CoveredFace() : ItemFace(shown[i]),
         ],
         defaultErrorType: WhatIsMissingPreset.unrelated,
       );

  /// The items of the study step, in reading order.
  final List<String> shown;

  /// Place of the item that goes away.
  final int missingIndex;

  /// Study time before the answer step opens by itself; null = the child
  /// says "I'm ready".
  final int? studySeconds;
}

/// Parameters of ENG.WHAT_IS_MISSING (`engineParams`).
typedef WhatIsMissingParams = ({
  int itemsShown,
  int optionsCount,
  int? studySeconds,
});

/// ENG.WHAT_IS_MISSING (catalog §4.2 #16, family F6 Recall, BK-085). A
/// study step (no time pressure: the child taps "I'm ready", or an
/// optional `studySeconds` moves on by itself), then the child chooses the
/// missing item from cards. First mode: one item goes away, `answerMode`
/// `chooseOption`, no shuffling after the study step.
class WhatIsMissingPreset extends EnginePreset<WhatIsMissingTrial> {
  const WhatIsMissingPreset();

  static final EngineId id = EngineId('ENG.WHAT_IS_MISSING');

  /// The chosen item is still in the picture (catalog §4.2 #16).
  static const String chosePresentItem = 'chose_present_item';

  /// The chosen item was never in the picture.
  static const String unrelated = 'unrelated';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F6_RECALL';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('VIS.MEM'), SkillId('COG.MEM')};

  /// `engineParams`: `itemsShown` (3–6), `optionsCount` (2–4),
  /// `studySeconds` (optional, 3–30), `removedCount` (1 only),
  /// `answerMode` (`chooseOption` only), `shuffleAfter` (false only).
  static WhatIsMissingParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final mode = r.optString('answerMode') ?? 'chooseOption';
    if (mode != 'chooseOption') {
      throw r.error('answerMode', 'answerMode "$mode" is not supported yet');
    }
    final removed = r.optInt('removedCount', min: 1, max: 3) ?? 1;
    if (removed != 1) {
      throw r.error('removedCount', 'more than one is not supported yet');
    }
    if (r.has('shuffleAfter') && r.boolean('shuffleAfter')) {
      throw r.error('shuffleAfter', 'shuffleAfter is not supported yet');
    }
    return (
      itemsShown: r.integer('itemsShown', min: 3, max: 6),
      optionsCount: r.integer('optionsCount', min: 2, max: 4),
      studySeconds: r.optInt('studySeconds', min: 3, max: 30),
    );
  }

  static List<ContentItem> _pool(ActivityConfig config, ContentSet content) => [
    for (final item in content.items)
      if (item.matches(config.contentRef.itemTags)) item,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final pool = _pool(config, content);
    // The shown items plus at least one never-shown option when the
    // options outnumber the items still in the picture.
    final need = max(p.itemsShown, p.optionsCount);
    if (pool.length < need) {
      throw ActivityDataException(
        'engineParams.itemsShown',
        'expected at least $need items, found ${pool.length}',
      );
    }
  }

  @override
  List<WhatIsMissingTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content);
    final trials = <WhatIsMissingTrial>[];
    String? lastMissing;
    for (var t = 0; t < config.questionCount; t++) {
      final picked = pool.toList()..shuffle(random);
      final shown = picked.take(p.itemsShown).map((i) => i.itemId).toList();
      var missing = random.nextInt(shown.length);
      if (shown[missing] == lastMissing) {
        missing = (missing + 1) % shown.length;
      }
      lastMissing = shown[missing];
      final present = [
        for (var i = 0; i < shown.length; i++)
          if (i != missing) shown[i],
      ]..shuffle(random);
      final never = picked.skip(p.itemsShown).map((i) => i.itemId).toList();
      // Distractors: one never-shown item first when there is one (an
      // `unrelated` choice), then items still in the picture.
      final distractors = [
        if (never.isNotEmpty) never.first,
        ...present,
        ...never.skip(1),
      ].take(p.optionsCount - 1).toList();
      final ids = [shown[missing], ...distractors]..shuffle(random);
      final options = [
        for (var i = 0; i < ids.length; i++)
          ChoiceCard('t${t}_o$i', ItemFace(ids[i])),
      ];
      trials.add(
        WhatIsMissingTrial(
          shown: shown,
          missingIndex: missing,
          studySeconds: p.studySeconds,
          options: options,
          answerOptionId: options[ids.indexOf(shown[missing])].optionId,
          errorTypes: {
            for (var i = 0; i < ids.length; i++)
              if (present.contains(ids[i]))
                options[i].optionId: chosePresentItem,
          },
        ),
      );
    }
    return trials;
  }

  @override
  TrialResponse evaluate(WhatIsMissingTrial trial, String optionId) =>
      trial.judge(optionId);

  @override
  String answerOf(WhatIsMissingTrial trial) => trial.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      WhatIsMissingPlayArea(props: props);
}

/// Study step, then the answer step.
///
/// Study: every item in reading order and the "I'm ready" button; no
/// countdown is shown. Answer: the picture with the missing place covered
/// and the option cards ([ChoiceBoard]). Hint level 2 shows the study step
/// (again) with a ring around the thing that goes away; the child says
/// "I'm ready" (again). Level 3 goes on to the cards. The board's own
/// ladder fades (2), removes (3) and models (4) the options.
class WhatIsMissingPlayArea extends StatefulWidget {
  const WhatIsMissingPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  @override
  State<WhatIsMissingPlayArea> createState() => _WhatIsMissingPlayAreaState();
}

class _WhatIsMissingPlayAreaState extends State<WhatIsMissingPlayArea> {
  bool _studying = true;
  Timer? _timer;

  PlayAreaProps get props => widget.props;
  WhatIsMissingTrial get trial => props.trial as WhatIsMissingTrial;

  bool get _active =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  @override
  void initState() {
    super.initState();
    _armTimer();
  }

  @override
  void didUpdateWidget(WhatIsMissingPlayArea old) {
    super.didUpdateWidget(old);
    if (!identical(old.props.trial, props.trial)) {
      _studying = true;
      _armTimer();
    } else if (old.props.hintLevel < 2 &&
        props.hintLevel >= 2 &&
        props.phase == RunnerPhase.play &&
        !_studying) {
      // Hint level 2: show the original again.
      _studying = true;
      _armTimer();
    } else if (_studying &&
        (props.phase == RunnerPhase.modelling ||
            (old.props.hintLevel < 3 && props.hintLevel >= 3))) {
      // Fewer cards (3) and the model (4) are shown on the answer cards.
      _timer?.cancel();
      _studying = false;
    } else if (old.props.phase == RunnerPhase.ready && _active) {
      _armTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// The optional auto-advance of `studySeconds`.
  void _armTimer() {
    _timer?.cancel();
    final seconds = trial.studySeconds;
    if (seconds == null || !_studying || !_active) return;
    _timer = Timer(Duration(seconds: seconds), _ready);
  }

  void _ready() {
    _timer?.cancel();
    if (!mounted || !_studying) return;
    setState(() => _studying = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_studying) return ChoiceBoard(props: props);
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = RecallLayout(constraints.biggest, props.targetSize);
        final pictures = room.pictures();
        // The panel is as high as its row of pictures needs, not a big box
        // around small things (BK-149, C77).
        final n = trial.shown.length;
        final row = pictures.width / (0.18 + 0.83 * (n + (n - 1) * 0.12));
        return room.build(
          pictures: StimulusPanel(
            key: const Key('recallStudy'),
            props: props,
            faces: [for (final id in trial.shown) ItemFace(id)],
            highlighted: props.hintLevel >= 2 ? trial.missingIndex : null,
            height: min(
              min(props.targetSize * 1.6, row * 1.15),
              pictures.height,
            ),
            maxWidth: pictures.width,
          ),
          button: RecallActionButton(
            key: const Key('recallReady'),
            label: l10n.playReadyAction(props.genderArg),
            icon: Icons.check_rounded,
            height: room.button,
            onTap: _active ? _ready : null,
          ),
        );
      },
    );
  }
}
