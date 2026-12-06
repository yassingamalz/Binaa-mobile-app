// Specimen sheets of the design system (BK-019), rendered by
// test/bk019_golden_test.dart. Test-only: the labels below are specimen
// captions, not app UI (app text always comes from packages/l10n).
import 'dart:io';
import 'dart:typed_data';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Specimen sheets.
enum Sheet { colours, typography, components, childElements }

String sheetId(Sheet s) => switch (s) {
  Sheet.colours => 'colours',
  Sheet.typography => 'typography',
  Sheet.components => 'components',
  Sheet.childElements => 'child_elements',
};

String modeId(BenaaThemeMode m) => switch (m) {
  BenaaThemeMode.standard => '',
  BenaaThemeMode.lowStimulation => '_low_stimulation',
  BenaaThemeMode.highContrast => '_high_contrast',
};

/// Bilingual specimen captions.
class Captions {
  const Captions(this.ar);
  final bool ar;

  String t(String en, String arabic) => ar ? arabic : en;

  String sheet(Sheet s) => switch (s) {
    Sheet.colours => t('Colour tokens', 'رموز الألوان'),
    Sheet.typography => t('Typography – Cairo', 'الخطوط – Cairo'),
    Sheet.components => t('Components', 'المكوّنات'),
    Sheet.childElements => t('Child elements', 'عناصر الطفل'),
  };

  String mode(BenaaThemeMode m) => switch (m) {
    BenaaThemeMode.standard => t('Standard mode', 'الوضع العادي'),
    BenaaThemeMode.lowStimulation => t(
      'Low-stimulation mode',
      'وضع التحفيز المنخفض',
    ),
    BenaaThemeMode.highContrast => t(
      'High-contrast mode',
      'وضع التباين العالي',
    ),
  };
}

/// One specimen page: header (sheet + mode) and the sheet body.
class SpecimenPage extends StatelessWidget {
  const SpecimenPage({
    super.key,
    required this.sheet,
    required this.ar,
    this.worldIcons = const [],
  });

  final Sheet sheet;
  final bool ar;

  /// PNG bytes of a few world icons (read from the app's assets).
  final List<Uint8List> worldIcons;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final c = Captions(ar);
    final text = Theme.of(context).textTheme;
    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: t.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BenaaSpacing.md,
              vertical: BenaaSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(c.sheet(sheet), style: text.titleLarge),
                    const SizedBox(width: BenaaSpacing.md),
                    Text('${c.mode(t.mode)} · BK-019', style: text.bodySmall),
                  ],
                ),
                const SizedBox(height: BenaaSpacing.sm),
                Expanded(
                  child: switch (sheet) {
                    Sheet.colours => _ColourSheet(c: c),
                    Sheet.typography => _TypographySheet(c: c),
                    Sheet.components => _ComponentSheet(c: c),
                    Sheet.childElements => _ChildSheet(
                      c: c,
                      worldIcons: worldIcons,
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Colours ----------------------------------------------------------------

String hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

String grade(double r) {
  if (r >= 7) return 'AAA';
  if (r >= 4.5) return 'AA';
  if (r >= 3) return 'AA large/UI';
  return 'decor';
}

class _Swatch {
  const _Swatch(this.name, this.fill, this.fg, {this.textSwatch = false});
  final String name;
  final Color fill;
  final Color fg;

  /// True when the token is the foreground (text / mark) colour.
  final bool textSwatch;
}

class _ColourSheet extends StatelessWidget {
  const _ColourSheet({required this.c});
  final Captions c;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final standard = t.mode == BenaaThemeMode.standard;
    final swatches = [
      _Swatch('primary', t.primary, t.onPrimary),
      _Swatch('primaryDark', t.primaryDark, t.onPrimary),
      if (standard)
        const _Swatch(
          'primaryLight',
          BenaaColors.primaryLight,
          BenaaColors.white,
        ),
      _Swatch('secondary', t.secondary, t.onPrimary),
      _Swatch('secondaryDeep', t.secondaryDeep, t.onPrimary),
      _Swatch('tertiary', t.tertiary, t.onTertiary),
      if (standard)
        const _Swatch('brandBlush', BenaaColors.brandBlush, BenaaColors.ink),
      _Swatch('surface', t.surface, t.ink),
      _Swatch('surfaceCard', t.surfaceCard, t.ink),
      _Swatch('surfaceTint', t.surfaceTint, t.ink),
      _Swatch('ink', t.surfaceCard, t.ink, textSwatch: true),
      _Swatch('inkMuted', t.surfaceCard, t.inkMuted, textSwatch: true),
      _Swatch(
        'outlineStrong',
        t.surfaceCard,
        t.outlineStrong,
        textSwatch: true,
      ),
      _Swatch('progress', t.progressTrack, t.progress, textSwatch: true),
      _Swatch('success', t.surfaceCard, t.success, textSwatch: true),
      _Swatch('star', t.surfaceCard, t.star, textSwatch: true),
      _Swatch('error', t.surfaceCard, t.error, textSwatch: true),
      _Swatch('focus', t.surfaceCard, t.focus, textSwatch: true),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 9;
        const gap = BenaaSpacing.sm;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final rows = (swatches.length / columns).ceil();
        final height = ((constraints.maxHeight - gap * (rows - 1)) / rows)
            .clamp(0.0, 220.0);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in swatches)
              SizedBox(
                width: width,
                height: height,
                child: _SwatchTile(s: s, ar: c.ar),
              ),
          ],
        );
      },
    );
  }
}

class _SwatchTile extends StatelessWidget {
  const _SwatchTile({required this.s, required this.ar});
  final _Swatch s;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final ratio = contrast(s.fill, s.fg);
    final token = s.textSwatch ? s.fg : s.fill;
    final caption = text.labelSmall?.copyWith(color: t.ink, height: 1.2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: s.fill,
              borderRadius: BorderRadius.circular(BenaaRadius.md),
              border: Border.all(
                color: t.mode == BenaaThemeMode.highContrast
                    ? t.ink
                    : t.outline,
                width: t.outlineWidth,
              ),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(BenaaSpacing.xs),
                child: Text(
                  ar ? 'بناء Aa' : 'Aa بناء',
                  style: text.titleMedium?.copyWith(
                    color: s.fg,
                    fontWeight: BenaaFonts.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: BenaaSpacing.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            s.name,
            style: caption?.copyWith(fontWeight: BenaaFonts.bold),
          ),
        ),
        Text(hex(token), style: caption, textDirection: TextDirection.ltr),
        Text('${ratio.toStringAsFixed(2)}:1 ${grade(ratio)}', style: caption),
      ],
    );
  }
}

// --- Typography -------------------------------------------------------------

class _TypographySheet extends StatelessWidget {
  const _TypographySheet({required this.c});
  final Captions c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final t = BenaaTokens.of(context);
    final sample = c.t('Building skills together', 'احنا بنبني مع بعض');
    final short = c.t('Skill Building', 'تنمية المهارات');
    final rows = <(String, TextStyle?, String)>[
      ('displaySmall', text.displaySmall, short),
      ('headlineMedium', text.headlineMedium, short),
      ('headlineSmall', text.headlineSmall, sample),
      ('titleLarge', text.titleLarge, sample),
      ('titleMedium', text.titleMedium, sample),
      ('titleSmall', text.titleSmall, sample),
      ('bodyLarge', text.bodyLarge, sample),
      ('bodyMedium', text.bodyMedium, sample),
      ('bodySmall', text.bodySmall, sample),
      ('labelLarge', text.labelLarge, c.t('Start now', 'ابدأ الآن')),
      ('labelMedium', text.labelMedium, c.t('Home', 'الرئيسية')),
      (
        c.t('Mixed text and digits', 'نص مختلط وأرقام'),
        text.titleMedium,
        c.t('Benaa بناء 123 ١٢٣', 'بناء Benaa ١٢٣ 123'),
      ),
    ];
    Widget row((String, TextStyle?, String) r) {
      final (name, style, sampleText) = r;
      final size = style?.fontSize?.round();
      final weight = style?.fontWeight?.value;
      return Padding(
        padding: const EdgeInsets.only(bottom: BenaaSpacing.xxs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 104,
              child: Text(
                '$name\n$size / $weight',
                style: text.labelSmall?.copyWith(
                  color: t.inkMuted,
                  height: 1.2,
                ),
              ),
            ),
            Expanded(
              child: Text(
                sampleText,
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return FittedBox(
      alignment: AlignmentDirectional.topStart,
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 760,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(children: [for (final r in rows.take(5)) row(r)]),
            ),
            const SizedBox(width: BenaaSpacing.md),
            Expanded(
              child: Column(children: [for (final r in rows.skip(5)) row(r)]),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Components -------------------------------------------------------------

class _ComponentSheet extends StatelessWidget {
  const _ComponentSheet({required this.c});
  final Captions c;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final buttons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PrimaryButton(label: c.t('Start now', 'ابدأ الآن')),
        const SizedBox(height: BenaaSpacing.sm),
        FilledButton(onPressed: () {}, child: Text(c.t('Continue', 'متابعة'))),
        const SizedBox(height: BenaaSpacing.sm),
        OutlinedButton(
          onPressed: () {},
          child: Text(c.t('I am a parent', 'أنا وليّ أمر')),
        ),
        const SizedBox(height: BenaaSpacing.xs),
        TextButton(onPressed: () {}, child: Text(c.t('Skip', 'تخطٍّ'))),
      ],
    );
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(BenaaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(c.t('My journey', 'رحلتي في بناء'), style: text.titleLarge),
            Text(c.t('Stage two', 'المرحلة الثانية'), style: text.bodyMedium),
            const SizedBox(height: BenaaSpacing.sm),
            const LinearProgressIndicator(value: 0.65),
            const SizedBox(height: BenaaSpacing.sm),
            Wrap(
              spacing: BenaaSpacing.sm,
              runSpacing: BenaaSpacing.xs,
              children: [
                FilterChip(
                  selected: true,
                  label: Text(c.t('Sounds', 'الأصوات')),
                  onSelected: (_) {},
                ),
                FilterChip(
                  selected: false,
                  label: Text(c.t('Shapes', 'الأشكال')),
                  onSelected: (_) {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final dialog = DecoratedBox(
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(BenaaRadius.xl),
        border: t.mode == BenaaThemeMode.highContrast
            ? Border.all(color: t.ink, width: t.outlineWidth)
            : Border.all(color: t.outline, width: t.outlineWidth),
        boxShadow: t.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(BenaaSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_rounded, color: t.primary),
            Text(c.t('For adults', 'للكبار فقط'), style: text.titleLarge),
            Text(
              c.t('Hold the button for 3 seconds.', 'اضغط مطوّلًا ٣ ثوانٍ.'),
              style: text.bodyMedium,
            ),
            const SizedBox(height: BenaaSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () {},
                child: Text(c.t('Cancel', 'إلغاء')),
              ),
            ),
          ],
        ),
      ),
    );
    return FittedBox(
      alignment: AlignmentDirectional.topStart,
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 760,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: buttons),
            const SizedBox(width: BenaaSpacing.md),
            Expanded(child: card),
            const SizedBox(width: BenaaSpacing.md),
            Expanded(child: dialog),
          ],
        ),
      ),
    );
  }
}

/// Primary button as built in the app (gradient pill in standard mode, flat
/// in the other modes).
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    return DecoratedBox(
      decoration: t.primaryButtonDecoration(),
      child: SizedBox(
        height: BenaaSizes.buttonHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: t.onPrimary),
            ),
            const SizedBox(width: BenaaSpacing.sm),
            Icon(
              Icons.play_arrow_rounded,
              color: t.onPrimary,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    );
  }
}

// --- Child elements ---------------------------------------------------------

class _ChildSheet extends StatelessWidget {
  const _ChildSheet({required this.c, required this.worldIcons});
  final Captions c;
  final List<Uint8List> worldIcons;

  @override
  Widget build(BuildContext context) {
    final t = BenaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final hc = t.mode == BenaaThemeMode.highContrast;

    Widget railItem(IconData icon, String label, bool selected) => Container(
      width: BenaaSizes.railWidth - 2 * BenaaSpacing.sm,
      height: 72,
      decoration: BoxDecoration(
        color: selected ? t.primary : null,
        borderRadius: BorderRadius.circular(BenaaRadius.md),
        border: hc && selected
            ? Border.all(color: t.ink, width: t.outlineWidth)
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: BenaaSizes.iconChild,
            color: selected ? t.onPrimary : t.tertiary,
          ),
          Text(
            label,
            style: text.labelMedium?.copyWith(
              color: selected ? t.onPrimary : t.ink,
              fontWeight: BenaaFonts.bold,
            ),
          ),
        ],
      ),
    );

    final rail = Container(
      padding: const EdgeInsets.all(BenaaSpacing.sm),
      decoration: t.cardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          railItem(Icons.home_rounded, c.t('Home', 'الرئيسية'), true),
          railItem(
            Icons.sports_esports_rounded,
            c.t('Skills', 'المهارات'),
            false,
          ),
          railItem(
            Icons.emoji_events_rounded,
            c.t('Badges', 'إنجازاتي'),
            false,
          ),
        ],
      ),
    );

    final names = [
      c.t('Thinking', 'عالم التفكير'),
      c.t('Focus', 'عالم التركيز'),
      c.t('Shapes & colours', 'الأشكال والألوان'),
    ];
    Widget tile(int i) {
      final w = BenaaWorldColors.all[i].adaptTo(t);
      return Container(
        width: 150,
        height: 132,
        decoration: BoxDecoration(
          color: w.background,
          borderRadius: BorderRadius.circular(BenaaRadius.lg),
          border: Border.all(
            color: hc ? t.ink : t.surfaceCard,
            width: hc ? t.outlineWidth : 2,
          ),
          boxShadow: t.cardShadow,
        ),
        padding: const EdgeInsets.all(BenaaSpacing.sm),
        child: Column(
          children: [
            Expanded(
              child: i < worldIcons.length
                  ? Image.memory(worldIcons[i], fit: BoxFit.contain)
                  : Icon(Icons.extension_rounded, size: 48, color: w.accent),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    names[i],
                    style: text.titleSmall?.copyWith(color: t.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: w.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: t.onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Game targets: 64 dp minimum, 16 dp gap (NFR-A11Y-01, -02).
    Widget target(Color colour, IconData icon) => Container(
      width: BenaaSizes.childTouchTarget + 16,
      height: BenaaSizes.childTouchTarget + 16,
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(BenaaRadius.lg),
        border: Border.all(
          color: hc ? t.ink : t.outline,
          width: hc ? t.outlineWidth : 2,
        ),
        boxShadow: t.cardShadow,
      ),
      child: Icon(icon, size: 44, color: colour),
    );

    final replay = Container(
      width: BenaaSizes.replayButton,
      height: BenaaSizes.replayButton,
      decoration: BoxDecoration(
        color: t.primary,
        shape: BoxShape.circle,
        border: hc ? Border.all(color: t.ink, width: t.outlineWidth) : null,
        boxShadow: t.buttonShadow,
      ),
      child: Icon(Icons.volume_up_rounded, size: 36, color: t.onPrimary),
    );

    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: t.star, size: BenaaSizes.iconChild),
        const SizedBox(width: BenaaSpacing.xs),
        Text('320', style: text.titleLarge?.copyWith(color: t.ink)),
        const SizedBox(width: BenaaSpacing.md),
        Icon(
          Icons.check_circle_rounded,
          color: t.success,
          size: BenaaSizes.iconChild,
        ),
        const SizedBox(width: BenaaSpacing.xs),
        Text('12', style: text.titleLarge?.copyWith(color: t.ink)),
      ],
    );

    return FittedBox(
      alignment: Alignment.topLeft,
      fit: BoxFit.scaleDown,
      // D34: the child screens keep the reference order in Arabic too
      // (rail on the left, tiles from the left), so the row is LTR; the
      // text inside stays RTL.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            rail,
            const SizedBox(width: BenaaSpacing.lg),
            Directionality(
              textDirection: c.ar ? TextDirection.rtl : TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0)
                            const SizedBox(width: BenaaSizes.childTargetGap),
                          Directionality(
                            textDirection: c.ar
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: tile(i),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: BenaaSpacing.md),
                  Row(
                    children: [
                      target(t.secondaryDeep, Icons.circle),
                      const SizedBox(width: BenaaSizes.childTargetGap),
                      target(t.primary, Icons.square_rounded),
                      const SizedBox(width: BenaaSizes.childTargetGap),
                      target(t.tertiary, Icons.change_history_rounded),
                      const SizedBox(width: BenaaSpacing.lg),
                      replay,
                    ],
                  ),
                  const SizedBox(height: BenaaSpacing.md),
                  stars,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reads up to three world icons from the app's assets (read-only). Missing
/// files fall back to a Material icon in the sheet.
List<Uint8List> readWorldIcons() {
  const names = ['world_thinking', 'world_focus', 'world_shapes_colors'];
  final result = <Uint8List>[];
  for (final name in names) {
    final file = File(
      '../../apps/benaa_app/assets/illustrations/worlds/$name.png',
    );
    if (!file.existsSync()) return result;
    result.add(file.readAsBytesSync());
  }
  return result;
}
