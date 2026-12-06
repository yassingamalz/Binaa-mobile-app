import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../child/child_shell.dart';
import '../common/benaa_logo.dart';
import '../common/gradient_button.dart';
import '../common/illustrations.dart';
import '../common/language_switch.dart';

/// Welcome screen (reference BK-032_01). Free orientation (D8):
/// side by side in landscape (text at the start side, hero at the end side),
/// stacked in portrait.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const int _pageCount = 3;

  void _getStarted(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ChildShell()));
  }

  void _signIn(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.signInComingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('welcomeScreen'),
      body: BenaaWaveBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final landscape = constraints.maxWidth > constraints.maxHeight;
              final content = _WelcomeContent(
                compactHeight: constraints.maxHeight < 480,
                logoSize: constraints.maxHeight < 480
                    ? 64
                    : (landscape ? 120 : 88),
                onGetStarted: () => _getStarted(context),
                onSignIn: () => _signIn(context),
              );
              return landscape
                  ? _LandscapeLayout(content: content)
                  : _PortraitLayout(content: content);
            },
          ),
        ),
      ),
    );
  }
}

class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({required this.content});

  final Widget content;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: BenaaSpacing.md),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: content),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.all(BenaaSpacing.md),
            child: Column(
              children: [
                const Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: _LanguagePill(),
                ),
                const SizedBox(height: BenaaSpacing.sm),
                Expanded(
                  child: Center(
                    child: BenaaIllustration(BenaaIllustrations.welcomeHero),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({required this.content});

  final Widget content;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final heroWidth = (constraints.maxWidth - 2 * BenaaSpacing.lg).clamp(
          0.0,
          constraints.maxHeight * 0.28 * 4 / 3,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.all(BenaaSpacing.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - 2 * BenaaSpacing.md,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: _LanguagePill(),
                ),
                const SizedBox(height: BenaaSpacing.md),
                BenaaIllustration(
                  BenaaIllustrations.welcomeHero,
                  width: heroWidth,
                ),
                const SizedBox(height: BenaaSpacing.lg),
                content,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Language switch on a white pill, readable above the waves.
class _LanguagePill extends StatelessWidget {
  const _LanguagePill();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: BenaaColors.white,
        borderRadius: BorderRadius.all(Radius.circular(BenaaRadius.xl)),
        boxShadow: BenaaShadows.soft,
      ),
      child: LanguageSwitch(),
    );
  }
}

class _WelcomeContent extends StatelessWidget {
  const _WelcomeContent({
    required this.compactHeight,
    required this.logoSize,
    required this.onGetStarted,
    required this.onSignIn,
  });

  /// Small phones in landscape: smaller logo and spacing.
  final bool compactHeight;
  final double logoSize;
  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final gap = compactHeight ? BenaaSpacing.xs : BenaaSpacing.md;
    final buttonHeight = compactHeight
        ? BenaaSizes.minTouchTarget
        : BenaaSizes.buttonHeight;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: BenaaLogo(size: logoSize)),
          SizedBox(height: gap),
          Text(
            l10n.welcomeCenterLine,
            textAlign: TextAlign.center,
            style:
                (compactHeight ? textTheme.titleMedium : textTheme.titleLarge)
                    ?.copyWith(
                      color: BenaaColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
          ),
          Text(
            l10n.welcomeTagline,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
          SizedBox(height: gap),
          const Center(
            child: _PageDots(current: 0, count: WelcomeScreen._pageCount),
          ),
          SizedBox(height: gap),
          Text(
            l10n.welcomeTitle,
            textAlign: TextAlign.center,
            style: compactHeight
                ? textTheme.headlineSmall
                : textTheme.headlineMedium,
          ),
          Text(
            l10n.welcomeSubtitle,
            textAlign: TextAlign.center,
            style: compactHeight ? textTheme.bodyMedium : textTheme.bodyLarge,
          ),
          SizedBox(height: compactHeight ? BenaaSpacing.sm : BenaaSpacing.lg),
          GradientButton(
            key: const Key('getStartedButton'),
            label: l10n.welcomeGetStarted,
            icon: Icons.chevron_right_rounded,
            height: buttonHeight,
            onPressed: onGetStarted,
          ),
          SizedBox(height: compactHeight ? BenaaSpacing.sm : BenaaSpacing.md),
          OutlinedButton.icon(
            key: const Key('signInButton'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(BenaaSizes.minTouchTarget, buttonHeight),
              backgroundColor: BenaaColors.white,
            ),
            onPressed: onSignIn,
            icon: const Icon(Icons.person_outline_rounded),
            label: Text(l10n.welcomeSignIn),
          ),
        ],
      ),
    );
  }
}

/// Page dots of the welcome pages (only page 1 exists for now).
class _PageDots extends StatelessWidget {
  const _PageDots({required this.current, required this.count});

  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.pageIndicatorLabel(current + 1, count),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: BenaaSpacing.xs),
                width: i == current ? BenaaSpacing.lg : BenaaSpacing.sm + 2,
                height: BenaaSpacing.sm + 2,
                decoration: BoxDecoration(
                  color: i == current
                      ? BenaaColors.primary
                      : BenaaColors.progressTrack,
                  borderRadius: BorderRadius.circular(BenaaRadius.sm),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
