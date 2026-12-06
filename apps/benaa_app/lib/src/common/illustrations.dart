import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// One illustration requested in `docs/project/ASSET_REQUESTS.md`.
///
/// The final PNG goes to [assetPath] (declared in pubspec.yaml). Until the
/// file exists, [BenaaIllustration] shows a labelled grey placeholder with
/// the request ID and the file name (D25; placeholders never ship).
@immutable
class IllustrationSpec {
  const IllustrationSpec({
    required this.requestId,
    required this.directory,
    required this.fileName,
    required this.aspectRatio,
  });

  /// Asset request ID, e.g. `AR-004`.
  final String requestId;

  /// Destination folder inside the app, e.g. `assets/illustrations/characters`.
  final String directory;

  /// File name from the asset request, e.g. `boy_cheer.png`.
  final String fileName;

  /// Width / height of the final asset (from the asset request format).
  final double aspectRatio;

  String get assetPath => '$directory/$fileName';

  /// Developer label shown on the placeholder (an identifier, not UI copy).
  String get placeholderLabel => '$requestId\n$fileName';
}

/// Catalogue of the BK-032 illustrations (AR-003 – AR-006).
abstract final class BenaaIllustrations {
  static const String _scenes = 'assets/illustrations/scenes';
  static const String _characters = 'assets/illustrations/characters';
  static const String _worlds = 'assets/illustrations/worlds';
  static const String _decor = 'assets/illustrations/decor';

  // AR-003 – 1600 x 1200.
  static const welcomeHero = IllustrationSpec(
    requestId: 'AR-003',
    directory: _scenes,
    fileName: 'welcome_hero.png',
    aspectRatio: 4 / 3,
  );

  // AR-004 – 1024 x 1024, transparent.
  static const boyCheer = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_cheer.png',
    aspectRatio: 1,
  );
  static const boyPoint = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_point.png',
    aspectRatio: 1,
  );
  static const boyWave = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_wave.png',
    aspectRatio: 1,
  );
  static const boyAvatar = IllustrationSpec(
    requestId: 'AR-004',
    directory: _characters,
    fileName: 'boy_avatar.png',
    aspectRatio: 1,
  );

  // AR-005 – 512 x 512, transparent.
  static IllustrationSpec world(String fileName) => IllustrationSpec(
    requestId: 'AR-005',
    directory: _worlds,
    fileName: fileName,
    aspectRatio: 1,
  );

  // AR-006 – decorations (no placeholder: purely decorative).
  static const decoPlantsCorner = IllustrationSpec(
    requestId: 'AR-006',
    directory: _decor,
    fileName: 'deco_plants_corner.png',
    aspectRatio: 1,
  );
  static const decoHills = IllustrationSpec(
    requestId: 'AR-006',
    directory: _decor,
    fileName: 'deco_hills.png',
    aspectRatio: 4,
  );
}

/// Shows the final PNG of [spec] when it is bundled; otherwise (file still
/// missing, or while loading) a labelled placeholder of the same aspect
/// ratio. Dropping the PNG at [IllustrationSpec.assetPath] replaces the
/// placeholder without code changes.
class BenaaIllustration extends StatelessWidget {
  const BenaaIllustration(
    this.spec, {
    super.key,
    this.width,
    this.height,
    this.semanticLabel,
    this.mirrorInLtr = false,
    this.showPlaceholder = true,
    this.circle = false,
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

  @override
  Widget build(BuildContext context) {
    final placeholder = showPlaceholder
        ? IllustrationPlaceholder(spec: spec, circle: circle)
        : const SizedBox.shrink();
    final ltr = Directionality.of(context) == TextDirection.ltr;
    Widget image = Image.asset(
      spec.assetPath,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (frame == null && !wasSynchronouslyLoaded) return placeholder;
        // Only the real image is mirrored; the placeholder label stays
        // readable.
        return mirrorInLtr && ltr
            ? Transform.flip(flipX: true, child: child)
            : child;
      },
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
    if (circle) image = ClipOval(child: image);
    Widget result = SizedBox(
      width: width,
      height: height,
      child: AspectRatio(aspectRatio: spec.aspectRatio, child: image),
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
    return DecoratedBox(
      key: ValueKey('placeholder:${spec.fileName}'),
      decoration: BoxDecoration(
        color: BenaaColors.placeholder,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(BenaaRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BenaaSpacing.xs),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              spec.placeholderLabel,
              textAlign: TextAlign.center,
              // Identifier: always LTR, whatever the app language.
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: BenaaColors.onPlaceholder,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
