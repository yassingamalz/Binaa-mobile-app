import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// One illustration requested in `docs/project/ASSET_REQUESTS.md`.
///
/// The PNG lives at [assetPath] (declared in pubspec.yaml). All BK-033
/// assets are delivered (AR-003 – AR-006); if a file is ever missing,
/// [BinaaIllustration] falls back to a labelled grey placeholder with the
/// request ID and the file name (D25; placeholders never ship).
@immutable
class IllustrationSpec {
  const IllustrationSpec({
    required this.requestId,
    required this.directory,
    required this.fileName,
    required this.aspectRatio,
    this.contentBounds = const Rect.fromLTRB(0, 0, 1, 1),
  });

  /// Asset request ID, e.g. `AR-004`.
  final String requestId;

  /// Destination folder inside the app, e.g. `assets/illustrations/characters`.
  final String directory;

  /// File name from the asset request, e.g. `boy_cheer.png`.
  final String fileName;

  /// Width / height of the final asset (from the asset request format).
  final double aspectRatio;

  /// Visible (non-transparent) part of the image as fractions of its width
  /// and height, measured on the delivered PNG (alpha > 40 / 255). Layouts
  /// and the BK-095 overlap checks use it instead of the transparent
  /// padding around characters and icons.
  final Rect contentBounds;

  String get assetPath => '$directory/$fileName';

  /// Developer label shown on the placeholder (an identifier, not UI copy).
  String get placeholderLabel => '$requestId\n$fileName';
}

/// Catalogue of the illustrations of the welcome and child screens
/// (AR-003 – AR-006, integrated 2026-12-06).
abstract final class BinaaIllustrations {
  static const String _scenes = 'assets/illustrations/scenes';
  static const String _characters = 'assets/illustrations/characters';
  static const String _worlds = 'assets/illustrations/worlds';
  static const String _decor = 'assets/illustrations/decor';

  // AR-015 – welcome scene (BK-103): the portrait background
  // BK-103_01b cropped to y 400–1080 (shelf, boy, specialist with the
  // blocks and the wave under the table). The top corner wave and the
  // bottom wave band are painted in code. Content (plant, characters,
  // table and wave) starts 8 % below the top; the strip above is the
  // plain lilac wall, where the tagline and page dots sit as in the
  // reference.
  static const welcomePortraitScene = IllustrationSpec(
    requestId: 'AR-015',
    directory: _scenes,
    fileName: 'welcome_portrait_scene.png',
    aspectRatio: 941 / 680,
    // The bottom 5 % fades out on the screen (2 % is under the title).
    contentBounds: Rect.fromLTRB(0, 0.08, 1, 0.98),
  );

  // AR-016 / AR-017 – picker cards (BK-103, A04): the picture inside the
  // white frame of each card of BK-103_02 / BK-103_03 (the rounded
  // corners still hold a bit of the outside: clipped in code). Characters
  // on the left, the empty side (for the title) on the right.
  static const pickerCardSkills = IllustrationSpec(
    requestId: 'AR-016',
    directory: _scenes,
    fileName: 'picker_card_skills.png',
    aspectRatio: 810 / 434,
  );
  static const pickerCardParent = IllustrationSpec(
    requestId: 'AR-016',
    directory: _scenes,
    fileName: 'picker_card_parent.png',
    aspectRatio: 809 / 380,
  );
  static const pickerCardSpecialist = IllustrationSpec(
    requestId: 'AR-017',
    directory: _scenes,
    fileName: 'picker_card_specialist.png',
    aspectRatio: 1465 / 720,
  );

  // AR-016 – picker background (BK-103, A04, user review 2026-12-07):
  // BK-103_02c (no waves) with the cards removed: soft lilac gradient,
  // clouds left and right at the top, leaf sprigs in the bottom corners.
  // The waves are painted in code on top of it.
  static const pickerBackground = IllustrationSpec(
    requestId: 'AR-016',
    directory: _scenes,
    fileName: 'picker_background.png',
    aspectRatio: 941 / 1671,
  );

  // AR-014 – splash scene (BK-102): the reference BK-102_01 cropped to
  // the top 941 x 1455 (bar and bottom waves are painted in code).
  static const splashScene = IllustrationSpec(
    requestId: 'AR-014',
    directory: _scenes,
    fileName: 'splash_scene.png',
    aspectRatio: 941 / 1455,
  );

  // AR-010 – picture of today's training card on the child home (C01,
  // BK-099): the inside of the card of the reference BK-099_01, its text
  // and button painted over with the background, 1200 x 417. The cheering
  // boy is on the LEFT (end side in Arabic); it is flipped in English.
  static const childHomeTraining = IllustrationSpec(
    requestId: 'AR-010',
    directory: _scenes,
    fileName: 'child_home_training.jpg',
    aspectRatio: 1200 / 417,
  );

  // AR-010 – the boy's hair and the golden sparks above the card in
  // BK-099_01 (x 360–740, y 150–206), transparent: drawn over the card's
  // top edge so the boy comes out of the card as in the reference. 380 x 56.
  static const childHomeTrainingTop = IllustrationSpec(
    requestId: 'AR-010',
    directory: _scenes,
    fileName: 'child_home_training_top.png',
    aspectRatio: 380 / 56,
  );

  // AR-004 – 1024 x 1024, transparent.
  static const boyCheer = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_cheer.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.245, 0.023, 0.75, 0.979),
  );
  static const boyPoint = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_point.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.242, 0.013, 0.847, 0.986),
  );
  static const boyListen = IllustrationSpec(
    requestId: 'AR-037',
    directory: _characters,
    fileName: 'boy_listen.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.310, 0.013, 0.690, 0.986),
  );
  static const boyWave = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_wave.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.249, 0.014, 0.765, 0.985),
  );
  static const boyAvatar = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_avatar.png',
    aspectRatio: 1,
  );

  // AR-018 – the girl matching the boy (BK-110), cleaned from the files
  // as delivered by tool/assets/clean_ar018.py (halo removed, opaque,
  // 1024 × 1024 framed like boy_*.png).
  static const girlWave = IllustrationSpec(
    requestId: 'AR-018',
    directory: _characters,
    fileName: 'girl_wave.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.210, 0.014, 0.789, 0.983),
  );
  static const girlCheer = IllustrationSpec(
    requestId: 'AR-018',
    directory: _characters,
    fileName: 'girl_cheer.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.212, 0.024, 0.788, 0.978),
  );
  static const girlPoint = IllustrationSpec(
    requestId: 'AR-018',
    directory: _characters,
    fileName: 'girl_point.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.195, 0.013, 0.804, 0.985),
  );
  static const girlListen = IllustrationSpec(
    requestId: 'AR-037',
    directory: _characters,
    fileName: 'girl_listen.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.242, 0.013, 0.757, 0.986),
  );
  static const girlAvatar = IllustrationSpec(
    requestId: 'AR-018',
    directory: _characters,
    fileName: 'girl_avatar.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.031, 0.028, 0.968, 0.994),
  );

  // AR-005 – 512 x 512, transparent.
  static IllustrationSpec world(String fileName) => IllustrationSpec(
    requestId: 'AR-005',
    directory: _worlds,
    fileName: fileName,
    aspectRatio: 1,
    contentBounds: _worldBounds[fileName] ?? const Rect.fromLTRB(0, 0, 1, 1),
  );

  /// Visible part of each world icon (measured on the AR-005 files).
  static const Map<String, Rect> _worldBounds = {
    'world_emotions.png': Rect.fromLTRB(0.104, 0.154, 0.885, 0.883),
    'world_focus.png': Rect.fromLTRB(0.104, 0.152, 0.896, 0.928),
    'world_independence.png': Rect.fromLTRB(0.127, 0.1, 0.898, 0.926),
    'world_learning.png': Rect.fromLTRB(0.035, 0.184, 0.932, 0.885),
    'world_motor.png': Rect.fromLTRB(0.143, 0.1, 0.977, 0.934),
    'world_shapes_colors.png': Rect.fromLTRB(0.082, 0.145, 0.92, 0.865),
    'world_sounds.png': Rect.fromLTRB(0.061, 0.131, 0.924, 0.873),
    'world_speech.png': Rect.fromLTRB(0.086, 0.158, 0.887, 0.881),
    'world_thinking.png': Rect.fromLTRB(0.047, 0.107, 0.914, 0.9),
  };

  // AR-006 – decorations (no placeholder: purely decorative).
  // deco_plants_corner 1024 x 1024, deco_hills 2172 x 724.
  static const decoPlantsCorner = IllustrationSpec(
    requestId: 'AR-006',
    directory: _decor,
    fileName: 'deco_plants_corner.png',
    aspectRatio: 1,
    contentBounds: Rect.fromLTRB(0.269, 0.109, 0.99, 0.952),
  );
  static const decoHills = IllustrationSpec(
    requestId: 'AR-006',
    directory: _decor,
    fileName: 'deco_hills.png',
    aspectRatio: 2172 / 724,
    contentBounds: Rect.fromLTRB(0, 0.472, 1, 0.872),
  );
}

/// Fade-in of an illustration that was not in the image cache yet.
const Duration illustrationFadeIn = Duration(milliseconds: 220);

/// Shows the PNG of [spec]: an empty box of the same size while it loads,
/// then the picture fades in; a labelled placeholder only if the file is
/// missing (development).
class BinaaIllustration extends StatelessWidget {
  const BinaaIllustration(
    this.spec, {
    super.key,
    this.width,
    this.height,
    this.semanticLabel,
    this.mirrorInLtr = false,
    this.showPlaceholder = true,
    this.circle = false,
    this.flipX = false,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final IllustrationSpec spec;
  final double? width;
  final double? height;

  /// Screen-reader label; null means decorative (excluded from semantics).
  final String? semanticLabel;

  /// Flip the real image horizontally in LTR. Used for characters drawn for
  /// the RTL layout of the references (e.g. pointing towards the content).
  final bool mirrorInLtr;

  /// False for decorations: nothing is shown until the file exists.
  final bool showPlaceholder;

  /// Clip to a circle (avatars).
  final bool circle;

  /// Always flip the image horizontally (e.g. a corner decoration used in
  /// the opposite corner).
  final bool flipX;

  /// How the image fills the box. With [BoxFit.cover] give both [width]
  /// and [height]; the aspect ratio of [spec] is then not enforced.
  final BoxFit fit;

  /// Alignment of the image inside the box (useful with [BoxFit.cover]).
  final Alignment alignment;

  /// Whether the image is drawn mirrored in [direction].
  bool isFlipped(TextDirection direction) =>
      flipX != (mirrorInLtr && direction == TextDirection.ltr);

  @override
  Widget build(BuildContext context) {
    final placeholder = showPlaceholder
        ? IllustrationPlaceholder(spec: spec, circle: circle)
        : const SizedBox.shrink();
    final flipped = isFlipped(Directionality.of(context));
    Widget image = Image.asset(
      spec.assetPath,
      fit: fit,
      alignment: alignment,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        // While the file loads the box stays empty and the picture fades
        // in (BK-105: the labelled placeholder flashed on the welcome
        // screen). The placeholder is shown only if the file is missing.
        final shown = flipped
            ? Transform.flip(flipX: true, child: child)
            : child;
        if (wasSynchronouslyLoaded) return shown;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: illustrationFadeIn,
          curve: Curves.easeOut,
          child: shown,
        );
      },
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
    if (circle) image = ClipOval(child: image);
    Widget result = SizedBox(
      width: width,
      height: height,
      child: fit == BoxFit.cover
          ? image
          : AspectRatio(aspectRatio: spec.aspectRatio, child: image),
    );
    result = semanticLabel == null
        ? ExcludeSemantics(child: result)
        : Semantics(label: semanticLabel, image: true, child: result);
    return result;
  }
}

/// Grey rounded box with the asset request ID and file name.
class IllustrationPlaceholder extends StatelessWidget {
  const IllustrationPlaceholder({
    super.key,
    required this.spec,
    this.circle = false,
  });

  final IllustrationSpec spec;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return DecoratedBox(
      key: ValueKey('placeholder:${spec.fileName}'),
      decoration: BoxDecoration(
        color: tokens.placeholder,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(BinaaRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BinaaSpacing.xs),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              spec.placeholderLabel,
              textAlign: TextAlign.center,
              // Identifier: always LTR, whatever the app language.
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.onPlaceholder,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
