import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'language_switch.dart';
import 'module_tile.dart';

/// Asset path of the Benaa Center logo (copy of `assets/brand/logo.jpg`).
const String benaaLogoAsset = 'assets/brand/logo.jpg';

/// Home screen: logo, app title, welcome line, the Skill Building module tile
/// and the language switch.
///
/// Layout: one column in portrait, two panes (brand | modules) in landscape.
/// The window size class (compact / medium / expanded) sets the padding; the
/// shortest side sets the tile size.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onLocaleChanged});

  /// Called when the user picks another language.
  final ValueChanged<Locale> onLocaleChanged;

  void _openSkillBuilding(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.comingSoon)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sizeClass = WindowSizeClass.fromWidth(constraints.maxWidth);
            // Two panes in landscape (phone and tablet); one column in
            // portrait, where the content reads better centred.
            final isWide = constraints.maxWidth > constraints.maxHeight;
            final padding = sizeClass == WindowSizeClass.compact
                ? BenaaSpacing.md
                : BenaaSpacing.lg;

            final tile = ModuleTile(
              key: const Key('skillBuildingTile'),
              icon: Icons.extension_rounded,
              title: l10n.skillBuildingTitle,
              subtitle: l10n.skillBuildingSubtitle,
              onTap: () => _openSkillBuilding(context),
              // Large tile only when both sides are at least medium
              // (tablets); phones in landscape keep the compact tile.
              large:
                  constraints.biggest.shortestSide >= BenaaBreakpoints.medium,
            );

            return Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguageSwitch(onChanged: onLocaleChanged),
                  ),
                  const SizedBox(height: BenaaSpacing.sm),
                  Expanded(
                    child: isWide
                        ? _WideBody(tile: tile)
                        : _NarrowBody(tile: tile),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Single column: brand on top, module tile below.
class _NarrowBody extends StatelessWidget {
  const _NarrowBody({required this.tile});

  final Widget tile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final logoSize = (constraints.maxHeight * 0.3).clamp(96.0, 280.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: BenaaSizes.maxContentWidth * 0.6,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Brand(logoSize: logoSize),
                    const SizedBox(height: BenaaSpacing.xl),
                    tile,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Two panes: brand at the start, module tile at the end.
class _WideBody extends StatelessWidget {
  const _WideBody({required this.tile});

  final Widget tile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final logoSize = (constraints.maxHeight * 0.45).clamp(96.0, 320.0);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BenaaSizes.maxContentWidth,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: _Brand(logoSize: logoSize),
                  ),
                ),
                const SizedBox(width: BenaaSpacing.xl),
                Expanded(child: SingleChildScrollView(child: tile)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Logo, app title and welcome line.
class _Brand extends StatelessWidget {
  const _Brand({required this.logoSize});

  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(BenaaRadius.xl),
          child: ColoredBox(
            color: BenaaColors.logoBackground,
            child: Image.asset(
              benaaLogoAsset,
              key: const Key('benaaLogo'),
              width: logoSize,
              height: logoSize,
              fit: BoxFit.contain,
              semanticLabel: l10n.logoSemanticLabel,
            ),
          ),
        ),
        const SizedBox(height: BenaaSpacing.md),
        Text(
          l10n.appTitle,
          style: textTheme.displaySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: BenaaSpacing.xs),
        Text(
          l10n.welcomeMessage,
          style: textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
