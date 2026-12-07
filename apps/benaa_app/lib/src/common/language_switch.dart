import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import 'portrait_backdrop.dart';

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
                      fontWeight: BenaaFonts.bold,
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

/// Language button of the welcome screen (BK-103, user review
/// 2026-12-07: the "English" pill was "molto brutto"): the white rounded
/// square of the picker back button ([PortraitSquareButton], rule R7)
/// with the short name of the other language in bold purple – "EN" in
/// Arabic, "ع" in English. A tap switches to it. Screen readers hear
/// [AppLocalizations.languageToggleLabel]. Keys: `languageSwitch` (the
/// square) and `languageEn` / `languageAr` (the label of the language it
/// opens).
class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({super.key, this.large = false});

  /// Tablets: 56 dp instead of 48 dp.
  final bool large;

  static double _fontSize(bool large) => large ? 22 : 19;

  static TextStyle? _style(BuildContext context, bool large) =>
      Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: _fontSize(large),
        fontWeight: BenaaFonts.bold,
        height: 1.2,
      );

  /// Side of the square in [context] (text scale included), so layouts
  /// can reserve its place before building it.
  static double sideOf(BuildContext context, {required bool large}) {
    final painter = TextPainter(
      text: TextSpan(
        text: AppLocalizations.of(context).languageToggleShort,
        style: _style(context, large),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final base = large
        ? BenaaSizes.minTouchTarget + BenaaSpacing.sm
        : BenaaSizes.minTouchTarget;
    final side = math.max(
      base,
      math.max(painter.width, painter.height) + BenaaSpacing.md,
    );
    painter.dispose();
    return side.ceilToDouble();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = BenaaPickerPalette.of(BenaaTokens.of(context));
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final target = arabic ? const Locale('en') : const Locale('ar');
    final side = sideOf(context, large: large);
    return PortraitSquareButton(
      decorationKey: const Key('languageSwitch'),
      semanticLabel: l10n.languageToggleLabel,
      width: side,
      height: side,
      onPressed: () => ref.read(localeProvider.notifier).setLocale(target),
      child: Text(
        l10n.languageToggleShort,
        key: Key(arabic ? 'languageEn' : 'languageAr'),
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        style: _style(context, large)?.copyWith(color: palette.backButtonIcon),
      ),
    );
  }
}
