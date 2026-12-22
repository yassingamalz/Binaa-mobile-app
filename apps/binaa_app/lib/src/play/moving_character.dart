import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../choice/child_gender.dart';
import '../common/illustrations.dart';

/// Whether the character may move at all; the tests that look at a still
/// screen switch it off. The child's settings decide on top of it
/// ([characterMoves]).
final characterMotionProvider = Provider<bool>((ref) => true);

/// The character may move here: not in low-stimulation mode and not with
/// animations off or reduced motion.
bool characterMoves(BuildContext context) =>
    BinaaTokens.of(context).idleAnimations &&
    !MediaQuery.disableAnimationsOf(context);

/// The short, gentle movements of the character (BK-132). They only bend,
/// turn and lift the pose picture, standing on its feet; each ends by
/// itself with the picture exactly in place.
enum CharacterMove {
  /// Waves hello at the start of a game.
  greet(Duration(milliseconds: 1500)),

  /// Breathes twice and leans towards the cards while a question is new.
  listen(Duration(milliseconds: 6400)),

  /// One small hop after a right answer.
  hop(Duration(milliseconds: 650)),

  /// Three hops, each smaller, at the end of a game.
  celebrate(Duration(milliseconds: 2000));

  const CharacterMove(this.duration);

  final Duration duration;

  /// Lift (share of the height), turn (radians, towards the screen's
  /// inside) and stretch of the body at [t] (0 – 1); all zero at both ends.
  ({double lift, double turn, double stretch}) at(double t) {
    double wave(double times) => math.sin(2 * math.pi * times * t);
    switch (this) {
      case greet:
        final fade = math.sin(math.pi * t);
        return (lift: 0, turn: 0.035 * wave(2) * fade, stretch: 0);
      case listen:
        final fade = math.sin(math.pi * t);
        final breath = (1 - math.cos(4 * math.pi * t)) / 2;
        return (lift: 0, turn: 0.018 * fade, stretch: 0.014 * breath);
      case hop:
        final up = math.sin(math.pi * t);
        return (lift: 0.045 * up, turn: 0, stretch: 0.02 * up);
      case celebrate:
        final up = math.sin(3 * math.pi * t).abs() * (1 - t * 0.6);
        return (
          lift: 0.05 * up,
          turn: 0.02 * wave(1.5) * math.sin(math.pi * t),
          stretch: 0.02 * up,
        );
    }
  }
}

/// [child] doing [move] once, and again when [move] or [round] changes.
/// Still when [moving] is false. Bounded: nothing runs on after the move.
class MovingCharacter extends StatefulWidget {
  const MovingCharacter({
    super.key,
    required this.move,
    required this.moving,
    required this.child,
    this.round = 0,
    this.onDone,
  });

  final CharacterMove move;
  final bool moving;

  /// A new number starts the same move again (the next question).
  final int round;

  /// The move has ended.
  final VoidCallback? onDone;
  final Widget child;

  @override
  State<MovingCharacter> createState() => _MovingCharacterState();
}

class _MovingCharacterState extends State<MovingCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.move.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.onDone?.call();
        });

  @override
  void initState() {
    super.initState();
    if (widget.moving) _controller.forward();
  }

  @override
  void didUpdateWidget(MovingCharacter old) {
    super.didUpdateWidget(old);
    if (!widget.moving) {
      _controller.stop();
      return;
    }
    if (!old.moving || old.move != widget.move || old.round != widget.round) {
      _controller
        ..duration = widget.move.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.moving) return widget.child;
    // The character stands on the end side: towards the inside is to the
    // right in Arabic and to the left in English.
    final inside = Directionality.of(context) == TextDirection.rtl ? 1 : -1;
    return AnimatedBuilder(
      animation: _controller,
      child: RepaintBoundary(child: widget.child),
      builder: (context, child) {
        final m = widget.move.at(_controller.value);
        return FractionalTranslation(
          translation: Offset(0, -m.lift),
          child: Transform.rotate(
            angle: m.turn * inside,
            alignment: Alignment.bottomCenter,
            child: Transform.scale(
              scaleY: 1 + m.stretch,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// The child chosen in BK-110 beside the cards: waves hello at the start
/// (only when it may move), listens while a question is open, cheers after
/// a right answer. Never pointing (U04): a finger beside the cards leads
/// to one of them, right or wrong. Drawn for Arabic; mirrored in English
/// (D46).
class PlayerCharacter extends StatefulWidget {
  const PlayerCharacter({
    super.key,
    required this.gender,
    required this.cheering,
    required this.moving,
    required this.question,
  });

  final ChildGender gender;
  final bool cheering;
  final bool moving;

  /// Index of the open question.
  final int question;

  @override
  State<PlayerCharacter> createState() => _PlayerCharacterState();
}

class _PlayerCharacterState extends State<PlayerCharacter> {
  bool _greeted = false;

  @override
  Widget build(BuildContext context) {
    final girl = widget.gender == ChildGender.girl;
    if (widget.cheering || !widget.moving) _greeted = true;
    final greeting = !_greeted;
    final spec = greeting
        ? (girl ? BinaaIllustrations.girlWave : BinaaIllustrations.boyWave)
        : widget.cheering
        ? (girl ? BinaaIllustrations.girlCheer : BinaaIllustrations.boyCheer)
        : (girl ? BinaaIllustrations.girlListen : BinaaIllustrations.boyListen);
    return MovingCharacter(
      moving: widget.moving,
      move: greeting
          ? CharacterMove.greet
          : widget.cheering
          ? CharacterMove.hop
          : CharacterMove.listen,
      round: widget.question,
      onDone: greeting ? () => setState(() => _greeted = true) : null,
      child: BinaaIllustration(
        spec,
        key: Key('playerCharacter_${girl ? 'girl' : 'boy'}'),
        mirrorInLtr: true,
        alignment: Alignment.bottomCenter,
      ),
    );
  }
}
