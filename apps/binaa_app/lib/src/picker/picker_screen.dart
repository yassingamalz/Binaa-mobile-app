import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/binaa_logo.dart';
import '../common/entry_header.dart';
import '../common/illustrations.dart';
import '../common/portrait_backdrop.dart';
import '../common/shared_text_height.dart';
import '../welcome/welcome_waves.dart';

/// The areas a person can open from the picker A04 (D54, D57). More
/// modules are added here later (D10): the cards are laid out two per
/// page, so a new area only needs a new [PickerEntry].
enum PickerArea {
  /// تنمية المهارات / Skill Building: child mode (C01, landscape).
  skillBuilding,

  /// ولي الأمر / Parent area (P01; portrait coming-soon page for now).
  parent,

  /// الأخصائي / Specialist area (S01; portrait coming-soon page for now).
  specialist,

  /// الإدارة / Admin: only "use the web dashboard" (BK-040, FR-ID-04).
  admin,
}

/// One card of the picker: its picture, where the picture may be cut,
/// the characters in it and the empty part that holds the title.
///
/// All rects are fractions of the picture as drawn (characters on the
/// left, as in the Arabic reference); English flips the picture and the
/// rects with it (D46).
@immutable
class PickerEntry {
  const PickerEntry({
    required this.area,
    required IllustrationSpec this.picture,
    required this.figures,
    required this.titleArea,
    this.pictureAlignment = Alignment.centerLeft,
  }) : icon = null;

  /// A card with a big [icon] on a plain tint instead of a picture.
  const PickerEntry.icon({
    required this.area,
    required IconData this.icon,
    required this.figures,
    required this.titleArea,
  }) : picture = null,
       pictureAlignment = Alignment.centerLeft;

  final PickerArea area;

  /// Null for a card with an [icon].
  final IllustrationSpec? picture;

  /// Drawn in the first of [figures].
  final IconData? icon;

  /// The characters and objects of the picture (the title stays off
  /// them; the layout tests check it).
  final List<Rect> figures;

  /// The empty part of the picture (sky) where the title goes, as a
  /// fraction of the picture box of the card.
  final Rect titleArea;

  /// Where the picture is anchored when the common card shape cuts a
  /// little of it (the other side, plain sky or grass, is cut).
  final Alignment pictureAlignment;

  String title(AppLocalizations l10n) => switch (area) {
    PickerArea.skillBuilding => l10n.skillBuildingTitle,
    PickerArea.parent => l10n.pickerParent,
    PickerArea.specialist => l10n.pickerSpecialist,
    PickerArea.admin => l10n.pickerAdmin,
  };

  /// The card of a person who is admin besides other roles (BK-040). Not
  /// in [all]: the demo build has no accounts, so no admin.
  static const PickerEntry admin = PickerEntry.icon(
    area: PickerArea.admin,
    icon: Icons.computer_rounded,
    figures: [Rect.fromLTRB(0.06, 0.12, 0.46, 0.88)],
    titleArea: Rect.fromLTRB(0.5, 0.05, 0.97, 0.95),
  );

  /// The cards of the picker, in order (D54, D57): two per page.
  static const List<PickerEntry> all = [
    PickerEntry(
      area: PickerArea.skillBuilding,
      picture: BinaaIllustrations.pickerCardSkills,
      // Hair and rays at the top: only the grass at the bottom is cut.
      pictureAlignment: Alignment.topLeft,
      figures: [
        // Boy with the raised fist and the rays.
        Rect.fromLTRB(0, 0, 0.515, 1),
        // Blocks.
        Rect.fromLTRB(0.465, 0.6, 0.66, 1),
        // Puzzle piece and star.
        Rect.fromLTRB(0.66, 0.66, 0.95, 1),
      ],
      titleArea: Rect.fromLTRB(0.55, 0.05, 0.97, 0.6),
    ),
    PickerEntry(
      area: PickerArea.parent,
      picture: BinaaIllustrations.pickerCardParent,
      figures: [
        // Father and mother: heads, then the shoulders and the scarf.
        Rect.fromLTRB(0, 0, 0.56, 0.5),
        Rect.fromLTRB(0, 0.5, 0.62, 1),
        // Bushes and the plant at the bottom.
        Rect.fromLTRB(0.58, 0.82, 1, 1),
        Rect.fromLTRB(0.9, 0.66, 1, 1),
      ],
      titleArea: Rect.fromLTRB(0.66, 0.06, 0.97, 0.78),
    ),
    PickerEntry(
      area: PickerArea.specialist,
      picture: BinaaIllustrations.pickerCardSpecialist,
      figures: [
        // Specialist at the desk.
        Rect.fromLTRB(0, 0, 0.5, 1),
        // Plant in the pot, books.
        Rect.fromLTRB(0.74, 0.38, 1, 1),
        Rect.fromLTRB(0.56, 0.69, 0.83, 1),
      ],
      titleArea: Rect.fromLTRB(0.5, 0.05, 0.97, 0.37),
    ),
  ];
}

/// Number of card slots on one page of the picker (reference BK-103_02:
/// two cards, one above the other).
const int pickerCardsPerPage = 2;

/// The entries split into pages of [pickerCardsPerPage]; the last page
/// may have free slots (room for a later module, D10).
List<List<PickerEntry>> pickerPages(List<PickerEntry> entries) => [
  for (var i = 0; i < entries.length; i += pickerCardsPerPage)
    entries.sublist(i, math.min(i + pickerCardsPerPage, entries.length)),
];

/// Builds card [index] of an [EntryCardsScreen] at its outer size; [mirror]
/// is true in English (pictures flipped, D46).
typedef EntryCardBuilder = Widget Function(
  BuildContext context,
  int index,
  double width,
  double height,
  bool mirror,
  VoidCallback onTap,
);

/// What an entry screen with big cards shows: the title (between the
/// yellow rays), an optional subtitle and the cards. The picker A04 and
/// the boy / girl choice A-GENDER (BK-110) share the layout, so logo, back
/// button and title are at the same place on both (D62).
@immutable
class EntryCardsSpec {
  const EntryCardsSpec({
    required this.keyPrefix,
    required this.title,
    required this.count,
    required this.cardBuilder,
    this.subtitle,
    this.cardAspect = pickerCardAspect,
  });

  /// Prefix of the widget keys (`picker`, `choice`): `<prefix>Title`,
  /// `<prefix>BackButton`, `<prefix>Carousel`…
  final String keyPrefix;

  /// The title in the language of [AppLocalizations].
  final String Function(AppLocalizations l10n) title;

  /// The subtitle, or null for none.
  final String Function(AppLocalizations l10n)? subtitle;

  /// Number of cards.
  final int count;
  final EntryCardBuilder cardBuilder;

  /// Outer width / height of every card.
  final double cardAspect;

  Key key(String name) => Key('$keyPrefix$name');
}

/// Picker A04 in portrait (BK-103, references BK-103_02 and BK-103_03;
/// D53, D54, D56, D57; user reviews 2026-12-07).
///
/// Over the painted background of the reference (lilac gradient, clouds,
/// leaves; [PortraitBackdrop]) and the moving waves, top to bottom: back
/// button (top corner on the start side, opposite the corner wave) and the
/// big logo, the title between two small yellow rays, the subtitle, the
/// cards and the page dots (the current one orange; a tap on a dot shows
/// its page).
///
/// The cards are the wide cards of the reference, two per page one above
/// the other (page 1: Skill Building, Parent). A horizontal swipe (first
/// page on the start side, RTL in Arabic) shows the next page (Specialist
/// in the top slot, the slot below free for a later card). A tap on a
/// card opens its area (D56). The screen fills the height (rule R6): the
/// cards grow with the free height.
///
/// Phones: portrait only (D53). Tablets are free: the pages in portrait,
/// all cards side by side in landscape.
class PickerScreen extends StatelessWidget {
  const PickerScreen({
    super.key,
    required this.onBack,
    required this.onSelected,
    this.entries = PickerEntry.all,
  });

  /// Back to the welcome screen A02 (back button and system back).
  final VoidCallback onBack;

  /// Opens the area of a card.
  final ValueChanged<PickerArea> onSelected;

  final List<PickerEntry> entries;

  /// How long the cards take to come in.
  static const Duration entranceDuration = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) {
    return EntryCardsScreen(
      spec: EntryCardsSpec(
        keyPrefix: 'picker',
        title: (l10n) => l10n.pickerTitle,
        subtitle: (l10n) => l10n.pickerSubtitle,
        count: entries.length,
        cardBuilder: (context, i, width, height, mirror, onTap) => PickerCard(
          entry: entries[i],
          width: width,
          height: height,
          mirror: mirror,
          onTap: onTap,
        ),
      ),
      onBack: onBack,
      onEnter: (i) => onSelected(entries[i].area),
    );
  }
}

/// The layout of the picker A04 for any [EntryCardsSpec]: background and
/// waves, back button and logo, title, subtitle, the cards (two per page
/// in portrait, side by side in landscape) and the page dots when there is
/// more than one page. See [PickerScreen].
class EntryCardsScreen extends StatefulWidget {
  const EntryCardsScreen({
    super.key,
    required this.spec,
    required this.onBack,
    required this.onEnter,
  });

  final EntryCardsSpec spec;

  /// Back (back button and system back).
  final VoidCallback onBack;

  /// Opens card [index].
  final ValueChanged<int> onEnter;

  @override
  State<EntryCardsScreen> createState() => _EntryCardsScreenState();
}

class _EntryCardsScreenState extends State<EntryCardsScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pages = PageController();
  int _current = 0;

  /// The cards come in one after the other when the picker opens: logo and
  /// background stay as on the welcome screen, only the content changes
  /// (user 2026-12-08). Still with low stimulation or "reduce motion".
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: PickerScreen.entranceDuration,
  );
  bool _entranceStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entranceStarted) return;
    _entranceStarted = true;
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !BinaaTokens.of(context).idleAnimations;
    if (still) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _show(int index) {
    if (!_pages.hasClients) return;
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !BinaaTokens.of(context).idleAnimations;
    if (still) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: BinaaMotion.medium,
        curve: BinaaMotion.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Scaffold(
        key: widget.spec.key('Screen'),
        backgroundColor: palette.backgroundCenter,
        body: PortraitBackdrop(
          wavesKey: widget.spec.key('Waves'),
          welcomeLook: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              if (size.isEmpty) return const SizedBox.shrink();
              final args = _LayoutArgs(
                size: size,
                spec: widget.spec,
                onBack: widget.onBack,
                current: _current,
                pages: _pages,
                onPageChanged: (i) => setState(() => _current = i),
                onEnter: widget.onEnter,
                onShow: _show,
                entrance: _entrance,
              );
              return size.width > size.height
                  ? _LandscapeLayout(args)
                  : _PortraitLayout(args);
            },
          ),
        ),
      ),
    );
  }
}

class _LayoutArgs {
  const _LayoutArgs({
    required this.size,
    required this.spec,
    required this.onBack,
    required this.current,
    required this.pages,
    required this.onPageChanged,
    required this.onEnter,
    required this.onShow,
    required this.entrance,
  });

  final Size size;
  final EntryCardsSpec spec;
  final VoidCallback onBack;

  /// Current page.
  final int current;
  final PageController pages;
  final ValueChanged<int> onPageChanged;

  /// Opens the card at this index.
  final ValueChanged<int> onEnter;

  /// Shows a page.
  final ValueChanged<int> onShow;

  /// Entrance of the cards (0 = not yet in, 1 = in place).
  final Animation<double> entrance;
}

/// Sizes of the reference (BK-103_02, 941 × 1672 px) × one scale [s]
/// (dp per reference px), enlarged after the review of 2026-12-07 (rule
/// R6): logo × 1.35, title × 1.12 in the heaviest weight. Only the touch
/// targets have a minimum (48 dp).
///
/// Reference measurements (px): back button 797–905 × 46–122; logo
/// visible 387–553 × 25–247; title glyphs 196–744 × 270–359, rays
/// 116–169 × 251–345; subtitle glyphs 260–680 × 378–410; cards 52–885 ×
/// 465–921 and 955–1355 (gap 34, frame 11, corner radius about 92, card
/// titles about 70 px); dots 402–537 × 1396–1428 (current 33, others 27,
/// 54.5 apart).
class _Metrics {
  const _Metrics(this.s, {this.logo, this.gapBelowLogo});

  final double s;

  /// Portrait: logo height and the gap under it, the same as on the
  /// welcome screen ([EntryHeader], user choice A 2026-12-08); null = from
  /// [s] (landscape).
  final double? logo;
  final double? gapBelowLogo;

  static const double referenceWidth = 941;
  static const double referenceHeight = 1672;

  double get logoHeight => logo ?? 240 * s * 1.35;
  double get afterLogo => gapBelowLogo ?? 6 * s;
  double get titleSize => 68.3 * s * 1.12;
  double get afterTitle => 2 * s;
  double get subtitleSize => 35.9 * s * 1.05;
  double get beforeCards => 24 * s;
  double get beforeDots => 22 * s;
  double get dotActive => 33 * s;
  double get dotSize => 27 * s;
  double get backSize => math.max(76 * s, BinaaSizes.minTouchTarget);
  double get rayWidth => 56 * s;
  double get rayHeight => 94 * s;
  double get rayGap => 27 * s;

  /// Height of the row of dots (the tap targets are 48 dp).
  double get dotsHeight => BinaaSizes.minTouchTarget;
}

/// Part of the logo box below the visible logo.
const double _logoBottomMargin = 0.08;

/// Largest empty band between two groups, as a share of the screen height
/// (rule R6).
const double _maxBand = 0.06;

TextStyle? _titleStyle(BuildContext context, _Metrics m) {
  final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
  return Theme.of(context).textTheme.headlineMedium?.copyWith(
    fontSize: m.titleSize,
    // The heaviest weight of the app font (review 2026-12-07: "più bold").
    fontWeight: BinaaFonts.black,
    color: palette.title,
    height: 1.3,
  );
}

TextStyle? _subtitleStyle(BuildContext context, _Metrics m) {
  final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
  return Theme.of(context).textTheme.bodyLarge?.copyWith(
    fontSize: m.subtitleSize,
    fontWeight: BinaaFonts.semiBold,
    color: palette.subtitle,
    height: 1.35,
  );
}

/// The title on one line in every language, so the cards are at the same
/// place in Arabic and English (user 2026-12-08): the font gets smaller,
/// down to [_titleMinShare] of its size, until the title fits between the
/// rays. Its line keeps the height of the full size ([StrutStyle]).
({TextStyle? style, StrutStyle strut}) _fittedTitle(
  BuildContext context,
  _Metrics m,
  double width,
  EntryCardsSpec spec, {
  String? text,
  TextDirection? direction,
}) {
  final base = _titleStyle(context, m);
  final strut = StrutStyle(
    fontSize: m.titleSize,
    height: base?.height ?? 1.3,
    forceStrutHeight: true,
  );
  final available = _Title.textWidth(m, width);
  final title = text ?? spec.title(AppLocalizations.of(context));
  double lineWidth(TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: direction ?? Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w;
  }

  var style = base;
  var size = m.titleSize;
  while (lineWidth(style) > available && size > m.titleSize * _titleMinShare) {
    size = math.max(size * 0.96, m.titleSize * _titleMinShare);
    style = base?.copyWith(fontSize: size);
  }
  return (style: style, strut: strut);
}

/// Smallest size of the title, as a share of its size.
const double _titleMinShare = 0.7;

/// Height of the title (see [_fittedTitle]) in the tallest app language,
/// so the cards stay at the same place in Arabic and English also when
/// one language needs two lines (large system text).
double _titleHeight(
  BuildContext context,
  _Metrics m,
  double width,
  EntryCardsSpec spec,
) => tallestInAppLanguages((l10n, direction) {
  final title = _fittedTitle(
    context,
    m,
    width,
    spec,
    text: spec.title(l10n),
    direction: direction,
  );
  return measureTextHeight(
    spec.title(l10n),
    style: title.style,
    strut: title.strut,
    width: _Title.textWidth(m, width),
    direction: direction,
    textScaler: MediaQuery.textScalerOf(context),
  );
});

/// Height of the subtitle in the tallest app language.
double _subtitleHeight(
  BuildContext context,
  _Metrics m,
  double width,
  EntryCardsSpec spec,
) => spec.subtitle == null
    ? 0
    : tallestInAppLanguages(
        (l10n, direction) => measureTextHeight(
          spec.subtitle!(l10n),
          style: _subtitleStyle(context, m),
          width: _Subtitle.widthOf(width),
          direction: direction,
          textScaler: MediaQuery.textScalerOf(context),
        ),
      );

/// Logo top: just under the status bar, clear of the corner wave.
double _logoTop(BuildContext context, Size size, _Metrics m) {
  final padding = MediaQuery.paddingOf(context);
  final logoWidth = m.logoHeight * binaaLogoAspectRatio;
  final left = (size.width - logoWidth) / 2;
  return math.max(
    padding.top + BinaaSpacing.xxs,
    WelcomeWaves.cornerDepth(size, left, left + logoWidth) + BinaaSpacing.xs,
  );
}

/// Header, title and subtitle (both layouts).
class _Top extends StatelessWidget {
  const _Top({
    required this.m,
    required this.width,
    required this.onBack,
    required this.spec,
  });

  final _Metrics m;
  final double width;
  final VoidCallback onBack;
  final EntryCardsSpec spec;

  /// Height of the block at the current text scale.
  static double heightOf(
    BuildContext context,
    _Metrics m,
    double width,
    EntryCardsSpec spec,
  ) {
    return _Header.heightOf(m, width) +
        m.afterLogo +
        _titleHeight(context, m, width, spec) +
        (spec.subtitle == null
            ? 0
            : m.afterTitle + _subtitleHeight(context, m, width, spec));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Header(m: m, width: width, onBack: onBack, spec: spec),
        SizedBox(height: m.afterLogo),
        _Title(m: m, width: width, spec: spec),
        if (spec.subtitle != null) ...[
          SizedBox(height: m.afterTitle),
          _Subtitle(m: m, width: width, spec: spec),
        ],
      ],
    );
  }
}

/// Card shape of the reference (BK-103_02): outer width / height. The two
/// cards there are 834 × 457 and 834 × 401 px; one common shape between
/// them, so the pictures (1.87, 2.13 and 2.03 wide) are cut only a little
/// on their plain side.
const double pickerCardAspect = 1.9;

/// Gap between the two cards of a page / card width (reference: 34 px
/// for 834 px).
const double _cardGapShare = 34 / 834;

/// Reference card width (px) and its share of the reference width.
const double _referenceCardWidth = 834;

/// Widest card on a phone: share of the screen width (the reference has
/// 88.6 %; the cards may grow a little when the screen is tall, R6).
const double _maxCardShare = 0.94;

/// Room above and below the cards for their shadow.
const double _shadowRoom = 6;

typedef _PortraitPlan = ({
  _Metrics m,
  double top,
  double header,
  List<double> gaps,
  double cardWidth,
  bool fits,
  double free,
});

/// Portrait (phones, tablets held upright): the header, then the pages of
/// cards filling the free height, then the dots above the bottom waves.
class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout(this.a);

  final _LayoutArgs a;

  @override
  Widget build(BuildContext context) {
    final size = a.size;
    final padding = MediaQuery.paddingOf(context);
    final width = size.width - padding.horizontal;
    // Text, buttons and logo: the same on every phone, larger on tablets
    // (D61 C).
    final s = BinaaFixedSizes.scale(_Metrics.referenceWidth, size);
    final maxCard = width * _maxCardShare;
    final referenceCard = math.min(_referenceCardWidth * s, maxCard);
    final bottom = math.max(
      padding.bottom,
      WelcomeWaves.bandHeight(
            size,
            (size.width - maxCard) / 2,
            (size.width + maxCard) / 2,
          ) +
          BinaaSpacing.xxs,
    );
    final aspect = a.spec.cardAspect;
    final pageCount = (a.spec.count / pickerCardsPerPage).ceil();
    // One page: no dots (the choice A-GENDER).
    final dots = pageCount > 1;
    final dotsHeight = dots ? BinaaSizes.minTouchTarget : 0.0;
    // Height of one page of cards per dp of card width.
    final perWidth =
        pickerCardsPerPage / aspect + (pickerCardsPerPage - 1) * _cardGapShare;
    // The logo at the size and place it has on the welcome screen.
    final logo = EntryHeader.logoHeight(size, padding);
    final gapBelowLogo = EntryHeader.gapBelowLogo(size, padding);
    _Metrics metrics(double s) =>
        _Metrics(s, logo: logo, gapBelowLogo: gapBelowLogo);
    _PortraitPlan plan(_Metrics m) {
      final top = EntryHeader.logoTop(size, padding);
      final available = size.height - top - bottom;
      final header = _Top.heightOf(context, m, width, a.spec);
      // Base gaps: subtitle | cards | dots | bottom.
      final gaps = [m.beforeCards, m.beforeDots, 0.0];
      final fixed =
          header +
          dotsHeight +
          2 * _shadowRoom +
          gaps.fold(0.0, (x, y) => x + y);
      final fitting = (available - fixed - 2) / perWidth;
      // The cards grow with the free height (R6), from the reference size
      // up to [_maxCardShare] of the width; with large text they may
      // shrink a little before the screen scrolls.
      final cardWidth = fitting.clamp(referenceCard * 0.8, maxCard);
      final fits = fitting >= cardWidth - 0.01;
      final pageHeight =
          pickerCardsPerPage * cardWidth / aspect +
          (pickerCardsPerPage - 1) * cardWidth * _cardGapShare;
      var free = available - fixed - pageHeight - 2;
      if (fits) {
        // Left over (tall screens): the gaps, the one above the dots at
        // most half of _maxBand (the dots belong to the cards), the others
        // at most _maxBand. The shadow room, the line height of the
        // subtitle and the 48 dp row of the dots add to the visible gaps:
        // they are kept clear of _maxBand.
        final dotSlack = dots
            ? (m.dotsHeight - math.max(m.dotSize, 11)) / 2
            : 0.0;
        final caps = [
          size.height * _maxBand - _shadowRoom - BinaaSpacing.sm,
          math.max(0.0, size.height * _maxBand / 2 - _shadowRoom - dotSlack),
          size.height * _maxBand - dotSlack - BinaaSpacing.xs,
        ];
        for (var round = 0; round < 3 && free > 0.5; round++) {
          final open = [
            for (var i = 0; i < gaps.length; i++)
              if (gaps[i] < caps[i] - 0.01) i,
          ];
          if (open.isEmpty) break;
          var given = 0.0;
          for (final i in open) {
            final add = math.min(free / open.length, caps[i] - gaps[i]);
            gaps[i] += add;
            given += add;
          }
          free -= given;
        }
      }
      return (
        m: m,
        top: top,
        header: header,
        gaps: gaps,
        cardWidth: cardWidth,
        fits: fits,
        free: math.max(0.0, free),
      );
    }

    // Text, buttons and logo keep their sizes (D61 C): height left over
    // goes to the cards (above) and to the gaps, never to the header.
    final p = plan(metrics(s));
    // Still left (tall screens): spread under the header – above the
    // cards, above the dots and under them – so the logo stays where it is
    // on the welcome screen.
    if (p.fits && p.free > 0.5) {
      for (var i = 0; i < p.gaps.length; i++) {
        p.gaps[i] += p.free / p.gaps.length;
      }
    }
    final m = p.m;
    final top = p.top;
    final gaps = p.gaps;
    final cardWidth = p.cardWidth;
    final cardHeight = cardWidth / aspect;
    final cardGap = cardWidth * _cardGapShare;
    final pageHeight =
        pickerCardsPerPage * cardHeight + (pickerCardsPerPage - 1) * cardGap;
    final pages = [
      for (var i = 0; i < a.spec.count; i += pickerCardsPerPage)
        [
          for (
            var j = i;
            j < math.min(i + pickerCardsPerPage, a.spec.count);
            j++
          )
            j,
        ],
    ];
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Top(m: m, width: width, onBack: a.onBack, spec: a.spec),
        SizedBox(height: gaps[0]),
        SizedBox(
          key: a.spec.key('Carousel'),
          width: width,
          height: pageHeight + 2 * _shadowRoom,
          child: PageView.builder(
            controller: a.pages,
            itemCount: pages.length,
            onPageChanged: a.onPageChanged,
            // Screen readers can move to the next page.
            allowImplicitScrolling: true,
            itemBuilder: (context, p) => _CardPage(
              entrance: a.entrance,
              key: a.spec.key('Page_$p'),
              page: p,
              spec: a.spec,
              indices: pages[p],
              cardWidth: cardWidth,
              cardHeight: cardHeight,
              gap: cardGap,
              onEnter: a.onEnter,
            ),
          ),
        ),
        SizedBox(height: gaps[1]),
        if (dots)
          _CardDots(
            m: m,
            count: pages.length,
            current: a.current,
            onShow: a.onShow,
          ),
        SizedBox(height: gaps[2]),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(
        top: top,
        left: padding.left,
        right: padding.right,
        bottom: bottom,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          key: a.spec.key('Scroll'),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            child: Align(
              // The logo at the top, as on the welcome screen.
              alignment: Alignment.topCenter,
              child: column,
            ),
          ),
        ),
      ),
    );
  }
}

/// One page of cards: [pickerCardsPerPage] slots one above the other, the
/// cards of the page from the top; a free slot stays empty (room for a
/// later module, D10).
class _CardPage extends StatelessWidget {
  const _CardPage({
    super.key,
    required this.page,
    required this.spec,
    required this.indices,
    required this.cardWidth,
    required this.cardHeight,
    required this.gap,
    required this.onEnter,
    required this.entrance,
  });

  final Animation<double> entrance;
  final int page;
  final EntryCardsSpec spec;

  /// Indices of the cards of this page.
  final List<int> indices;
  final double cardWidth;
  final double cardHeight;
  final double gap;
  final ValueChanged<int> onEnter;

  @override
  Widget build(BuildContext context) {
    final mirror = Directionality.of(context) == TextDirection.ltr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _shadowRoom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < pickerCardsPerPage; i++) ...[
            if (i > 0) SizedBox(height: gap),
            if (i < indices.length)
              _CardEntrance(
                animation: entrance,
                order: i,
                count: pickerCardsPerPage,
                child: spec.cardBuilder(
                  context,
                  indices[i],
                  cardWidth,
                  cardHeight,
                  mirror,
                  () => onEnter(indices[i]),
                ),
              )
            else
              SizedBox(
                key: spec.key('FreeSlot_${page}_$i'),
                width: cardWidth,
                height: cardHeight,
              ),
          ],
        ],
      ),
    );
  }
}

/// Landscape (tablets; phones only for a moment while they rotate): the
/// header above, all the cards side by side below it, no pages.
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout(this.a);

  final _LayoutArgs a;

  @override
  Widget build(BuildContext context) {
    final size = a.size;
    final padding = MediaQuery.paddingOf(context);
    final width = size.width - padding.horizontal;
    final side = math.max(BinaaSpacing.xl, width * 0.05);
    final contentWidth = math.min(width - 2 * side, 1400.0);
    const gap = BinaaSpacing.lg;
    final count = a.spec.count;
    final aspect = a.spec.cardAspect;
    final left = (size.width - contentWidth) / 2;
    final bottom = math.max(
      padding.bottom,
      WelcomeWaves.bandHeight(size, left, left + contentWidth) +
          BinaaSpacing.sm,
    );
    // The header takes about a third of the height.
    final m = _Metrics(
      (size.height / _Metrics.referenceHeight).clamp(0.3, 0.6),
    );
    final top = _logoTop(context, size, m);
    final available = size.height - top - bottom;
    final header = _Top.heightOf(context, m, width, a.spec);
    final room = available - header - m.beforeCards - 2 * _shadowRoom - 2;
    // The common card shape; narrower when the height is short.
    final cardWidth = math.max(
      math.min((contentWidth - (count - 1) * gap) / count, room * aspect),
      BinaaSizes.minTouchTarget * aspect,
    );
    final cardHeight = cardWidth / aspect;
    final mirror = Directionality.of(context) == TextDirection.ltr;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Top(m: m, width: width, onBack: a.onBack, spec: a.spec),
        SizedBox(height: m.beforeCards + _shadowRoom),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              _CardEntrance(
                animation: a.entrance,
                order: i,
                count: count,
                child: a.spec.cardBuilder(
                  context,
                  i,
                  cardWidth,
                  cardHeight,
                  mirror,
                  () => a.onEnter(i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: _shadowRoom),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(
        top: top,
        left: padding.left,
        right: padding.right,
        bottom: bottom,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          key: a.spec.key('Scroll'),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            child: Align(alignment: Alignment.center, child: column),
          ),
        ),
      ),
    );
  }
}

/// The logo in the middle and the back button in the top corner of the
/// start side (right in Arabic, as in the reference), level with the top
/// of the logo. When the button does not fit beside the logo it goes
/// above it.
class _Header extends StatelessWidget {
  const _Header({
    required this.m,
    required this.width,
    required this.onBack,
    required this.spec,
  });

  final _Metrics m;
  final double width;
  final VoidCallback onBack;
  final EntryCardsSpec spec;

  static const double _margin = BinaaSpacing.md;

  static bool _beside(_Metrics m, double width) =>
      (width - m.logoHeight * binaaLogoAspectRatio) / 2 >=
      m.backSize + _margin + BinaaSpacing.xs;

  static double heightOf(_Metrics m, double width) => _beside(m, width)
      ? math.max(m.logoHeight * (1 - _logoBottomMargin), m.backSize)
      : m.backSize + BinaaSpacing.xs + m.logoHeight;

  @override
  Widget build(BuildContext context) {
    final button = PortraitBackButton(
      key: spec.key('BackButton'),
      width: m.backSize,
      height: m.backSize,
      onPressed: onBack,
    );
    final logo = BinaaLogo(height: m.logoHeight);
    if (!_beside(m, width)) {
      return SizedBox(
        width: width,
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: _margin),
                child: button,
              ),
            ),
            const SizedBox(height: BinaaSpacing.xs),
            logo,
          ],
        ),
      );
    }
    return SizedBox(
      width: width,
      height: heightOf(m, width),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(top: 0, left: 0, right: 0, child: Center(child: logo)),
          PositionedDirectional(start: _margin, top: 0, child: button),
        ],
      ),
    );
  }
}

/// "Where would you like to go?" between two small groups of yellow rays.
class _Title extends StatelessWidget {
  const _Title({required this.m, required this.width, required this.spec});

  final _Metrics m;
  final double width;
  final EntryCardsSpec spec;

  /// Margin between the rays and the screen edges (BK-105: the rays
  /// touched the edges on phones once the title had grown).
  static double sideMargin(_Metrics m) => math.max(24 * m.s, BinaaSpacing.sm);

  /// Width left for the text between the rays.
  static double textWidth(_Metrics m, double width) =>
      width - 2 * (m.rayWidth + m.rayGap + sideMargin(m));

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
    final title = _fittedTitle(context, m, width, spec);
    final rayWidth = m.rayWidth;
    final rayHeight = m.rayHeight;
    final gap = m.rayGap;
    // The rays sit a little higher than the middle of the title line
    // (reference).
    Widget rays(String side, {required bool left}) => Transform.translate(
      offset: Offset(0, -15 * m.s),
      child: SizedBox(
        key: Key('deco_${spec.keyPrefix}TitleRays_$side'),
        width: rayWidth,
        height: rayHeight,
        child: CustomPaint(
          painter: _RaysPainter(
            color: palette.accent,
            left: left,
            strokeWidth: math.max(9 * m.s, 2),
          ),
        ),
      ),
    );
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(horizontal: sideMargin(m)),
      child: Row(
        // The rays frame the title on both sides in both directions.
        textDirection: TextDirection.ltr,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          rays('left', left: true),
          SizedBox(width: gap),
          Flexible(
            child: SharedTextBox(
              height: _titleHeight(context, m, width, spec),
              child: Semantics(
                header: true,
                child: Text(
                  spec.title(AppLocalizations.of(context)),
                  key: spec.key('Title'),
                  textAlign: TextAlign.center,
                  textDirection: Directionality.of(context),
                  style: title.style,
                  strutStyle: title.strut,
                ),
              ),
            ),
          ),
          SizedBox(width: gap),
          rays('right', left: false),
        ],
      ),
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle({required this.m, required this.width, required this.spec});

  final _Metrics m;
  final double width;
  final EntryCardsSpec spec;

  static double widthOf(double width) => width - 2 * BinaaSpacing.lg;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widthOf(width),
      child: SharedTextBox(
        height: _subtitleHeight(context, m, width, spec),
        child: Text(
          spec.subtitle!(AppLocalizations.of(context)),
          key: spec.key('Subtitle'),
          textAlign: TextAlign.center,
          style: _subtitleStyle(context, m),
        ),
      ),
    );
  }
}

/// Three short strokes fanning out from the title (up, out, down).
class _RaysPainter extends CustomPainter {
  _RaysPainter({
    required this.color,
    required this.left,
    required this.strokeWidth,
  });

  final Color color;

  /// Rays on the left of the title (pointing left).
  final bool left;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final inset = strokeWidth / 2;
    // In "left" coordinates: the title is on the right.
    final rays = [
      (Offset(w - inset, h * 0.3), Offset(w * 0.45, inset)),
      (Offset(w - inset, h * 0.52), Offset(inset, h * 0.5)),
      (Offset(w - inset, h * 0.74), Offset(w * 0.45, h - inset)),
    ];
    for (final (a, b) in rays) {
      Offset flip(Offset o) => left ? o : Offset(w - o.dx, o.dy);
      canvas.drawLine(flip(a), flip(b), paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.left != left ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// One card of the picker, as in the reference (BK-103_02, BK-103_03): a
/// wide white rounded frame with a soft shadow around the picture, the big
/// bold title with its yellow underline on the empty (sky) side of the
/// picture. Every card has the same shape ([pickerCardAspect]); the
/// picture covers it and is cut only a little on its plain side, the
/// characters stay whole. The whole card is one button.
class PickerCard extends StatelessWidget {
  const PickerCard({
    super.key,
    required this.entry,
    required this.width,
    required this.height,
    required this.mirror,
    required this.onTap,
  });

  final PickerEntry entry;

  /// Outer size (with the frame).
  final double width;
  final double height;

  /// Flip the picture and the title side (English, D46).
  final bool mirror;
  final VoidCallback onTap;

  /// White frame: 11 px of 834 in the reference.
  static double _frame(double width) => math.max(width * 11 / 834, 3);

  /// Outer corner radius: about 92 px of 834 in the reference.
  static double _radius(double width) =>
      math.max(width * 92 / 834, BinaaRadius.lg);

  /// Font size of the card titles: about 70 px for a 834 px card in the
  /// reference (two lines 80 px apart).
  static double titleSize(double width) => width * 70 / 834;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPickerPalette.of(tokens);
    final frame = _frame(width);
    final outerRadius = _radius(width);
    final innerRadius = outerRadius - frame;
    final innerWidth = width - 2 * frame;
    final innerHeight = height - 2 * frame;
    final picture = entry.picture;
    final aspect = picture?.aspectRatio ?? innerWidth / innerHeight;
    // The picture covers the box (BoxFit.cover at [pictureAlignment]).
    final wide = aspect > innerWidth / innerHeight;
    final shownWidth = wide ? innerHeight * aspect : innerWidth;
    final shownHeight = wide ? innerHeight : innerWidth / aspect;
    final align = entry.pictureAlignment;
    final dx = (innerWidth - shownWidth) * (align.x + 1) / 2;
    final dy = (innerHeight - shownHeight) * (align.y + 1) / 2;
    final outline = palette.cardOutline;
    final title = entry.title(l10n);
    final box = Offset.zero & Size(innerWidth, innerHeight);

    Rect flip(Rect r) => mirror
        ? Rect.fromLTRB(
            innerWidth - r.right,
            r.top,
            innerWidth - r.left,
            r.bottom,
          )
        : r;

    Rect figure(Rect f) => flip(
      Rect.fromLTRB(
        dx + f.left * shownWidth,
        dy + f.top * shownHeight,
        dx + f.right * shownWidth,
        dy + f.bottom * shownHeight,
      ),
    ).intersect(box);

    final t = entry.titleArea;
    final titleRect = flip(
      Rect.fromLTRB(
        t.left * innerWidth,
        t.top * innerHeight,
        t.right * innerWidth,
        t.bottom * innerHeight,
      ),
    );

    return Semantics(
      key: Key('pickerCard_${entry.area.name}'),
      button: true,
      label: title,
      excludeSemantics: true,
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.all(frame),
        decoration: BoxDecoration(
          color: palette.cardFrame,
          borderRadius: BorderRadius.circular(outerRadius),
          border: outline == null
              ? null
              : Border.all(color: outline, width: tokens.outlineWidth),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: width * 0.03 + 4,
              offset: Offset(0, width * 0.008 + 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(innerRadius),
          child: Stack(
            children: [
              Positioned.fill(
                child: picture == null
                    ? ColoredBox(color: tokens.surfaceTint)
                    : BinaaIllustration(
                        picture,
                        key: Key('pickerPicture_${entry.area.name}'),
                        width: innerWidth,
                        height: innerHeight,
                        fit: BoxFit.cover,
                        alignment: align,
                        flipX: mirror,
                      ),
              ),
              if (entry.icon case final icon?)
                Positioned.fromRect(
                  rect: figure(entry.figures.first),
                  child: FittedBox(
                    child: Icon(
                      icon,
                      key: Key('pickerIcon_${entry.area.name}'),
                      color: tokens.primary,
                    ),
                  ),
                ),
              // The characters and objects (invisible; layout tests).
              for (var i = 0; i < entry.figures.length; i++)
                if (figure(entry.figures[i]) case final r when !r.isEmpty)
                  Positioned.fromRect(
                    rect: r,
                    child: SizedBox.expand(
                      key: Key('deco_pickerFigure_${entry.area.name}_$i'),
                    ),
                  ),
              Positioned.fromRect(
                rect: titleRect,
                child: _CardTitle(
                  key: Key('pickerCardTitle_${entry.area.name}'),
                  text: title,
                  fontSize: titleSize(width),
                  cs: width / 834,
                ),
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

/// The big card title with the small yellow underline stroke, shrunk to
/// fit its area when the text is large.
class _CardTitle extends StatelessWidget {
  const _CardTitle({
    super.key,
    required this.text,
    required this.fontSize,
    required this.cs,
  });

  final String text;
  final double fontSize;

  /// Card scale: card width / reference card width.
  final double cs;

  @override
  Widget build(BuildContext context) {
    final palette = BinaaPickerPalette.of(BinaaTokens.of(context));
    final scrim = palette.cardTextScrim;
    final stroke = math.max(7 * cs, 2.5);
    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          // The box hugs the longest line (the layout checks see the
          // title, not the empty sides of its area).
          textWidthBasis: TextWidthBasis.longestLine,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontSize: fontSize,
            fontWeight: BinaaFonts.black,
            color: palette.title,
            height: 1.15,
          ),
        ),
        SizedBox(height: math.max(8 * cs, 3)),
        SizedBox(
          key: const Key('pickerCardUnderline'),
          // Reference: 171 px for a 70 px title.
          width: fontSize * 2.45,
          height: stroke * 2.5,
          child: CustomPaint(
            painter: _UnderlinePainter(
              color: palette.accent,
              strokeWidth: stroke,
            ),
          ),
        ),
      ],
    );
    if (scrim != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: scrim,
          borderRadius: BorderRadius.circular(BinaaRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: BinaaSpacing.sm,
            vertical: BinaaSpacing.xs,
          ),
          child: content,
        ),
      );
    }
    // Wraps at the width of the area; shrinks when it is still too tall.
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(width: constraints.maxWidth, child: content),
        ),
      ),
    );
  }
}

/// Dots under the cards, one per page: the current page's dot is larger
/// and orange (reference); they follow the swipe, and a tap on a dot shows
/// its page. Each dot is a 48 dp target. First dot on the start side
/// (right in Arabic).
class _CardDots extends StatelessWidget {
  const _CardDots({
    required this.m,
    required this.count,
    required this.current,
    required this.onShow,
  });

  final _Metrics m;
  final int count;
  final int current;
  final ValueChanged<int> onShow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPickerPalette.of(tokens);
    final outline = palette.cardOutline;
    final still = MediaQuery.disableAnimationsOf(context);
    // Each dot says its page ("Page 1 of 2") and whether it is shown.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Row(
        key: const Key('pickerPageDots'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Semantics(
              button: true,
              selected: i == current,
              label: l10n.pageIndicatorLabel(i + 1, count),
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('pickerDot_$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onShow(i),
                child: SizedBox.square(
                  dimension: m.dotsHeight,
                  child: Center(
                    child: AnimatedContainer(
                      duration: still ? Duration.zero : tokens.durationShort,
                      curve: BinaaMotion.standard,
                      width: math.max(
                        i == current ? m.dotActive : m.dotSize,
                        i == current ? 14 : 11,
                      ),
                      height: math.max(
                        i == current ? m.dotActive : m.dotSize,
                        i == current ? 14 : 11,
                      ),
                      decoration: BoxDecoration(
                        color: i == current
                            ? palette.dotActive
                            : palette.dotInactive,
                        shape: BoxShape.circle,
                        border: outline == null
                            ? null
                            : Border.all(color: outline, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A short, slightly curved stroke (smile) under a card title.
class _UnderlinePainter extends CustomPainter {
  _UnderlinePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final path = Path()
      ..moveTo(inset, inset)
      ..quadraticBezierTo(
        size.width / 2,
        size.height * 1.1,
        size.width - inset,
        inset,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// A card coming in: it rises a little and fades in, after the cards
/// before it ([order] of [count]).
class _CardEntrance extends StatelessWidget {
  const _CardEntrance({
    required this.animation,
    required this.order,
    required this.count,
    required this.child,
  });

  final Animation<double> animation;
  final int order;
  final int count;
  final Widget child;

  /// How far a card rises while it comes in.
  static const double rise = 48;

  @override
  Widget build(BuildContext context) {
    // Each card takes 60 % of the time; the starts are spread over the rest.
    const share = 0.6;
    final start = count < 2 ? 0.0 : (1 - share) * order / (count - 1);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, start + share, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final t = curved.value;
        if (t >= 1) return child!;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * rise),
            child: child,
          ),
        );
      },
    );
  }
}
