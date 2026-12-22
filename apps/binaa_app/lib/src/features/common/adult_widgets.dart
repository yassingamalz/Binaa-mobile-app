/// Building blocks of the adult screens (A03, A05, A06, S01, admin-only):
/// a calm page with the logo, a title and one readable column, and the
/// digit keypad of the adult gate and the specialist PIN.
///
/// Design-system tokens only; the layout follows the text direction (RTL
/// in Arabic, LTR in English) and fits phones and tablets in both
/// orientations (one centred column, at most [AdultPage.maxWidth] wide).
/// Phones are held in portrait on these pages, like the welcome screen
/// and the picker (D53).
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/binaa_logo.dart';
import '../../common/orientation_lock.dart';

/// A scrolling adult page: back button (optional), logo, title, subtitle
/// and [children] in one column.
class AdultPage extends StatelessWidget {
  const AdultPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.onBack,
    this.backKey = const Key('adultBackButton'),
    this.showLogo = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Back button (and system back); none when null.
  final VoidCallback? onBack;
  final Key backKey;
  final bool showLogo;

  /// Width of the column on tablets.
  static const double maxWidth = 560;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final back = onBack;
    final shortScreen = MediaQuery.sizeOf(context).height < 500;
    return _PhonePortrait(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back?.call();
        },
        child: Scaffold(
          backgroundColor: tokens.surface,
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: BinaaSizes.minTouchTarget + BinaaSpacing.sm,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: back == null
                        ? null
                        : Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: BinaaSpacing.sm,
                            ),
                            child: IconButton(
                              key: backKey,
                              tooltip: AppLocalizations.of(context).backAction,
                              iconSize: BinaaSizes.icon,
                              constraints: const BoxConstraints(
                                minWidth: BinaaSizes.minTouchTarget,
                                minHeight: BinaaSizes.minTouchTarget,
                              ),
                              color: tokens.ink,
                              onPressed: back,
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      BinaaSpacing.lg,
                      0,
                      BinaaSpacing.lg,
                      BinaaSpacing.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: maxWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (showLogo && !shortScreen) ...[
                              const Center(child: BinaaLogo(height: 88)),
                              const SizedBox(height: BinaaSpacing.md),
                            ],
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: text.headlineSmall?.copyWith(
                                color: tokens.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: BinaaSpacing.sm),
                              Text(
                                subtitle!,
                                textAlign: TextAlign.center,
                                style: text.bodyLarge?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: BinaaSpacing.lg),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
                  child: Center(child: child),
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
