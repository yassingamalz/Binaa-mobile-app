import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'backend/models.dart';
import 'router.dart';
import 'scope.dart';
import 'widgets/brand.dart';
import 'widgets/common.dart';
import 'widgets/contact_icon.dart';

/// One entry of the role-based menu (FR-ID-04).
class _MenuItem {
  const _MenuItem(this.key, this.route, this.icon, this.label);

  final String key;
  final String route;
  final IconData icon;
  final String label;
}

/// Frame of every signed-in page: navigation rail with the entries of the
/// roles the account holds (FR-ID-04, no free role picker, D22), top bar
/// with the center, the user, the language switch and sign-out.
class DashboardShell extends StatelessWidget {
  const DashboardShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  static List<_MenuItem> _items(AppLocalizations l, StaffUser user) => [
    if (user.isSpecialist)
      _MenuItem(
        'menu_home',
        DashRoutes.specialistHome,
        Icons.dashboard_outlined,
        l.dashMenuHome,
      ),
    if (user.isSpecialist)
      _MenuItem(
        'menu_children',
        DashRoutes.children,
        Icons.child_care_outlined,
        l.dashMenuChildren,
      ),
    _MenuItem(
      'menu_contact',
      DashRoutes.contact,
      Icons.forum_outlined,
      l.commStaffTitle,
    ),
    _MenuItem(
      'menu_library',
      DashRoutes.library,
      Icons.local_library_outlined,
      l.dashMenuLibrary,
    ),
    _MenuItem(
      'menu_content',
      DashRoutes.content,
      Icons.fact_check_outlined,
      l.dashMenuContent,
    ),
    if (user.isAdmin) ...[
      _MenuItem(
        'menu_users',
        DashRoutes.users,
        Icons.manage_accounts_outlined,
        l.dashMenuUsers,
      ),
      _MenuItem(
        'menu_children_admin',
        DashRoutes.childrenAdmin,
        Icons.family_restroom_outlined,
        l.dashMenuChildrenAdmin,
      ),
      _MenuItem(
        'menu_reports',
        DashRoutes.reports,
        Icons.assessment_outlined,
        l.dashMenuReports,
      ),
    ],
    _MenuItem(
      'menu_settings',
      DashRoutes.settings,
      Icons.settings_outlined,
      l.dashMenuSettings,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = DashboardScope.of(context);
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return ListenableBuilder(
      listenable: scope.session,
      builder: (context, _) {
        final user = scope.session.user;
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final items = _items(l, user);
        var selected = items.lastIndexWhere(
          (i) => location.startsWith(i.route),
        );
        // W03 opened from W09 by an admin keeps W09 highlighted.
        if (selected < 0 &&
            location.startsWith(DashRoutes.children) &&
            user.isAdmin) {
          selected = items.indexWhere(
            (i) => i.route == DashRoutes.childrenAdmin,
          );
        }
        final wide = MediaQuery.sizeOf(context).width >= 1200;
        return Scaffold(
          backgroundColor: tokens.surface,
          body: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.surfaceCard,
                  border: BorderDirectional(
                    end: BorderSide(color: tokens.outline),
                  ),
                ),
                child: NavigationRail(
                  key: const Key('dashRail'),
                  extended: wide,
                  minExtendedWidth: 240,
                  minWidth: 112,
                  backgroundColor: tokens.surfaceCard,
                  labelType: wide
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: BinaaSpacing.md,
                    ),
                    child: BinaaMark(showTitle: wide),
                  ),
                  selectedIndex: selected < 0 ? null : selected,
                  onDestinationSelected: (i) => context.go(items[i].route),
                  destinations: [
                    for (final item in items)
                      NavigationRailDestination(
                        icon: item.route == DashRoutes.contact
                            ? ContactIcon(key: Key(item.key), icon: item.icon)
                            : Icon(item.icon, key: Key(item.key)),
                        label: Text(item.label),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(user: user),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.user});

  final StaffUser user;

  @override
  Widget build(BuildContext context) {
    final scope = DashboardScope.of(context);
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return Container(
      // Grows with large text.
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: BinaaSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        border: Border(bottom: BorderSide(color: tokens.outline)),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Icon(Icons.apartment_outlined, color: tokens.primary),
            const SizedBox(width: BinaaSpacing.sm),
            Expanded(
              child: Text(
                user.centerName,
                key: const Key('centerName'),
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: BinaaFonts.semiBold,
                ),
              ),
            ),
            // Its natural width; shrinks before it pushes the center out.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 2 / 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (scope.config.demoMode) ...[
                    StatusChip(
                      l.dashDemoBadge,
                      tone: ChipTone.attention,
                      icon: Icons.science_outlined,
                    ),
                    const SizedBox(width: BinaaSpacing.md),
                  ],
                  const Flexible(child: LanguageSwitch()),
                  const SizedBox(width: BinaaSpacing.sm),
                  InitialsAvatar(user.displayName),
                  const SizedBox(width: BinaaSpacing.sm),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            key: const Key('userName'),
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tokens.ink,
                            ),
                          ),
                          Text(
                            [for (final r in user.roles) roleLabel(l, r)]
                                .join(' · '),
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: BinaaSpacing.sm),
                  IconButton(
                    key: const Key('signOut'),
                    tooltip: l.dashSignOut,
                    icon: const Icon(Icons.logout),
                    onPressed: () => scope.session.signOut(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Switches between Arabic (RTL) and English (LTR).
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = DashboardScope.of(context);
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Tooltip(
      message: l.dashSwitchLanguageTooltip,
      child: TextButton.icon(
        key: const Key('languageSwitch'),
        icon: const Icon(Icons.translate),
        label: Text(l.dashSwitchLanguage),
        onPressed: () => scope.locale.value = Locale(arabic ? 'en' : 'ar'),
      ),
    );
  }
}
