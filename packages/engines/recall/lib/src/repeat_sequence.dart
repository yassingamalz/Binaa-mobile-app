import 'dart:async';
import 'dart:math';

import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'recall_widgets.dart';

/// One trial of ENG.REPEAT_SEQUENCE: pads (content items) light up in an
/// order; the child taps them in the same order.
class RepeatSequenceTrial extends Trial {
  RepeatSequenceTrial({
    required List<String> padItems,
    required List<int> sequence,
    required this.intervalMs,
  }) : padItems = List.unmodifiable(padItems),
       sequence = List.unmodifiable(sequence);

  /// Item drawn on each pad, in reading order (pad `p1` first).
  final List<String> padItems;

  /// Pad indexes (from 0) in the order they light up.
  final List<int> sequence;

  /// Time between two lights of the demonstration.
  final int intervalMs;

  @override
  String get itemId => padItems[sequence.first];

  /// Option ID of the pad at [index] (from 0): `p1`, `p2`, ….
  static String padId(int index) => 'p${index + 1}';

  /// The whole sequence as one option, e.g. `p1>p3>p2`.
  static String optionOf(List<int> pads) => pads.map(padId).join('>');

  String get answerOptionId => optionOf(sequence);
}

/// Parameters of ENG.REPEAT_SEQUENCE (`engineParams`).
typedef RepeatSequenceParams = ({
  int padCount,
  int sequenceLength,
  int playbackIntervalMs,
});

/// ENG.REPEAT_SEQUENCE (catalog §4.2 #15, family F6 Recall, BK-085).
/// First mode: `modality` `visual`, `direction` `forward`, no growth
/// within the activity. Sound (auditory, both) belongs to the sound work
/// (BK-056) and is rejected as not supported yet.
///
/// The playback is a demonstration, never a countdown: the child taps
/// when ready and can see it again at any time.
class RepeatSequencePreset extends EnginePreset<RepeatSequenceTrial> {
  const RepeatSequencePreset();

  static final EngineId id = EngineId('ENG.REPEAT_SEQUENCE');

  /// A wrong pad at a position (catalog §4.2 #15); `errorDetail` is the
  /// position, from 1.
  static const String wrongItemAt = 'wrong_item_at';

  /// Two neighbouring pads swapped.
  static const String orderSwap = 'order_swap';

  /// One pad skipped: the rest moved one place forward.
  static const String omission = 'omission';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F6_RECALL';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('AUD.SEQ'),
    SkillId('AUD.MEM'),
    SkillId('VIS.MEM'),
    SkillId('COG.MEM'),
  };

  /// `engineParams`: `padCount` (2–6), `sequenceLength` (2–6),
  /// `playbackIntervalMs` (600–3000), `modality` (`visual` only),
  /// `direction` (`forward` only), `growWithinActivity` (false only).
  static RepeatSequenceParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final modality = r.optString('modality') ?? 'visual';
    if (modality != 'visual') {
      throw r.error('modality', 'modality "$modality" is not supported yet');
    }
    final direction = r.optString('direction') ?? 'forward';
    if (direction != 'forward') {
      throw r.error('direction', 'direction "$direction" is not supported yet');
    }
    if (r.has('growWithinActivity') && r.boolean('growWithinActivity')) {
      throw r.error('growWithinActivity', 'growing is not supported yet');
    }
    return (
      padCount: r.integer('padCount', min: 2, max: 6),
      sequenceLength: r.integer('sequenceLength', min: 2, max: 6),
      playbackIntervalMs: r.integer('playbackIntervalMs', min: 600, max: 3000),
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
    if (pool.length < p.padCount) {
      throw ActivityDataException(
        'engineParams.padCount',
        'expected at least ${p.padCount} items, found ${pool.length}',
      );
    }
  }

  @override
  List<RepeatSequenceTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    // The same pads all activity long: the child learns where they are.
    final pads = (_pool(
      config,
      content,
    )..shuffle(random)).take(p.padCount).map((i) => i.itemId).toList();
    final trials = <RepeatSequenceTrial>[];
    for (var t = 0; t < config.questionCount; t++) {
      final seq = <int>[];
      while (seq.length < p.sequenceLength) {
        final pad = random.nextInt(p.padCount);
        // No pad twice in a row: a repeat is hard to see as two lights.
        if (seq.isNotEmpty && seq.last == pad) continue;
        seq.add(pad);
      }
      trials.add(
        RepeatSequenceTrial(
          padItems: pads,
          sequence: seq,
          intervalMs: p.playbackIntervalMs,
        ),
      );
    }
    return trials;
  }

  @override
  TrialResponse evaluate(RepeatSequenceTrial trial, String optionId) {
    final want = trial.answerOptionId.split('>');
    final got = optionId.split('>');
    final n = want.length;
    var i = 0;
    while (i < n && i < got.length && got[i] == want[i]) {
      i++;
    }
    if (i == n && got.length == n) return const TrialResponse.correct();
    if (i < n - 1 &&
        i + 1 < got.length &&
        got[i] == want[i + 1] &&
        got[i + 1] == want[i] &&
        _same(got.skip(i + 2), want.skip(i + 2))) {
      return const TrialResponse.incorrect(orderSwap);
    }
    if (i < n - 1 && _same(got.skip(i).take(n - i - 1), want.skip(i + 1))) {
      return TrialResponse.incorrect(omission, errorDetail: '${i + 1}');
    }
    return TrialResponse.incorrect(wrongItemAt, errorDetail: '${i + 1}');
  }

  static bool _same(Iterable<String> a, Iterable<String> b) {
    final x = a.toList();
    final y = b.toList();
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  @override
  String answerOf(RepeatSequenceTrial trial) => trial.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      RepeatSequencePlayArea(props: props);
}

/// The pads in reading order with a "Watch" / "Your turn" chip and a
/// "Show me again" button. The demonstration lights the pads one by one;
/// then the child taps them. The taps are reported once, as one option,
/// when the sequence is complete.
///
/// Hints: level 1 is the runner's instruction replay; level 2 marks the
/// first pad; level 3 replays the demonstration slower; level 4 shows the
/// next pad and only it is taken.
class RepeatSequencePlayArea extends StatefulWidget {
  const RepeatSequencePlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Smallest pad (CLAUDE.md §9 [Suggestion]: child targets ≥ 64 dp).
  static const double minCard = 64;

  /// Gap between pads, as a share of a pad.
  static const double gapShare = 0.14;

  /// How long a pad stays lit, as a share of the interval.
  static const double lightShare = 0.7;

  /// The slower replay of hint level 3.
  static const double slowFactor = 1.5;

  /// Pad size and rows for [count] pads in [area].
  static ({double size, int rows}) padLayout(
    Size area,
    int count,
    double target,
  ) => ChoiceBoard.cardLayout(area, count, target);

  @override
  State<RepeatSequencePlayArea> createState() => _RepeatSequencePlayAreaState();
}

class _RepeatSequencePlayAreaState extends State<RepeatSequencePlayArea> {
  final List<int> _taps = [];
  bool _submitted = false;

  /// True while the demonstration plays.
  bool _watching = false;

  /// Pad lit by the demonstration, or null.
  int? _lit;
  Timer? _timer;

  PlayAreaProps get props => widget.props;
  RepeatSequenceTrial get trial => props.trial as RepeatSequenceTrial;

  bool get _active =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  bool get _open => !_submitted && !_watching && _active;

  @override
  void initState() {
    super.initState();
    if (_active) _startDemo();
  }

  @override
  void didUpdateWidget(RepeatSequencePlayArea old) {
    super.didUpdateWidget(old);
    final newTrial = !identical(old.props.trial, props.trial);
    final reopened =
        old.props.phase == RunnerPhase.feedbackTryAgain &&
        props.phase != RunnerPhase.feedbackTryAgain;
    final started =
        old.props.phase == RunnerPhase.ready && props.phase == RunnerPhase.play;
    if (newTrial || reopened) {
      _taps.clear();
      _submitted = false;
    }
    if ((newTrial && _active) || reopened || started) {
      _startDemo();
    } else if (old.props.hintLevel < 3 && props.hintLevel >= 3 && _active) {
      _taps.clear();
      _startDemo(slow: true);
    } else if (!_active && _watching) {
      _stopDemo();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startDemo({bool slow = false}) {
    _timer?.cancel();
    final step = Duration(
      milliseconds:
          (trial.intervalMs *
                  (slow || props.hintLevel >= 3
                      ? RepeatSequencePlayArea.slowFactor
                      : 1))
              .round(),
    );
    final light = step * RepeatSequencePlayArea.lightShare;
    var index = 0;
    var on = false;
    _watching = true;
    _lit = null;
    void tick() {
      if (!mounted) return;
      if (index >= trial.sequence.length) {
        setState(() {
          _watching = false;
          _lit = null;
        });
        return;
      }
      setState(() {
        if (on) {
          _lit = null;
          index++;
        } else {
          _lit = trial.sequence[index];
        }
        on = !on;
      });
      _timer = Timer(on ? light : step - light, tick);
    }

    // A short pause first so the child sees the pads before they light.
    _timer = Timer(step - light, tick);
    if (mounted) setState(() {});
  }

  void _stopDemo() {
    _timer?.cancel();
    _watching = false;
    _lit = null;
  }

  void _replay() {
    if (_submitted || !_active) return;
    setState(_taps.clear);
    _startDemo();
  }

  int? get _nextPad => _taps.length < trial.sequence.length
      ? trial.sequence[_taps.length]
      : null;

  void _tap(int pad) {
    if (!_open) return;
    if (props.phase == RunnerPhase.modelling && pad != _nextPad) return;
    setState(() => _taps.add(pad));
    if (_taps.length == trial.sequence.length) {
      _submitted = true;
      props.onChoose(RepeatSequenceTrial.optionOf(_taps));
    }
  }

  AnswerCardState _state(int pad) {
    if (_lit == pad) return AnswerCardState.modelled;
    if (_watching) return AnswerCardState.normal;
    final phase = props.phase;
    if (phase == RunnerPhase.feedbackCorrect) {
      return trial.sequence.contains(pad)
          ? AnswerCardState.correct
          : AnswerCardState.normal;
    }
    if (phase == RunnerPhase.feedbackTryAgain) return AnswerCardState.normal;
    final next = _nextPad;
    if (phase == RunnerPhase.modelling) {
      return pad == next ? AnswerCardState.modelled : AnswerCardState.dimmed;
    }
    if (props.hintLevel >= 2 && _taps.isEmpty && pad == next) {
      return AnswerCardState.modelled;
    }
    return AnswerCardState.normal;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final chip = min(area.height * 0.16, props.targetSize * 0.42);
        final button = RepeatSequencePlayArea.minCard;
        final gap = max(6.0, props.targetSize * 0.12);
        final padArea = Size(
          area.width,
          max(
            RepeatSequencePlayArea.minCard,
            area.height - chip - button - 2 * gap,
          ),
        );
        final layout = RepeatSequencePlayArea.padLayout(
          padArea,
          trial.padItems.length,
          props.targetSize,
        );
        final perRow = (trial.padItems.length / layout.rows).ceil();
        final rows = <Widget>[];
        for (var r = 0; r < layout.rows; r++) {
          if (r > 0) {
            rows.add(
              SizedBox(height: layout.size * RepeatSequencePlayArea.gapShare),
            );
          }
          final from = r * perRow;
          final to = min(trial.padItems.length, from + perRow);
          rows.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = from; i < to; i++) ...[
                  if (i > from)
                    SizedBox(
                      width: layout.size * RepeatSequencePlayArea.gapShare,
                    ),
                  AnswerCard(
                    key: Key('pad_${RepeatSequenceTrial.padId(i)}'),
                    size: layout.size,
                    state: _state(i),
                    semanticLabel: faceLabel(
                      props,
                      ItemFace(trial.padItems[i]),
                    ),
                    onTap: _open ? () => _tap(i) : null,
                    child: FaceView(
                      face: ItemFace(trial.padItems[i]),
                      size: layout.size * 0.74,
                      props: props,
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        final label = _watching
            ? l10n.playWatchLabel(props.genderArg)
            : l10n.playYourTurnLabel;
        return Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (chip > 0) ...[
                  PromptChip(
                    key: Key(_watching ? 'recallWatch' : 'recallYourTurn'),
                    text: label,
                    height: chip,
                    maxWidth: area.width,
                  ),
                  SizedBox(height: gap),
                ],
                ...rows,
                SizedBox(height: gap),
                RecallActionButton(
                  key: const Key('recallReplay'),
                  label: l10n.playShowAgain,
                  icon: Icons.replay_rounded,
                  height: button,
                  onTap: !_watching && !_submitted && _active ? _replay : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
