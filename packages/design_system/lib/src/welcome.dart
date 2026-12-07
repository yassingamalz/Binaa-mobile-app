import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Colours of the welcome screen A02 in portrait (BK-103, reference
/// `design/references/BK-103/BK-103_01_welcome_portrait_reference.png`).
///
/// The welcome screen shows the painted scene (shelf, boy, specialist and
/// the wave under the table) and paints in code the soft blush / lilac
/// background, the purple, magenta and orange wave in the top corner, the
/// purple and orange wave band at the bottom and the colour of the texts.
/// The values were sampled from the reference. [Suggestion – pending
/// BK-103 approval]
///
/// One palette per [BenaaThemeMode]: low stimulation mutes every tint,
/// high contrast uses a white background, dark solid waves and black
/// texts. Read it with [BenaaWelcomePalette.of].
@immutable
class BenaaWelcomePalette {
  const BenaaWelcomePalette({
    required this.backgroundEdge,
    required this.backgroundCenter,
    required this.backgroundEdgeOpposite,
    required this.cornerPurple,
    required this.cornerPurpleLight,
    required this.cornerMagenta,
    required this.cornerMagentaLight,
    required this.cornerOrange,
    required this.cornerOrangeLight,
    required this.bandLilac,
    required this.bandLilacDeep,
    required this.bandPink,
    required this.bandPurple,
    required this.bandPurpleLight,
    required this.bandYellow,
    required this.bandYellowLight,
    required this.bandOrange,
    required this.bandOrangeLight,
    required this.heading,
    required this.body,
    required this.dotActive,
    required this.dotInactive,
    required this.secondaryButtonFill,
    required this.secondaryButtonOutline,
    required this.waveOutline,
    this.primaryButtonTop,
    this.primaryButtonBottom,
  });

  /// Standard mode: the colours of the reference.
  static const BenaaWelcomePalette standard = BenaaWelcomePalette(
    backgroundEdge: Color(0xFFF5D9F6),
    backgroundCenter: Color(0xFFFCEEF5),
    backgroundEdgeOpposite: Color(0xFFFAE2F4),
    cornerPurple: Color(0xFF9131B0),
    cornerPurpleLight: Color(0xFFB920A6),
    cornerMagenta: Color(0xFFE543CE),
    cornerMagentaLight: Color(0xFFF04CC6),
    cornerOrange: Color(0xFFFDAE31),
    cornerOrangeLight: Color(0xFFFECE62),
    bandLilac: Color(0xFFE39BF5),
    bandLilacDeep: Color(0xFFB735D2),
    bandPink: Color(0xFFF29ADF),
    bandPurple: Color(0xFFA326BB),
    bandPurpleLight: Color(0xFFA938CA),
    bandYellow: Color(0xFFFCCE7F),
    bandYellowLight: Color(0xFFFDE2AF),
    bandOrange: Color(0xFFFDAC2E),
    bandOrangeLight: Color(0xFFFEB743),
    heading: Color(0xFF510656),
    body: Color(0xFF5F445F),
    dotActive: Color(0xFF6C0D6C),
    dotInactive: Color(0xFFDDC7DE),
    secondaryButtonFill: Color(0xF2FFFFFF),
    secondaryButtonOutline: Color(0xFF7B1D86),
    waveOutline: null,
    primaryButtonTop: Color(0xFFAC28B6),
    primaryButtonBottom: Color(0xFF690C79),
  );

  /// Low-stimulation mode: muted tints of the same layout.
  static const BenaaWelcomePalette lowStimulation = BenaaWelcomePalette(
    backgroundEdge: Color(0xFFF2EDF3),
    backgroundCenter: Color(0xFFF8F5F3),
    backgroundEdgeOpposite: Color(0xFFF5F0F3),
    cornerPurple: Color(0xFF9A82A6),
    cornerPurpleLight: Color(0xFFA788A3),
    cornerMagenta: Color(0xFFC7A5C1),
    cornerMagentaLight: Color(0xFFCCAAC4),
    cornerOrange: Color(0xFFE5CFA8),
    cornerOrangeLight: Color(0xFFEDDDBF),
    bandLilac: Color(0xFFDCCCE3),
    bandLilacDeep: Color(0xFFC4AECD),
    bandPink: Color(0xFFE3CCDE),
    bandPurple: Color(0xFF9C84A6),
    bandPurpleLight: Color(0xFFA58DAF),
    bandYellow: Color(0xFFE9D7B2),
    bandYellowLight: Color(0xFFEEE2CA),
    bandOrange: Color(0xFFE2C49A),
    bandOrangeLight: Color(0xFFE6CBA6),
    heading: Color(0xFF57305F),
    body: Color(0xFF66596E),
    dotActive: Color(0xFF6D3A7E),
    dotInactive: Color(0xFFDCD6DF),
    secondaryButtonFill: Color(0xFFFFFFFF),
    secondaryButtonOutline: Color(0xFF6D3A7E),
    waveOutline: null,
  );

  /// High-contrast mode: white background, dark solid waves, black texts.
  static const BenaaWelcomePalette highContrast = BenaaWelcomePalette(
    backgroundEdge: Color(0xFFFFFFFF),
    backgroundCenter: Color(0xFFFFFFFF),
    backgroundEdgeOpposite: Color(0xFFFFFFFF),
    cornerPurple: Color(0xFF2E003C),
    cornerPurpleLight: Color(0xFF2E003C),
    cornerMagenta: Color(0xFF6A1F8A),
    cornerMagentaLight: Color(0xFF6A1F8A),
    cornerOrange: Color(0xFFFFD45C),
    cornerOrangeLight: Color(0xFFFFD45C),
    bandLilac: Color(0xFF7A2E99),
    bandLilacDeep: Color(0xFF7A2E99),
    bandPink: Color(0xFF8A0052),
    bandPurple: Color(0xFF4A0060),
    bandPurpleLight: Color(0xFF4A0060),
    bandYellow: Color(0xFFFFD45C),
    bandYellowLight: Color(0xFFFFD45C),
    bandOrange: Color(0xFF7A3E00),
    bandOrangeLight: Color(0xFF7A3E00),
    heading: Color(0xFF000000),
    body: Color(0xFF1F1F1F),
    dotActive: Color(0xFF4A0060),
    dotInactive: Color(0xFFFFFFFF),
    secondaryButtonFill: Color(0xFFFFFFFF),
    secondaryButtonOutline: Color(0xFF000000),
    waveOutline: Color(0xFF000000),
  );

  /// Palette of one [mode].
  static BenaaWelcomePalette forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  /// Palette that matches the mode of [tokens].
  static BenaaWelcomePalette of(BenaaTokens tokens) => forMode(tokens.mode);

  /// Background: lilac at the edge under the corner wave, light blush in
  /// the centre, pink lilac at the opposite edge.
  final Color backgroundEdge;
  final Color backgroundCenter;
  final Color backgroundEdgeOpposite;

  /// Top corner wave, front layer: deep purple to purple-magenta.
  final Color cornerPurple;
  final Color cornerPurpleLight;

  /// Top corner wave, middle layer: magenta.
  final Color cornerMagenta;
  final Color cornerMagentaLight;

  /// Top corner wave, back layer: orange to light orange.
  final Color cornerOrange;
  final Color cornerOrangeLight;

  /// Bottom band, light lilac-violet wave behind the purple one.
  final Color bandLilac;
  final Color bandLilacDeep;

  /// Bottom band, light pink wave in the middle (behind both sides).
  final Color bandPink;

  /// Bottom band, deep purple wave on the corner-wave side.
  final Color bandPurple;
  final Color bandPurpleLight;

  /// Bottom band, light yellow-orange wave behind the orange one.
  final Color bandYellow;
  final Color bandYellowLight;

  /// Bottom band, orange wave on the opposite side.
  final Color bandOrange;
  final Color bandOrangeLight;

  /// Centre line under the logo and the big title.
  final Color heading;

  /// Tagline and subtitle.
  final Color body;

  /// Page dots: current and other pages.
  final Color dotActive;
  final Color dotInactive;

  /// Outlined "sign in" pill: fill and outline.
  final Color secondaryButtonFill;
  final Color secondaryButtonOutline;

  /// Outline of the waves and the inactive dots (high contrast); null =
  /// none.
  final Color? waveOutline;

  /// Glossy vertical gradient of the "start now" pill (light magenta-purple
  /// top, deep purple bottom); null = the primary button of the tokens
  /// (flat in low-stimulation and high-contrast mode).
  final Color? primaryButtonTop;
  final Color? primaryButtonBottom;

  /// Gradient of the "start now" pill, or null for the token button.
  Gradient? get primaryButtonGradient {
    final top = primaryButtonTop;
    final bottom = primaryButtonBottom;
    if (top == null || bottom == null) return null;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom],
    );
  }
}

/// Colours of the portrait picker A04 and the portrait coming-soon page
/// (BK-103, reference
/// `design/references/BK-103/BK-103_02_picker_portrait_reference.png`).
///
/// The picker shares the wave family of the welcome screen: [waves] is the
/// welcome palette of the same mode (corner purple / magenta / orange,
/// lilac and purple band layers); this palette adds only what the picker
/// reference shows in other colours: the bright magenta back wave and the
/// gold / deep orange waves of the bottom band, the background, the
/// yellow rays and underlines, the orange page dot, the white card frames
/// and the back button. Values sampled from the reference. [Suggestion –
/// pending BK-103 approval]
@immutable
class BenaaPickerPalette {
  const BenaaPickerPalette({
    required this.waves,
    required this.backgroundEdge,
    required this.backgroundCenter,
    required this.backgroundEdgeOpposite,
    required this.bandMagenta,
    required this.bandMagentaDeep,
    required this.bandGold,
    required this.bandOrangeDeep,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.dotActive,
    required this.dotInactive,
    required this.cardFrame,
    required this.cardShadow,
    required this.cardOutline,
    required this.cardTextScrim,
    required this.backButtonFill,
    required this.backButtonIcon,
  });

  /// Standard mode: the colours of the reference.
  static const BenaaPickerPalette standard = BenaaPickerPalette(
    waves: BenaaWelcomePalette.standard,
    backgroundEdge: Color(0xFFF7E0FC),
    backgroundCenter: Color(0xFFFBEFFD),
    backgroundEdgeOpposite: Color(0xFFF0D7FC),
    bandMagenta: Color(0xFFF857DE),
    bandMagentaDeep: Color(0xFFD941D9),
    bandGold: Color(0xFFFEBC3A),
    bandOrangeDeep: Color(0xFFFD7925),
    title: Color(0xFF5C0868),
    subtitle: Color(0xFF6D198E),
    accent: Color(0xFFFCB306),
    dotActive: Color(0xFFFEA813),
    dotInactive: Color(0xFFD795EA),
    cardFrame: Color(0xFFFFFFFF),
    cardShadow: Color(0x33A040C0),
    cardOutline: null,
    cardTextScrim: null,
    backButtonFill: Color(0xF2FFFFFF),
    backButtonIcon: Color(0xFF701081),
  );

  /// Low-stimulation mode: muted tints of the same layout.
  static const BenaaPickerPalette lowStimulation = BenaaPickerPalette(
    waves: BenaaWelcomePalette.lowStimulation,
    backgroundEdge: Color(0xFFF3EEF4),
    backgroundCenter: Color(0xFFF8F5F6),
    backgroundEdgeOpposite: Color(0xFFF0ECF3),
    bandMagenta: Color(0xFFD9B8D3),
    bandMagentaDeep: Color(0xFFCDAECB),
    bandGold: Color(0xFFE9D6B0),
    bandOrangeDeep: Color(0xFFE0BFA5),
    title: Color(0xFF57305F),
    subtitle: Color(0xFF5E4A68),
    accent: Color(0xFFD9C08A),
    dotActive: Color(0xFF8A6A3A),
    dotInactive: Color(0xFFDCD6DF),
    cardFrame: Color(0xFFFFFFFF),
    cardShadow: Color(0x1F6D3A7E),
    cardOutline: null,
    cardTextScrim: null,
    backButtonFill: Color(0xFFFFFFFF),
    backButtonIcon: Color(0xFF6D3A7E),
  );

  /// High-contrast mode: white background, black outlines and texts, a
  /// white panel behind the card titles.
  static const BenaaPickerPalette highContrast = BenaaPickerPalette(
    waves: BenaaWelcomePalette.highContrast,
    backgroundEdge: Color(0xFFFFFFFF),
    backgroundCenter: Color(0xFFFFFFFF),
    backgroundEdgeOpposite: Color(0xFFFFFFFF),
    bandMagenta: Color(0xFF8A0052),
    bandMagentaDeep: Color(0xFF8A0052),
    bandGold: Color(0xFFFFD45C),
    bandOrangeDeep: Color(0xFF7A3E00),
    title: Color(0xFF000000),
    subtitle: Color(0xFF1F1F1F),
    accent: Color(0xFF7A3E00),
    dotActive: Color(0xFF4A0060),
    dotInactive: Color(0xFFFFFFFF),
    cardFrame: Color(0xFFFFFFFF),
    cardShadow: Color(0x00000000),
    cardOutline: Color(0xFF000000),
    cardTextScrim: Color(0xF2FFFFFF),
    backButtonFill: Color(0xFFFFFFFF),
    backButtonIcon: Color(0xFF000000),
  );

  /// Palette of one [mode].
  static BenaaPickerPalette forMode(BenaaThemeMode mode) => switch (mode) {
    BenaaThemeMode.standard => standard,
    BenaaThemeMode.lowStimulation => lowStimulation,
    BenaaThemeMode.highContrast => highContrast,
  };

  /// Palette that matches the mode of [tokens].
  static BenaaPickerPalette of(BenaaTokens tokens) => forMode(tokens.mode);

  /// The shared wave colours (welcome palette of the same mode).
  final BenaaWelcomePalette waves;

  /// Background: lilac pink under the corner wave, light blush in the
  /// middle, lilac at the opposite edge.
  final Color backgroundEdge;
  final Color backgroundCenter;
  final Color backgroundEdgeOpposite;

  /// Bottom band, bright magenta wave behind the purple one.
  final Color bandMagenta;
  final Color bandMagentaDeep;

  /// Bottom band, gold wave behind the orange one.
  final Color bandGold;

  /// Bottom band, deep orange at the outer end of the orange wave.
  final Color bandOrangeDeep;

  /// Title and card titles.
  final Color title;

  /// Subtitle under the title.
  final Color subtitle;

  /// Yellow rays beside the title and underline strokes of the card
  /// titles.
  final Color accent;

  /// Page dots: current and other pages.
  final Color dotActive;
  final Color dotInactive;

  /// White frame around the card pictures and its soft shadow.
  final Color cardFrame;
  final Color cardShadow;

  /// Outline of the cards and the back button (high contrast); null =
  /// none.
  final Color? cardOutline;

  /// Panel behind the card titles (high contrast); null = none.
  final Color? cardTextScrim;

  /// Rounded square back button: fill and arrow.
  final Color backButtonFill;
  final Color backButtonIcon;
}
