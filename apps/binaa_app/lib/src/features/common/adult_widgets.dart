/// Building blocks of the adult screens (A03, A05, A06, S01, admin-only):
/// a calm page with a small logo, a title and one or two readable columns,
/// and the digit keypad of the adult gate and the specialist PIN.
///
/// Design-system tokens only; the layout follows the text direction (RTL
/// in Arabic, LTR in English) and fits phones and tablets in both
/// orientations (one centred column, two on wide screens).
/// Phones are held in portrait on these pages, like the welcome screen
/// and the picker (D53).
library;

import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/binaa_logo.dart';
import '../../common/illustrations.dart';
import '../../common/orientation_lock.dart';
import '../../common/portrait_backdrop.dart';
import '../../picker/picker_screen.dart' show pickerCardAspect;
import '../../welcome/welcome_background.dart';
import '../../welcome/welcome_waves.dart';
import 'adult_text_scale.dart';

/// The small existing picture beside the title of an adult page (UX U20).
/// Decorative: no meaning is lost without it.
enum AdultPicture {
  /// Parents (picker card).
  family(BinaaIllustrations.pickerCardParent, Alignment(-0.62, 0)),

  /// Specialist at the desk (picker card).
  specialist(BinaaIllustrations.pickerCardSpecialist, Alignment(-0.92, 0)),

  /// Waving boy.
  boy(BinaaIllustrations.boyWave, Alignment.topCenter),

  /// Waving girl.
  girl(BinaaIllustrations.girlWave, Alignment.topCenter);

  const AdultPicture(this.spec, this.alignment);

  final IllustrationSpec spec;

  /// Part of the picture shown in the circle.
  final Alignment alignment;
}

/// A scrolling adult page (UX U20): the soft gradient and the top corner
/// wave of the welcome screen (still), the app's square back button and a
/// small logo, then the title beside a small [picture], the subtitle and
/// [children] in one column.
///
/// On wide screens (tablets in landscape) the page has two columns:
/// the two parts of [AdultPage.twoColumns], or with [largePicture] the
/// picture and [children].
class AdultPage extends StatelessWidget {
  const AdultPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.onBack,
    this.backKey = const Key('adultBackButton'),
    this.showLogo = true,
    this.picture,
    this.largePicture = false,
  }) : second = const [];

  /// A page whose content has two parts: side by side on wide screens,
  /// [second] below [first] elsewhere.
  const AdultPage.twoColumns({
    super.key,
    required this.title,
    required List<Widget> first,
    required this.second,
    this.subtitle,
    this.onBack,
    this.backKey = const Key('adultBackButton'),
    this.showLogo = true,
    this.picture,
  }) : children = first,
       largePicture = false;

  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Second column on wide screens; below [children] elsewhere.
  final List<Widget> second;

  /// Back button (and system back); none when null.
  final VoidCallback? onBack;
  final Key backKey;
  final bool showLogo;
  final AdultPicture? picture;

  /// Wide screens: [picture] large in a column of its own beside the title
  /// and [children] (short pages: sign-in, PIN).
  final bool largePicture;

  /// Width of one readable column on tablets.
  static const double maxWidth = 680;

  /// Width of the two columns together, and the screen width from which
  /// they stand side by side.
  static const double maxWideWidth = 1080;
  static const double wideFrom = 840;

  /// Text larger than this leaves the title the whole width.
  static const double _pictureUpToScale = 1.3;

  static const double _headerHeight =
      BinaaSizes.minTouchTarget + BinaaSpacing.md;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideFrom;

  @override
  Widget build(BuildContext context) =>
      AdultTextScale(child: Builder(builder: _page));

  Widget _page(BuildContext context) {
    final back = onBack;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final wide = isWide(context);
    final big = wide && largePicture && picture != null;
    final columns = wide && second.isNotEmpty;
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) > _pictureUpToScale;
    final head = _PageTitle(
      title: title,
      subtitle: subtitle,
      picture: big || largeText ? null : picture,
    );
    Widget column(List<Widget> items) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items);
    final Widget body;
    if (big) {
      body = Row(
        children: [
          Expanded(child: _LargePicture(picture!)),
          const SizedBox(width: BinaaSpacing.xxl),
          Expanded(child: column([head, ...children, ...second])),
        ],
      );
    } else if (columns) {
      body = column([
        head,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: column(children)),
            const SizedBox(width: BinaaSpacing.lg),
            Expanded(child: column(second)),
          ],
        ),
      ]);
    } else {
      body = column([head, ...children, ...second]);
    }
    return _PhonePortrait(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back?.call();
        },
        child: Scaffold(
          backgroundColor: BinaaWelcomePalette.of(BinaaTokens.of(context))
              .backgroundCenter,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const _AdultBackground(),
              SafeArea(
                // The content scrolls to the screen edge.
                bottom: false,
                child: Column(
                  children: [
                    SizedBox(
                      height: _headerHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (showLogo) const BinaaLogo(height: 52),
                          if (back != null)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: BinaaSpacing.md,
                                ),
                                child: PortraitBackButton(
                                  key: backKey,
                                  width: BinaaSizes.minTouchTarget,
                                  onPressed: back,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          BinaaSpacing.lg,
                          BinaaSpacing.sm,
                          BinaaSpacing.lg,
                          BinaaSpacing.xl + bottomInset,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: big || columns
                                  ? maxWideWidth
                                  : maxWidth,
                            ),
                            child: body,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient and top corner wave of the welcome screen, still. The wave is
/// at most as big as on a large phone, so it stays off the reading area.
class _AdultBackground extends StatelessWidget {
  const _AdultBackground();

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaWelcomePalette.of(tokens);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final size = MediaQuery.sizeOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(gradient: palette.background(rtl: rtl)),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: math.min(size.height, _waveScreenHeight),
          child: IgnorePointer(
            child: CustomPaint(
              key: const Key('adultWave'),
              painter: WelcomeWavesPainter(
                palette: palette,
                phase: 0,
                mirror: !rtl,
                outlineWidth: tokens.outlineWidth,
                band: false,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The wave is drawn as on a screen of this height
  /// ([WelcomeWaves.yScale]).
  static const double _waveScreenHeight = 480;
}

/// Title (a header for screen readers) and subtitle, beside the round
/// picture.
class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, this.subtitle, this.picture});

  final String title;
  final String? subtitle;
  final AdultPicture? picture;

  static const double _pictureSize = 72;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final align = picture == null ? TextAlign.center : TextAlign.start;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: WholeWordsText(
            title,
            textAlign: align,
            style: text.headlineSmall?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (subtitle case final line?)
          Padding(
            padding: const EdgeInsets.only(top: BinaaSpacing.xs),
            child: Text(
              line,
              textAlign: align,
              style: text.bodyLarge?.copyWith(color: tokens.inkMuted),
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: picture == null
          ? words
          : Row(
              children: [
                BinaaIllustration(
                  picture!.spec,
                  key: const Key('adultPicture'),
                  width: _pictureSize,
                  height: _pictureSize,
                  circle: true,
                  fit: BoxFit.cover,
                  alignment: picture!.alignment,
                ),
                const SizedBox(width: BinaaSpacing.md),
                Expanded(child: words),
              ],
            ),
    );
  }
}

/// The picture in a column of its own (wide screens).
class _LargePicture extends StatelessWidget {
  const _LargePicture(this.picture);

  final AdultPicture picture;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
      // Framed like its card on the picker; the picture is a little larger
      // than the frame, whose own rounded corners would show otherwise.
      final radius = width * 92 / 834;
      const frame = BinaaSpacing.xs;
      final height = width / pickerCardAspect;
      return Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(frame),
        decoration: BoxDecoration(
          color: palette.cardFrame,
          borderRadius: BorderRadius.circular(radius),
          border: palette.cardOutline == null
              ? null
              : Border.all(color: palette.cardOutline!),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius - frame),
          child: Transform.scale(
            scale: 1.04,
            child: BinaaIllustration(
              picture.spec,
              key: const Key('adultPicture'),
              width: width,
              height: height,
              fit: BoxFit.cover,
              alignment: Alignment.centerLeft,
            ),
          ),
        ),
      );
    },
  );
}

/// A text that gets smaller only when its longest word does not fit the
/// line, so large system text never breaks a word in two.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      );
      final base = DefaultTextStyle.of(context).style.merge(style);
      var widest = 0.0;
      for (final word in text.split(RegExp(r'\s+'))) {
        painter
          ..text = TextSpan(text: word, style: base)
          ..layout();
        widest = math.max(widest, painter.width);
      }
      painter.dispose();
      final size = base.fontSize;
      final fits = widest <= constraints.maxWidth || size == null;
      return Text(
        text,
        textAlign: textAlign,
        style: fits
            ? style
            : base.copyWith(
                fontSize: size * constraints.maxWidth / widest * 0.98,
              ),
      );
    },
  );
}

/// A card of an adult page: rounded surface with an outline.
class AdultCard extends StatelessWidget {
  const AdultCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    // A Material (not a decorated box), so switches and list tiles inside
    // show their ink.
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: Material(
        color: tokens.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          side: BorderSide(color: tokens.outline, width: tokens.outlineWidth),
        ),
        child: Padding(
          padding: padding ?? const EdgeInsets.all(BinaaSpacing.md),
          child: child,
        ),
      ),
    );
  }
}

/// A short message of an adult page: error (red) or information.
class AdultMessage extends StatelessWidget {
  const AdultMessage(this.text, {super.key, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final color = error ? tokens.error : tokens.ink;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.info_outline_rounded,
              color: color,
              size: BinaaSizes.icon,
            ),
            const SizedBox(width: BinaaSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text link of an adult page (48 dp high).
class AdultLink extends StatelessWidget {
  const AdultLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: tokens.primaryDark,
        minimumSize: const Size(
          BinaaSizes.minTouchTarget,
          BinaaSizes.minTouchTarget,
        ),
      ),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// The digits typed so far, as filled boxes ([obscure] for a PIN) or
/// digits (the gate's answer).
class DigitBoxes extends StatelessWidget {
  const DigitBoxes({
    super.key,
    required this.value,
    required this.slots,
    this.obscure = false,
    this.label,
  });

  final String value;
  final int slots;
  final bool obscure;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final style = Theme.of(context).textTheme.headlineSmall
        ?.copyWith(color: tokens.ink, fontWeight: FontWeight.w700);
    return Semantics(
      label: label,
      value: obscure ? '${value.length}' : value,
      child: ExcludeSemantics(
        child: Directionality(
          // Digits are typed left to right in both languages (D43).
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < slots; i++)
                Container(
                  width: 36,
                  height: 44,
                  margin: const EdgeInsets.symmetric(
                    horizontal: BinaaSpacing.xs,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(BinaaRadius.sm),
                    border: Border.all(
                      color: i == value.length
                          ? tokens.focus
                          : tokens.outlineStrong,
                      width: tokens.outlineWidth,
                    ),
                  ),
                  child: i < value.length
                      ? (obscure
                            ? Icon(Icons.circle, size: 12, color: tokens.ink)
                            : Text(value[i], style: style))
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A phone-style digit keypad: 1–9, then delete, 0, confirm. Keys are at
/// least 48 dp; keys get `Key('keypad_<digit>')`, `keypad_delete`,
/// `keypad_ok`.
class DigitKeypad extends StatelessWidget {
  const DigitKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    required this.onConfirm,
    this.keySize = 56,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onConfirm;
  final double keySize;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.titleLarge
        ?.copyWith(color: tokens.ink, fontWeight: FontWeight.w700);
    Widget key(String id, Widget child, VoidCallback? onTap, {String? label}) =>
        Padding(
          padding: const EdgeInsets.all(BinaaSpacing.xs),
          child: Semantics(
            button: true,
            label: label,
            child: Material(
              color: id == 'ok' ? tokens.primary : tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BinaaRadius.md),
                side: BorderSide(
                  color: tokens.outline,
                  width: tokens.outlineWidth,
                ),
              ),
              child: InkWell(
                key: Key('keypad_$id'),
                borderRadius: BorderRadius.circular(BinaaRadius.md),
                onTap: onTap,
                child: SizedBox(
                  width: keySize,
                  height: BinaaSizes.minTouchTarget,
                  // Large text: the digit fills the key, never cut.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(BinaaSpacing.xxs),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    Widget digit(String d) => key(d, Text(d, style: style), () => onDigit(d));
    return Directionality(
      // Phone keypad order in both languages (D43: Western digits).
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(mainAxisSize: MainAxisSize.min, children: [...row.map(digit)]),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              key(
                'delete',
                Icon(Icons.backspace_outlined, color: tokens.ink),
                onDelete,
                label: l10n.keypadDelete,
              ),
              digit('0'),
              key(
                'ok',
                Icon(Icons.check_rounded, color: tokens.onPrimary),
                onConfirm,
                label: l10n.keypadConfirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Holds phones (short side < 600) in portrait while an adult page is
/// shown (D53, [OrientationLock]); tablets stay free.
class _PhonePortrait extends StatefulWidget {
  const _PhonePortrait({required this.child});

  final Widget child;

  @override
  State<_PhonePortrait> createState() => _PhonePortraitState();
}

class _PhonePortraitState extends State<_PhonePortrait> {
  Object? _lock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lock == null &&
        MediaQuery.sizeOf(context).shortestSide < BinaaBreakpoints.medium) {
      _lock = OrientationLock.request(OrientationLock.portrait);
    }
  }

  @override
  void dispose() {
    final lock = _lock;
    if (lock != null) OrientationLock.release(lock);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
