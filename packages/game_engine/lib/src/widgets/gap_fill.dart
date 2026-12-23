/// The right answer goes to its place (BK-148, C76): after the right card
/// the piece moves from the card into the gap of the picture or the row,
/// and stays there until the next question.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../runner.dart';
import 'choice_board.dart';

/// What the gap shows.
enum GapStage {
  /// The question mark.
  open,

  /// Empty: the piece is on its way.
  moving,

  /// The finished picture.
  filled,
}

/// Wraps a [ChoiceBoard] whose stimulus has a [HoleFace] or [CoveredFace].
class GapFill extends StatefulWidget {
  const GapFill({super.key, required this.props, required this.child});

  final PlayAreaProps props;
  final Widget child;

  static GapStage stageOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GapScope>()?.stage ??
      GapStage.open;

  /// The face of the right card, or null when the trial has no cards.
  static ChoiceFace? answerFace(PlayAreaProps props) {
    final trial = props.trial;
    if (trial is! ChoiceBoardTrial) return null;
    return trial.options
        .firstWhere((o) => o.optionId == trial.answerOptionId)
        .face;
  }

  @override
  State<GapFill> createState() => _GapFillState();
}

class _GapFillState extends State<GapFill> with SingleTickerProviderStateMixin {
  late final AnimationController _way = AnimationController(
    vsync: this,
    duration: BinaaMotion.long,
  )..addStatusListener(_onStatus);

  late GapStage _stage = _right ? GapStage.filled : GapStage.open;
  Rect? _from;
  Rect? _to;

  bool get _right => widget.props.phase == RunnerPhase.feedbackCorrect;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _stage = GapStage.filled);
    }
  }

  @override
  void didUpdateWidget(GapFill old) {
    super.didUpdateWidget(old);
    if (!_right) {
      _way.stop();
      _stage = GapStage.open;
      return;
    }
    if (old.props.phase == RunnerPhase.feedbackCorrect) return;
    final tokens = BinaaTokens.of(context);
    final trial = widget.props.trial as ChoiceBoardTrial;
    _from = _rectOf(Key('answerCard_${trial.answerOptionId}'));
    _to =
        _rectOf(const Key('choiceHole')) ?? _rectOf(const Key('choiceCovered'));
    // No movement in the calm mode: the finished picture shows at once.
    if (!tokens.idleAnimations ||
        MediaQuery.disableAnimationsOf(context) ||
        _from == null ||
        _to == null) {
      _stage = GapStage.filled;
    } else {
      _stage = GapStage.moving;
      _way.forward(from: 0);
    }
  }

  /// Where the widget with [key] is, in this widget.
  Rect? _rectOf(Key key) {
    Rect? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        final box = e.renderObject;
        if (box is RenderBox && box.hasSize) {
          found =
              box.localToGlobal(
                Offset.zero,
                ancestor: context.findRenderObject(),
              ) &
              box.size;
        }
        return;
      }
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return found;
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = GapFill.answerFace(widget.props);
    final card = _from;
    final gap = _to;
    return _GapScope(
      stage: _stage,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (_stage == GapStage.moving &&
              face != null &&
              card != null &&
              gap != null)
            AnimatedBuilder(
              animation: _way,
              builder: (context, _) {
                // The picture on the card fills 74 % of it.
                final from = Rect.fromCenter(
                  center: card.center,
                  width: card.width * 0.74,
                  height: card.width * 0.74,
                );
                final at = Rect.lerp(
                  from,
                  gap,
                  Curves.easeInOutCubic.transform(_way.value),
                )!;
                return Positioned.fromRect(
                  rect: at,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: FaceView(
                        key: const Key('gapPiece'),
                        face: face,
                        size: at.width,
                        props: widget.props,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _GapScope extends InheritedWidget {
  const _GapScope({required this.stage, required super.child});

  final GapStage stage;

  @override
  bool updateShouldNotify(_GapScope old) => old.stage != stage;
}
