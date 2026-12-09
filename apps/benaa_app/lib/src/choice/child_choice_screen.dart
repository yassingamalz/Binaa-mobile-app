import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/illustrations.dart';
import '../picker/picker_screen.dart';
import 'child_gender.dart';

/// A-GENDER – "Who's playing today?" (BK-110, D66 C, D70; reference
/// `design/references/BK-110/BK-110_01_gender_choice_reference.png`).
///
/// Shown each time «تنمية المهارات» is opened on the picker A04: the same
/// background, waves, back button, logo and title with rays as the picker
/// (D62, [EntryCardsScreen]), and two big cards «ولد / Boy» and
/// «بنت / Girl», one above the other. Each card shows the character
/// waving (AR-004 boy, AR-018 girl) in a calm outdoor scene drawn in
/// Flutter, the same colours for both (D70 "Drawn in Flutter"), and the
/// word in a white pill. The card chosen last time on this device is
/// marked (D70 "Every time, last marked"), so it is one tap.
class ChildChoiceScreen extends ConsumerWidget {
  const ChildChoiceScreen({
    super.key,
    required this.onBack,
    required this.onChosen,
  });

  /// Back to the picker A04.
  final VoidCallback onBack;

  /// Called after the choice is kept ([childGenderProvider]).
  final ValueChanged<ChildGender> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(childGenderProvider);
    return EntryCardsScreen(
      spec: EntryCardsSpec(
        keyPrefix: 'choice',
        title: (l10n) => l10n.choiceTitle,
        count: ChildGender.values.length,
        cardAspect: choiceCardAspect,
        cardBuilder: (context, i, width, height, mirror, onTap) => ChoiceCard(
          gender: ChildGender.values[i],
          width: width,
          height: height,
          mirror: mirror,
          last: last == ChildGender.values[i],
          onTap: onTap,
        ),
      ),
      onBack: onBack,
      onEnter: (i) {
        final gender = ChildGender.values[i];
        ref.read(childGenderProvider.notifier).choose(gender);
        onChosen(gender);
      },
    );
  }
}

/// Outer width / height of the choice cards (reference BK-110_01: about
/// 803 × 492 px).
const double choiceCardAspect = 1.63;

/// Where things sit inside a card, as fractions of the picture box
/// (Arabic: character on the left, word on the right, as in the
/// reference; English mirrors it, D46). Measured on BK-110_01.
abstract final class ChoiceCardLayout {
  /// Height of the character picture (1024 × 1024 file) per card height:
  /// the card shows the character from the hair to the hips.
  static const double characterHeight = 1.95;

  /// Middle of the visible character, as a share of the card width.
  static const double characterCenterX = 0.27;

  /// Top of the character (hair) below the card top, per card height.
  static const double characterTop = 0.03;

  /// The word pill: middle and size.
  static const Offset labelCenter = Offset(0.795, 0.48);
  static const double labelWidth = 0.33;
  static const double labelHeight = 0.245;

  /// The character, for the layout checks (the word stays off it).
  static Rect characterArea(IllustrationSpec spec, Size box) {
    final h = box.height * characterHeight;
    final b = spec.contentBounds;
    final figureWidth = (b.right - b.left) * h;
    final left = box.width * characterCenterX - figureWidth / 2;
    return Rect.fromLTWH(
      left,
      box.height * characterTop,
      figureWidth,
      box.height * (1 - characterTop),
    );
  }
}

/// One card of the choice: white frame and shadow as the picker cards,
/// the scene, the character and the word. The whole card is one button.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.gender,
    required this.width,
    required this.height,
    required this.mirror,
    required this.last,
    required this.onTap,
  });

  final ChildGender gender;

  /// Outer size (with the frame).
  final double width;
  final double height;

  /// English: picture flipped, word on the left (D46).
  final bool mirror;

  /// Chosen last time on this device (D70): ring and badge.
  final bool last;
  final VoidCallback onTap;

  IllustrationSpec get character => switch (gender) {
    ChildGender.boy => BenaaIllustrations.boyWave,
    ChildGender.girl => BenaaIllustrations.girlWave,
  };

  String label(AppLocalizations l10n) => switch (gender) {
    ChildGender.boy => l10n.choiceBoy,
    ChildGender.girl => l10n.choiceGirl,
  };

  /// White frame: 11 px of 803 in the reference (as the picker cards).
  static double frameOf(double width) => math.max(width * 11 / 803, 3);

  /// Outer corner radius: about 80 px of 803 in the reference.
  static double radiusOf(double width) =>
      math.max(width * 80 / 803, BenaaRadius.lg);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final picker = BenaaPickerPalette.of(tokens);
    final palette = BenaaChoicePalette.of(tokens);
    final frame = frameOf(width);
    // The last choice: a coloured frame, a little thicker.
    final ring = last ? math.max(frame * 1.6, 4.0) : frame;
    final outerRadius = radiusOf(width);
    final innerRadius = outerRadius - ring;
    final innerWidth = width - 2 * ring;
    final innerHeight = height - 2 * ring;
    final box = Size(innerWidth, innerHeight);
    final name = gender.name;
    final text = label(l10n);

    // Character picture: anchored by its visible part (contentBounds).
    final spec = character;
    final pictureSize = innerHeight * ChoiceCardLayout.characterHeight;
    final bounds = spec.contentBounds;
    final figureCenter =
        (bounds.left + bounds.right) / 2 * pictureSize; // in the picture
    var pictureLeft =
        innerWidth * ChoiceCardLayout.characterCenterX - figureCenter;
    if (mirror) {
      // Flipped: the visible middle moves to (1 - centre) of the picture.
      final flippedCenter =
          (1 - (bounds.left + bounds.right) / 2) * pictureSize;
      pictureLeft =
          innerWidth * (1 - ChoiceCardLayout.characterCenterX) - flippedCenter;
    }
    final pictureTop =
        innerHeight * ChoiceCardLayout.characterTop - bounds.top * pictureSize;

    Rect flip(Rect r) => mirror
        ? Rect.fromLTRB(
            innerWidth - r.right,
            r.top,
            innerWidth - r.left,
            r.bottom,
          )
        : r;

    final labelRect = flip(
      Rect.fromCenter(
        center: Offset(
          ChoiceCardLayout.labelCenter.dx * innerWidth,
          ChoiceCardLayout.labelCenter.dy * innerHeight,
        ),
        width: ChoiceCardLayout.labelWidth * innerWidth,
        height: ChoiceCardLayout.labelHeight * innerHeight,
      ),
    );
    final badge = math.max(innerHeight * 0.14, 22.0);
    final figure = flip(ChoiceCardLayout.characterArea(spec, box))
        .intersect(Offset.zero & box);

    return Semantics(
      key: Key('choiceCard_$name'),
      button: true,
      selected: last,
      label: text,
      hint: last ? l10n.choiceLastHint : null,
      excludeSemantics: true,
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.all(ring),
        decoration: BoxDecoration(
          color: last ? palette.lastMark : picker.cardFrame,
          borderRadius: BorderRadius.circular(outerRadius),
          border: picker.cardOutline == null
              ? null
              : Border.all(
                  color: picker.cardOutline!,
                  width: tokens.outlineWidth,
                ),
          boxShadow: [
            BoxShadow(
              color: picker.cardShadow,
              blurRadius: width * 0.03 + 4,
              offset: Offset(0, width * 0.008 + 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(innerRadius),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  key: Key('choiceScene_$name'),
                  painter: ChoiceScenePainter(palette: palette, mirror: mirror),
                ),
              ),
              Positioned(
                left: pictureLeft,
                top: pictureTop,
                width: pictureSize,
                height: pictureSize,
                child: BenaaIllustration(
                  spec,
                  key: Key('choicePicture_$name'),
                  width: pictureSize,
                  height: pictureSize,
                  flipX: mirror,
                ),
              ),
              // The boy picture has no rays by the hand; the girl's has
              // (AR-018). Painted for the boy so both cards look alike.
              if (gender == ChildGender.boy)
                Positioned(
                  // Just above and beside the hand (boy_wave.png: hand
                  // at x 0.63–0.76, y 0.13–0.24 of the picture).
                  left: mirror
                      ? pictureLeft + pictureSize * (1 - 0.84)
                      : pictureLeft + pictureSize * 0.75,
                  top: pictureTop + pictureSize * 0.06,
                  width: pictureSize * 0.09,
                  height: pictureSize * 0.09,
                  child: CustomPaint(
                    key: const Key('deco_choiceBoyRays'),
                    painter: _HandRaysPainter(
                      color: picker.accent,
                      mirror: mirror,
                      strokeWidth: math.max(pictureSize * 0.011, 2),
                    ),
                  ),
                ),
              // The character (invisible; layout tests).
              if (!figure.isEmpty)
                Positioned.fromRect(
                  rect: figure,
                  child: SizedBox.expand(key: Key('deco_choiceFigure_$name')),
                ),
              Positioned.fromRect(
                rect: labelRect,
                child: _Label(
                  key: Key('choiceLabel_$name'),
                  text: text,
                  palette: palette,
                  cardWidth: width,
                ),
              ),
              if (last)
                // On the outer top corner of the word pill, clear of the
                // character and the cloud.
                Positioned(
                  key: const Key('choiceLastMark'),
                  left:
                      (mirror ? labelRect.left : labelRect.right) - badge * 0.6,
                  top: labelRect.top - badge * 0.55,
                  child: _LastBadge(palette: palette, size: badge),
                ),
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: onTap),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The word «ولد» / «بنت» in a soft white pill (reference).
class _Label extends StatelessWidget {
  const _Label({
    super.key,
    required this.text,
    required this.palette,
    required this.cardWidth,
  });

  final String text;
  final BenaaChoicePalette palette;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final outline = palette.outline;
    return LayoutBuilder(
      builder: (context, box) => DecoratedBox(
        decoration: BoxDecoration(
          color: palette.labelFill,
          borderRadius: BorderRadius.circular(box.maxHeight / 2),
          border: outline == null ? null : Border.all(color: outline, width: 2),
          boxShadow: [
            BoxShadow(
              color: palette.labelShadow,
              blurRadius: box.maxHeight * 0.25,
              offset: Offset(0, box.maxHeight * 0.06),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: box.maxHeight * 0.3),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  // Reference: about 68 px for a 803 px card.
                  fontSize: cardWidth * 68 / 803,
                  fontWeight: BenaaFonts.extraBold,
                  color: palette.labelText,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round badge with a tick on the card chosen last time.
class _LastBadge extends StatelessWidget {
  const _LastBadge({required this.palette, required this.size});

  final BenaaChoicePalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.lastMark,
        shape: BoxShape.circle,
        border: Border.all(color: palette.lastMarkIcon, width: size * 0.08),
      ),
      child: Icon(
        Icons.check_rounded,
        size: size * 0.66,
        color: palette.lastMarkIcon,
      ),
    );
  }
}

/// Three short strokes by the waving hand (as in the reference).
class _HandRaysPainter extends CustomPainter {
  _HandRaysPainter({
    required this.color,
    required this.mirror,
    required this.strokeWidth,
  });

  final Color color;
  final bool mirror;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    // From the hand (bottom left) outwards (up and right).
    final rays = [
      (Offset(w * 0.08, h * 0.55), Offset(w * 0.12, h * 0.12)),
      (Offset(w * 0.3, h * 0.62), Offset(w * 0.6, h * 0.2)),
      (Offset(w * 0.42, h * 0.86), Offset(w * 0.9, h * 0.62)),
    ];
    for (final (a, b) in rays) {
      Offset f(Offset o) => mirror ? Offset(w - o.dx, o.dy) : o;
      canvas.drawLine(f(a), f(b), paint);
    }
  }

  @override
  bool shouldRepaint(_HandRaysPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// The calm outdoor scene of the choice cards (reference BK-110_01b):
/// lilac sky fading to blush, a small cloud on the word side, soft green
/// hills, a bush and leaves in the bottom corner on the word side. All
/// colours from [BenaaChoicePalette]; [mirror] flips it (English).
class ChoiceScenePainter extends CustomPainter {
  ChoiceScenePainter({required this.palette, required this.mirror});

  final BenaaChoicePalette palette;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (mirror) {
      canvas
        ..save()
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.skyTop, palette.skyMiddle, palette.skyLow],
          stops: const [0, 0.55, 0.85],
        ).createShader(rect),
    );
    final outline = palette.outline;
    final stroke = outline == null
        ? null
        : (Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    void fill(Path path, Color color) {
      canvas.drawPath(path, Paint()..color = color);
      if (stroke != null) canvas.drawPath(path, stroke);
    }

    // Cloud: three soft bumps on a flat base, top right.
    final cloud = Path();
    final cx = w * 0.86;
    final cy = h * 0.2;
    final cr = h * 0.06;
    cloud
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: cr * 1.15))
      ..addOval(
        Rect.fromCircle(
          center: Offset(cx - cr * 1.3, cy + cr * 0.4),
          radius: cr * 0.8,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(cx + cr * 1.3, cy + cr * 0.45),
          radius: cr * 0.75,
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            cx - cr * 2.1,
            cy + cr * 0.3,
            cx + cr * 2.1,
            cy + cr * 1.2,
          ),
          Radius.circular(cr * 0.45),
        ),
      );
    fill(cloud, palette.cloud);

    // Far hill: a long low slope rising to the right.
    final far = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.5, h * 0.74, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    fill(far, palette.hillFar);

    // Bush on the far hill, between the character and the word.
    final bush = Path();
    final bx = w * 0.56;
    final by = h * 0.83;
    final br = h * 0.055;
    for (final (dx, dy, r) in [
      (-1.4, 0.3, 0.8),
      (-0.5, -0.2, 1.0),
      (0.6, -0.1, 0.95),
      (1.5, 0.35, 0.75),
    ]) {
      bush.addOval(
        Rect.fromCircle(
          center: Offset(bx + dx * br, by + dy * br),
          radius: r * br,
        ),
      );
    }
    fill(bush, palette.leaf);

    // Near hill: rises to the right, in front of the bush.
    final near = Path()
      ..moveTo(0, h * 0.95)
      ..quadraticBezierTo(w * 0.45, h * 0.82, w, h * 0.86)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    fill(near, palette.hill);
    final front = Path()
      ..moveTo(w * 0.3, h)
      ..quadraticBezierTo(w * 0.7, h * 0.9, w, h * 0.94)
      ..lineTo(w, h)
      ..close();
    fill(front, palette.hillNear);

    // Leaves in the bottom corner (word side): a stem with five leaves.
    void leaf(Offset base, double length, double angle, Color color) {
      canvas
        ..save()
        ..translate(base.dx, base.dy)
        ..rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(length * 0.45, -length * 0.32, length, 0)
        ..quadraticBezierTo(length * 0.45, length * 0.32, 0, 0)
        ..close();
      fill(p, color);
      canvas.restore();
    }

    final lx = w * 0.95;
    final ly = h * 1.02;
    final l = h * 0.2;
    leaf(Offset(lx, ly), l * 1.1, -math.pi * 0.62, palette.leafDark);
    leaf(Offset(lx, ly - l * 0.25), l, -math.pi * 0.8, palette.leaf);
    leaf(Offset(lx, ly - l * 0.4), l * 0.95, -math.pi * 0.42, palette.leaf);
    leaf(Offset(lx - l * 0.1, ly), l * 0.9, -math.pi * 0.95, palette.leafDark);
    leaf(
      Offset(lx, ly - l * 0.65),
      l * 0.75,
      -math.pi * 0.55,
      palette.leafDark,
    );

    // A small leaf group in the bottom corner on the character side.
    final sx = w * 0.04;
    leaf(Offset(sx, h * 1.0), l * 0.8, -math.pi * 0.4, palette.leaf);
    leaf(Offset(sx, h * 1.0), l * 0.65, -math.pi * 0.62, palette.leafDark);

    if (mirror) canvas.restore();
  }

  @override
  bool shouldRepaint(ChoiceScenePainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.mirror != mirror;
}
