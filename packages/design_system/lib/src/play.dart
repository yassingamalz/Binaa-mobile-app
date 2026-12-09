import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Colours of the game screens (BK-054, BK-055, BK-065; references C05_01,
/// C05_01b, C06_01): the white answer cards, the green "right" state, the
/// calm "try again" state, the hint glow, the progress dots, and the
/// colours of the shapes the engines draw (D71 "Both": drawn shapes until
/// the pictures of the asset requests arrive).
///
/// No red anywhere: a wrong answer is never shown as an error (catalog
/// §2.4, NFR-SAFE-02). Item colours are roles: [itemColor] maps the
/// content's colour name to the colour of the current mode.
/// [Suggestion – pending BK-055 visual approval]
@immutable
class BenaaPlayPalette {
  const BenaaPlayPalette({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.cardFill,
    required this.cardBorder,
    required this.cardShadow,
    required this.correctBorder,
    required this.correctFill,
    required this.correctBadge,
    required this.correctBadgeIcon,
    required this.tryAgainBorder,
    required this.hintGlow,
    required this.dimmedOpacity,
    required this.promptFill,
    required this.promptText,
    required this.promptShadow,
    required this.speakerTop,
    required this.speakerBottom,
    required this.speakerIcon,
    required this.rays,
    required this.dotDone,
    required this.dotTodo,
    required this.dotsTrack,
    required this.praiseTop,
    required this.praiseBottom,
    required this.praiseText,
    required this.tryAgainFill,
    required this.tryAgainText,
    required this.ribbon,
    required this.ribbonDark,
    required this.ribbonText,
    required this.star,
    required this.starDark,
    required this.items,
    required this.itemOutline,
    required this.outline,
  });

  /// Standard mode: the colours of the references.
  static const BenaaPlayPalette standard = BenaaPlayPalette(
    backgroundTop: Color(0xFFF6ECFA),
    backgroundBottom: Color(0xFFFBF1F6),
    cardFill: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFEADDF4),
    cardShadow: Color(0x2E9A4CC4),
    correctBorder: Color(0xFF7BDC4B),
    correctFill: Color(0xFFF1FAEC),
    correctBadge: Color(0xFF4CB531),
    correctBadgeIcon: Color(0xFFFFFFFF),
    tryAgainBorder: Color(0xFFC6A9DC),
    hintGlow: Color(0xFFFFC23A),
    dimmedOpacity: 0.28,
    promptFill: Color(0xFFFFFFFF),
    promptText: Color(0xFF5C0868),
    promptShadow: Color(0x2E9A4CC4),
    speakerTop: Color(0xFF9A2FBE),
    speakerBottom: Color(0xFF65047A),
    speakerIcon: Color(0xFFFFFFFF),
    rays: Color(0xFFFFC21F),
    dotDone: Color(0xFF6A0485),
    dotTodo: Color(0xFFDCC9EC),
    dotsTrack: Color(0xFFFFFFFF),
    praiseTop: Color(0xFF59B53A),
    praiseBottom: Color(0xFF2F8A23),
    praiseText: Color(0xFFFFFFFF),
    tryAgainFill: Color(0xFFFFFFFF),
    tryAgainText: Color(0xFF5C0868),
    ribbon: Color(0xFF8A22B0),
    ribbonDark: Color(0xFF5E0877),
    ribbonText: Color(0xFFFFFFFF),
    star: Color(0xFFFFCB1F),
    starDark: Color(0xFFF29A0E),
    items: {
      'purple': Color(0xFF8E3FD0),
      'orange': Color(0xFFF7931E),
      'green': Color(0xFF55B833),
      'blue': Color(0xFF3C8AE0),
      'magenta': Color(0xFFE2389A),
      'yellow': Color(0xFFFFC72C),
    },
    itemOutline: Color(0x33000000),
    outline: null,
  );

  /// Low-stimulation mode: muted, flat, no glow beyond a soft ring.
  static const BenaaPlayPalette lowStimulation = BenaaPlayPalette(
    backgroundTop: Color(0xFFF6F3F7),
    backgroundBottom: Color(0xFFF8F5F6),
    cardFill: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE6E0EA),
    cardShadow: Color(0x00000000),
    correctBorder: Color(0xFF9CC28A),
    correctFill: Color(0xFFF4F8F1),
    correctBadge: Color(0xFF6E9E5C),
    correctBadgeIcon: Color(0xFFFFFFFF),
    tryAgainBorder: Color(0xFFCBBDD6),
    hintGlow: Color(0xFFE2C77E),
    dimmedOpacity: 0.32,
    promptFill: Color(0xFFFFFFFF),
    promptText: Color(0xFF57305F),
    promptShadow: Color(0x00000000),
    speakerTop: Color(0xFF6D3A7E),
    speakerBottom: Color(0xFF6D3A7E),
    speakerIcon: Color(0xFFFFFFFF),
    rays: Color(0x00000000),
    dotDone: Color(0xFF6D3A7E),
    dotTodo: Color(0xFFE2D8E8),
    dotsTrack: Color(0xFFFFFFFF),
    praiseTop: Color(0xFF6E9E5C),
    praiseBottom: Color(0xFF6E9E5C),
    praiseText: Color(0xFFFFFFFF),
    tryAgainFill: Color(0xFFFFFFFF),
    tryAgainText: Color(0xFF57305F),
    ribbon: Color(0xFF6D3A7E),
    ribbonDark: Color(0xFF57305F),
    ribbonText: Color(0xFFFFFFFF),
    star: Color(0xFFE9C766),
    starDark: Color(0xFFD1A845),
    items: {
      'purple': Color(0xFF9A78B4),
      'orange': Color(0xFFDDA568),
      'green': Color(0xFF8DB37B),
      'blue': Color(0xFF7C9FC6),
      'magenta': Color(0xFFC883A9),
      'yellow': Color(0xFFE3C870),
    },
    itemOutline: Color(0x26000000),
    outline: null,
  );

  /// High-contrast mode: white cards, black outlines, strong item colours;
  /// the "right" state carries a tick, not only a colour.
  static const BenaaPlayPalette highContrast = BenaaPlayPalette(
    backgroundTop: Color(0xFFFFFFFF),
    backgroundBottom: Color(0xFFFFFFFF),
    cardFill: Color(0xFFFFFFFF),
    cardBorder: Color(0xFF000000),
    cardShadow: Color(0x00000000),
    correctBorder: Color(0xFF000000),
    correctFill: Color(0xFFFFFFFF),
    correctBadge: Color(0xFF000000),
    correctBadgeIcon: Color(0xFFFFFFFF),
    tryAgainBorder: Color(0xFF000000),
    hintGlow: Color(0xFF000000),
    dimmedOpacity: 0.25,
    promptFill: Color(0xFFFFFFFF),
    promptText: Color(0xFF000000),
    promptShadow: Color(0x00000000),
    speakerTop: Color(0xFF000000),
    speakerBottom: Color(0xFF000000),
    speakerIcon: Color(0xFFFFFFFF),
    rays: Color(0x00000000),
    dotDone: Color(0xFF000000),
    dotTodo: Color(0xFFFFFFFF),
    dotsTrack: Color(0xFFFFFFFF),
    praiseTop: Color(0xFF000000),
    praiseBottom: Color(0xFF000000),
    praiseText: Color(0xFFFFFFFF),
    tryAgainFill: Color(0xFFFFFFFF),
    tryAgainText: Color(0xFF000000),
    ribbon: Color(0xFF000000),
    ribbonDark: Color(0xFF000000),
    ribbonText: Color(0xFFFFFFFF),
    star: Color(0xFFFFD000),
    starDark: Color(0xFF000000),
    items: {
      'purple': Color(0xFF5A00A0),
      'orange': Color(0xFFE06C00),
      'green': Color(0xFF16801A),
      'blue': Color(0xFF0050C8),
      'magenta': Color(0xFFC0006A),
      'yellow': Color(0xFFFFD000),
    },
    itemOutline: Color(0xFF000000),
    outline: Color(0xFF000000),
  );

  static BenaaPlayPalette forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  static BenaaPlayPalette of(BenaaTokens tokens) => forMode(tokens.mode);

  /// Screen background, top to bottom.
  final Color backgroundTop;
  final Color backgroundBottom;

  /// Answer cards.
  final Color cardFill;
  final Color cardBorder;
  final Color cardShadow;

  /// The card of the right answer, with its tick badge.
  final Color correctBorder;
  final Color correctFill;
  final Color correctBadge;
  final Color correctBadgeIcon;

  /// The card of a wrong attempt: a calm ring, never red.
  final Color tryAgainBorder;

  /// Glow of the answer the engine shows (hint level 4).
  final Color hintGlow;

  /// Opacity of the cards a hint fades out.
  final double dimmedOpacity;

  /// The instruction pill and its speaker button.
  final Color promptFill;
  final Color promptText;
  final Color promptShadow;
  final Color speakerTop;
  final Color speakerBottom;
  final Color speakerIcon;

  /// Decorative rays around the speaker and the end star (transparent
  /// when there are none).
  final Color rays;

  /// Progress dots and their white track.
  final Color dotDone;
  final Color dotTodo;
  final Color dotsTrack;

  /// «أحسنت!» banner.
  final Color praiseTop;
  final Color praiseBottom;
  final Color praiseText;

  /// "Try again" banner.
  final Color tryAgainFill;
  final Color tryAgainText;

  /// End screen ribbon and stars (C06).
  final Color ribbon;
  final Color ribbonDark;
  final Color ribbonText;
  final Color star;
  final Color starDark;

  /// Shape colours by name (`purple`, `orange`, …).
  final Map<String, Color> items;

  /// Thin outline of the drawn shapes.
  final Color itemOutline;

  /// Outline of cards, pills and buttons (high contrast); null = none.
  final Color? outline;

  /// Colour of the content colour [name]; purple when unknown.
  Color itemColor(String name) => items[name] ?? items['purple']!;
}
