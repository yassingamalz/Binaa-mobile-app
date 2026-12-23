import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'bubble_field.dart';

/// One bubble and the thing inside it.
typedef Bubble = ({String bubbleId, String itemId});

/// One trial of `ENG.BUBBLES`: a sky of bubbles. The child pops all those
/// that show the asked thing.
class BubblesTrial extends Trial {
  BubblesTrial({
    required this.ask,
    required this.labelKey,
    required List<Bubble> bubbles,
    required Set<String> targetIds,
    required this.pace,
    this.askColor,
  }) : bubbles = List.unmodifiable(bubbles),
       targetIds = Set.unmodifiable(targetIds);

  /// Value of the asked tag, e.g. `green` or `fruit`.
  final String ask;

  /// Set when a colour is asked: the panel shows a patch of it, not things
  /// that also have a shape (BK-146).
  final String? askColor;

  /// Text key of the asked word; null when the instruction says it.
  final String? labelKey;
  final List<Bubble> bubbles;

  /// Bubbles to pop.
  final Set<String> targetIds;

  /// 0 = the bubbles stand still, 1 = slow, 2 = a little faster.
  final int pace;

  /// The asked thing: the first asked item in the sky.
  @override
  String get itemId =>
      bubbles.firstWhere((b) => targetIds.contains(b.bubbleId)).itemId;

  /// The option of a sky with [popped] bubbles gone.
  static String optionOf(Iterable<String> popped) =>
      (popped.toList()..sort()).join('+');
}

/// Parsed `engineParams` of `ENG.BUBBLES`.
typedef BubblesParams = ({
  String askTag,
  List<String> asks,
  Map<String, String> askLabels,
  int targetCount,
  int otherCount,
  int pace,
});

/// `ENG.BUBBLES` (catalog §4.3 #29, family F8 Bubbles, BK-130): bubbles
/// drift slowly; the child pops the ones with the asked thing (selective
/// attention).
///
/// A visual search with moving targets, not a test of holding back: every
/// bubble is there from the start, nothing has to be left alone at the
/// right moment, there is no time limit, and a bubble that floats away
/// comes back. One trial is one sky; a tap on another bubble is a wrong
/// attempt (`popped_other`) with the usual soft cue, and the bubbles
/// already popped stay popped.
class BubblesPreset extends EnginePreset<BubblesTrial> {
  const BubblesPreset();

  static final EngineId id = EngineId('ENG.BUBBLES');

  static const String poppedOther = 'popped_other';

  /// Most bubbles in one sky: they stay at least 64 dp wide on a small
  /// phone (CLAUDE.md §9).
  static const int maxBubbles = 8;

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F8_BUBBLES';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('ATT.SEL'),
    SkillId('ATT.VIS'),
    SkillId('ATT.VSR'),
  };

  static BubblesParams params(ActivityConfig config) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('asks', minLength: 1);
    final asks = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final v = raw[i];
      if (v is! String || v.isEmpty || asks.contains(v)) {
        throw ActivityDataException(
          '${r.path('asks')}[$i]',
          'expected a tag value, each only once',
        );
      }
      asks.add(v);
    }
    final labels = r.stringMap('askLabels');
    // With one ask the instruction names it; with more, a word must.
    if (asks.length > 1 || labels.isNotEmpty) {
      for (final a in asks) {
        if (!labels.containsKey(a)) {
          throw ActivityDataException(
            '${r.path('askLabels')}.$a',
            'every ask needs its word',
          );
        }
      }
    }
    return (
      askTag: r.string('askTag'),
      asks: List.unmodifiable(asks),
      askLabels: labels,
      targetCount: r.integer('targetCount', min: 1, max: 5),
      otherCount: r.integer('otherCount', min: 1, max: 7),
      pace: r.integer('pace', min: 0, max: 2),
    );
  }

  static List<ContentItem> _pool(
    ActivityConfig config,
    ContentSet content,
    String askTag,
  ) => [
    for (final i in content.items)
      if (i.matches(config.contentRef.itemTags) && i.tags.containsKey(askTag))
        i,
  ];

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    if (p.targetCount + p.otherCount > maxBubbles) {
      throw ActivityDataException(
        'engineParams.otherCount',
        'at most $maxBubbles bubbles in one sky',
      );
    }
    final pool = _pool(config, content, p.askTag);
    for (final a in p.asks) {
      final asked = pool.where((i) => i.tags[p.askTag] == a).length;
      if (asked == 0 || asked == pool.length) {
        throw ActivityDataException(
          'engineParams.asks',
          'needs items with ${p.askTag} "$a" and items without it',
        );
      }
    }
  }

  @override
  List<BubblesTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final pool = _pool(config, content, p.askTag);
    final asks = [...p.asks]..shuffle(random);
    // Different things first; the same one again only when there are too
    // few.
    List<ContentItem> pick(bool asked, String ask, int count) {
      final from = [
        for (final i in pool)
          if ((i.tags[p.askTag] == ask) == asked) i,
      ]..shuffle(random);
      return [for (var i = 0; i < count; i++) from[i % from.length]];
    }

    return [
      for (var t = 0; t < config.questionCount; t++)
        _trial(
          asks[t % asks.length],
          p,
          [
            for (final i in pick(true, asks[t % asks.length], p.targetCount))
              (item: i, target: true),
            for (final i in pick(false, asks[t % asks.length], p.otherCount))
              (item: i, target: false),
          ]..shuffle(random),
        ),
    ];
  }

  static BubblesTrial _trial(
    String ask,
    BubblesParams p,
    List<({ContentItem item, bool target})> sky,
  ) => BubblesTrial(
    ask: ask,
    labelKey: p.askLabels[ask],
    askColor: p.askTag == 'color' ? ask : null,
    pace: p.pace,
    bubbles: [
      for (final (i, b) in sky.indexed)
        (bubbleId: 'b$i', itemId: b.item.itemId),
    ],
    targetIds: {
      for (final (i, b) in sky.indexed)
        if (b.target) 'b$i',
    },
  );

  @override
  TrialResponse evaluate(BubblesTrial trial, String optionId) =>
      optionId == answerOf(trial)
      ? const TrialResponse.correct()
      : const TrialResponse.incorrect(poppedOther);

  @override
  String answerOf(BubblesTrial trial) => BubblesTrial.optionOf(trial.targetIds);

  @override
  List<PromptWord> promptWords(BubblesTrial trial) => [
    if (trial.labelKey case final key?) PromptWord(key),
  ];

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final key in params(config).askLabels.values) PromptWord(key),
  };

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      BubblesPlayArea(key: ValueKey(props.trial), props: props);
}

/// The asked thing at the start edge and the sky with the bubbles.
///
/// Hints: level 2 fades the other bubbles, level 3 takes them away, level
/// 4 also lights up the bubbles to pop.
class BubblesPlayArea extends StatefulWidget {
  const BubblesPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  /// Diameters per second for pace 1 [Assumption – pending D6]; pace 2 is
  /// twice as fast.
  static const double slowPace = 0.12;

  @override
  State<BubblesPlayArea> createState() => _BubblesPlayAreaState();
}

class _BubblesPlayAreaState extends State<BubblesPlayArea>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  /// Distance floated so far, in diameters.
  final ValueNotifier<double> _floated = ValueNotifier(0);
  final Set<String> _popped = {};

  PlayAreaProps get props => widget.props;
  BubblesTrial get trial => props.trial as BubblesTrial;

  bool get _open =>
      props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;

  /// Bubbles stand still in the calm mode, with animations off and for
  /// switch users, who could not catch a moving highlight.
  bool get _still =>
      trial.pace == 0 ||
      !BinaaTokens.of(context).idleAnimations ||
      MediaQuery.disableAnimationsOf(context) ||
      MotorAccessScope.of(context).scanning;

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // A long gap (the app was in the background) is not made up for.
    _floated.value += min(seconds, 0.1) * BubblesPlayArea.slowPace * trial.pace;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(BubblesPlayArea old) {
    super.didUpdateWidget(old);
    _syncMotion();
  }

  void _syncMotion() {
    final move = !_still && props.phase != RunnerPhase.feedbackCorrect;
    if (move && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!move && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _floated.dispose();
    super.dispose();
  }

  void _tap(Bubble bubble) {
    final id = bubble.bubbleId;
    if (!_open || _popped.contains(id)) return;
    if (!trial.targetIds.contains(id)) {
      if (props.phase == RunnerPhase.play) props.onChoose(id);
      return;
    }
    setState(() => _popped.add(id));
    if (_popped.length == trial.targetIds.length) {
      props.onChoose(BubblesTrial.optionOf(_popped));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final side = min(area.width * 0.17, props.targetSize * 0.85);
        final gap = side * 0.16;
        final sky = Size(max(0, area.width - side - gap), area.height);
        final field = BubbleField.fit(
          sky,
          trial.bubbles.length,
          preferred: props.targetSize,
        );
        return Row(
          children: [
            _AskPanel(
              props: props,
              width: side,
              height: area.height,
              popped: _popped.length,
            ),
            SizedBox(width: gap),
            // Screen positions: the bubbles float the same way in both
            // reading directions.
            SizedBox.fromSize(
              key: const Key('bubbleSky'),
              size: sky,
              child: ValueListenableBuilder(
                valueListenable: _floated,
                builder: (context, floated, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (i, b) in trial.bubbles.indexed)
                      _placed(field, i, b, floated),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _placed(BubbleField field, int index, Bubble bubble, double floated) {
    final d = field.diameter;
    final at = field.at(index, _still ? 0 : floated * d);
    final target = trial.targetIds.contains(bubble.bubbleId);
    final popped = _popped.contains(bubble.bubbleId);
    final level = props.hintLevel;
    final gone = popped || (!target && level >= 3);
    final item = props.content.item(bubble.itemId);
    final open = _open && !gone;
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    void tap() => _tap(bubble);
    return Positioned(
      key: ValueKey(bubble.bubbleId),
      left: at.center.dx - d / 2,
      top: at.center.dy - d / 2,
      width: d,
      height: d,
      child: ScanTarget(
        onActivate: open ? tap : null,
        borderRadius: BorderRadius.circular(d / 2),
        child: Semantics(
          button: open,
          enabled: open,
          hidden: gone,
          label: gone
              ? null
              : props.strings.has(item.labelKey)
              ? props.strings.text(item.labelKey)
              : item.itemId,
          onTap: open ? tap : null,
          excludeSemantics: true,
          child: IgnorePointer(
            ignoring: !open,
            // The first touch counts: a moving bubble may slide away
            // from a finger that rests on it.
            child: GestureDetector(
              key: Key('bubble_${bubble.bubbleId}'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => tap(),
              child: Opacity(
                opacity: gone ? 1 : at.opacity,
                child: _BubbleView(
                  size: d,
                  gone: gone,
                  burst: popped && !_still,
                  dimmed: !target && level == 2,
                  ring: switch (props.phase) {
                    RunnerPhase.modelling when target => palette.hintGlow,
                    RunnerPhase.feedbackTryAgain
                        when bubble.bubbleId == props.wrongOptionId =>
                      palette.tryAgainBorder,
                    _ => null,
                  },
                  child: ItemPicture(
                    item: item,
                    size: d * 0.62,
                    assetRoot: props.assetRoot,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What to look for: up to three of the asked things that are in the sky,
/// so the task is clear without reading (and without the voice), and one
/// dot for each bubble to pop.
class _AskPanel extends StatelessWidget {
  const _AskPanel({
    required this.props,
    required this.width,
    required this.height,
    required this.popped,
  });

  final PlayAreaProps props;
  final double width;
  final double height;
  final int popped;

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as BubblesTrial;
    final palette = BinaaPlayPalette.of(BinaaTokens.of(context));
    final l10n = AppLocalizations.of(context);
    final items = {
      for (final b in trial.bubbles)
        if (trial.targetIds.contains(b.bubbleId)) b.itemId,
    }.take(3).toList();
    final color = trial.askColor;
    final word = trial.labelKey;
    final pad = width * 0.1;
    final dot = min(width * 0.13, 16.0);
    final picture = min(
      width - 2 * pad,
      (height - 2 * pad - dot * 2) / (color == null ? items.length : 1) -
          pad * 0.5,
    );
    return Semantics(
      container: true,
      label: word != null && props.strings.has(word)
          ? '${l10n.playPopThese(props.genderArg)}: '
                '${props.strings.text(word, addressee: props.addressee)}'
          : l10n.playPopThese(props.genderArg),
      excludeSemantics: true,
      child: Container(
        key: const Key('bubbleAsk'),
        width: width,
        padding: EdgeInsets.symmetric(vertical: pad),
        decoration: BoxDecoration(
          color: palette.cardFill,
          borderRadius: BorderRadius.circular(width * 0.22),
          border: Border.all(
            color: palette.outline ?? palette.cardBorder,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (color != null)
              Padding(
                padding: EdgeInsets.only(bottom: pad * 0.5),
                child: CustomPaint(
                  key: const Key('bubbleAskColor'),
                  size: Size.square(max(0, picture)),
                  painter: _PaintPatch(palette.itemColor(color)),
                ),
              )
            else
              for (final id in items)
                Padding(
                  padding: EdgeInsets.only(bottom: pad * 0.5),
                  child: ItemPicture(
                    item: props.content.item(id),
                    size: max(0, picture),
                    assetRoot: props.assetRoot,
                  ),
                ),
            SizedBox(height: dot * 0.4),
            CounterDots(
              total: trial.targetIds.length,
              done: popped,
              dotSize: dot,
              semanticLabel: '',
            ),
          ],
        ),
      ),
    );
  }
}

/// A patch of paint: a colour without a shape that could be meant.
class _PaintPatch extends CustomPainter {
  const _PaintPatch(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final paint = Paint()..color = color;
    Offset at(double x, double y) => Offset(x * s, y * s);
    for (final (x, y, r) in const [
      (0.46, 0.46, 0.30),
      (0.24, 0.36, 0.17),
      (0.70, 0.32, 0.18),
      (0.72, 0.60, 0.20),
      (0.34, 0.70, 0.18),
      (0.56, 0.78, 0.12),
      (0.90, 0.80, 0.055),
      (0.12, 0.62, 0.05),
    ]) {
      canvas.drawCircle(at(x, y), r * s, paint);
    }
  }

  @override
  bool shouldRepaint(_PaintPatch old) => old.color != color;
}

/// One bubble. When it is popped its skin opens and fades ([burst]) or
/// simply fades (calm mode).
class _BubbleView extends StatelessWidget {
  const _BubbleView({
    required this.size,
    required this.gone,
    required this.burst,
    required this.dimmed,
    required this.ring,
    required this.child,
  });

  final double size;
  final bool gone;
  final bool burst;
  final bool dimmed;
  final Color? ring;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final glossy = tokens.mode == BinaaThemeMode.standard;
    final skin = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: glossy ? null : palette.cardFill,
        gradient: glossy
            ? RadialGradient(
                colors: [
                  palette.cardFill,
                  palette.cardFill.withValues(alpha: 0.85),
                  tokens.primaryLight.withValues(alpha: 0.35),
                ],
                stops: const [0, 0.72, 1],
              )
            : null,
        border: Border.all(
          color: ring ?? palette.outline ?? tokens.primaryLight,
          width: ring == null ? max(1.5, size * 0.02) : max(4, size * 0.06),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          child,
          if (glossy)
            Positioned(
              left: size * 0.16,
              top: size * 0.13,
              child: Transform.rotate(
                angle: -0.7,
                child: Container(
                  width: size * 0.2,
                  height: size * 0.09,
                  decoration: BoxDecoration(
                    color: tokens.primaryLight.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(size),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return AnimatedOpacity(
      opacity: gone
          ? 0
          : dimmed
          ? palette.dimmedOpacity
          : 1,
      duration: BinaaMotion.medium,
      child: AnimatedScale(
        scale: gone && burst ? 1.3 : 1,
        duration: BinaaMotion.medium,
        curve: Curves.easeOut,
        child: skin,
      ),
    );
  }
}
