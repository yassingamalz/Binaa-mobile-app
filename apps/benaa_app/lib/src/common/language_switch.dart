import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';

/// Arabic / English switch (BK-095): a pill segmented control on a solid
/// white surface, 56 dp tall with two 48 dp segments. Each language name is
/// shown in its own language. The selected segment is filled with the
/// primary colour and carries a check mark (state not shown by colour
/// alone). Order follows the text direction: Arabic first (right) in RTL.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key, this.large = false});

  /// Tablets: 64 dp tall with 56 dp segments and 18 dp labels.
  final bool large;

  /// Widest outline of the pill (high-contrast mode); the outline is
  /// drawn inside the pill, so it is added to the height.
  static const double _maxBorder = 2;

  /// Height reserved for the control (the pill is at most this tall).
  static double heightFor({required bool large}) =>
      _segmentHeight(large) + 2 * BenaaSpacing.xs + 2 * _maxBorder;

  static double _segmentHeight(bool large) => large
      ? BenaaSizes.minTouchTarget + BenaaSpacing.sm
      : BenaaSizes.minTouchTarget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final current = Localizations.localeOf(context).languageCode;
    final locale = ref.read(localeProvider.notifier);
    void onChanged(Locale value) => locale.setLocale(value);
    final highContrast = tokens.mode == BenaaThemeMode.highContrast;
    Widget segment(String code, String label, Key key) => _Segment(
      label: label,
      textKey: key,
      selected: current == code,
      large: large,
      onTap: () => onChanged(Locale(code)),
    );
    return Semantics(
      label: l10n.languageLabel,
      container: true,
      explicitChildNodes: true,
      child: Container(
        key: const Key('languageSwitch'),
        padding: const EdgeInsets.all(BenaaSpacing.xs),
        decoration: ShapeDecoration(
          color: tokens.surfaceCard,
          shape: StadiumBorder(
            side: BorderSide(
              color: highContrast
                  ? tokens.outline
                  : tokens.primary.withValues(alpha: 0.3),
              width: highContrast ? tokens.outlineWidth : 1.5,
            ),
          ),
          shadows: tokens.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            segment('ar', l10n.languageArabic, const Key('languageAr')),
            const SizedBox(width: BenaaSpacing.xxs),
            segment('en', l10n.languageEnglish, const Key('languageEn')),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.textKey,
    required this.selected,
    required this.large,
    required this.onTap,
  });

  final String label;
  final Key textKey;
  final bool selected;
  final bool large;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final foreground = selected ? tokens.onPrimary : tokens.primaryDark;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        type: selected ? MaterialType.canvas : MaterialType.transparency,
        color: selected ? tokens.primary : null,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: selected ? null : onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: large ? 104 : 88,
              minHeight: LanguageSwitch._segmentHeight(large),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: large ? BenaaSpacing.lg - 4 : BenaaSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(
                      Icons.check_rounded,
                      color: foreground,
                      size: large
                          ? BenaaTypeScale.titleLarge
                          : BenaaTypeScale.titleMedium + BenaaSpacing.xxs,
                    ),
                    const SizedBox(width: BenaaSpacing.xs),
                  ],
                  Text(
                    label,
                    key: textKey,
                    maxLines: 1,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: large
                          ? BenaaTypeScale.titleMedium + BenaaSpacing.xxs
                          : BenaaTypeScale.titleMedium,
                      color: foreground,
                      fontWeight: BenaaFonts.extraBold,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Language button of the welcome screen (user choice L1, phone test
/// 2026-12-08): a white pill with a globe and the full name of the other
/// language – "English" in Arabic, "العربية" in English. A tap switches
/// to it. Screen readers hear [AppLocalizations.languageToggleLabel].
/// On a narrow screen the name gets smaller (down to [minFontSize]) so it
/// fits in [maxWidth]; it is never shortened (user 2026-12-08).
/// Keys: `languageSwitch` (the pill) and `languageEn` / `languageAr` (the
/// label of the language it opens).
class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({
    super.key,
    this.large = false,
    this.maxWidth = double.infinity,
  });

  /// Tablets: 56 dp high instead of 48 dp.
  final bool large;

  /// Room for the pill; the name gets smaller to fit it.
  final double maxWidth;

  /// Smallest font size of the language name.
  static const double minFontSize = 12;

  static double _fontSize(bool large) => large ? 20 : 17;

  static TextStyle? _style(BuildContext context, double fontSize) =>
      Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: fontSize,
        fontWeight: BenaaFonts.extraBold,
        height: 1.2,
      );

  static String _label(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return arabic ? l10n.languageEnglish : l10n.languageArabic;
  }

  static const double _iconGap = BenaaSpacing.xs + 2;

  static double _padding(bool large) =>
      large ? BenaaSpacing.md + BenaaSpacing.xs : BenaaSpacing.md - 2;

  /// Font size, then pill size, in [context] (text scale included), so
  /// layouts can reserve its place before building it.
  static ({double fontSize, Size size}) layoutOf(
    BuildContext context, {
    required bool large,
    double maxWidth = double.infinity,
  }) {
    final base = large
        ? BenaaSizes.minTouchTarget + BenaaSpacing.sm
        : BenaaSizes.minTouchTarget;
    ({double fontSize, Size size}) measure(double fontSize) {
      final painter = TextPainter(
        text: TextSpan(text: _label(context), style: _style(context, fontSize)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final height = math.max(base, painter.height + BenaaSpacing.md);
      final width =
          painter.width + fontSize * 1.3 + _iconGap + 2 * _padding(large);
      painter.dispose();
      return (
        fontSize: fontSize,
        size: Size(
          math.max(width, height).ceilToDouble(),
          height.ceilToDouble(),
        ),
      );
    }

    var result = measure(_fontSize(large));
    while (result.size.width > maxWidth && result.fontSize > minFontSize) {
      result = measure(math.max(minFontSize, result.fontSize - 0.5));
    }
    return result;
  }

  /// Size of the pill (see [layoutOf]).
  static Size sizeOf(
    BuildContext context, {
    required bool large,
    double maxWidth = double.infinity,
  }) => layoutOf(context, large: large, maxWidth: maxWidth).size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPickerPalette.of(tokens);
    final outline = palette.cardOutline;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final target = arabic ? const Locale('en') : const Locale('ar');
    final layout = layoutOf(context, large: large, maxWidth: maxWidth);
    final size = layout.size;
    final radius = BorderRadius.circular(size.height / 2);
    final color = palette.backButtonIcon;
    return Semantics(
      button: true,
      label: l10n.languageToggleLabel,
      excludeSemantics: true,
      child: Container(
        key: const Key('languageSwitch'),
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          color: palette.backButtonFill,
          borderRadius: radius,
          border: outline == null
              ? Border.all(color: palette.cardFrame, width: 1.5)
              : Border.all(color: outline, width: tokens.outlineWidth),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => ref.read(localeProvider.notifier).setLocale(target),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.language_rounded,
                  color: color,
                  size: layout.fontSize * 1.3,
                ),
                const SizedBox(width: _iconGap),
                Text(
                  _label(context),
                  key: Key(arabic ? 'languageEn' : 'languageAr'),
                  maxLines: 1,
                  softWrap: false,
                  style: _style(
                    context,
                    layout.fontSize,
                  )?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
