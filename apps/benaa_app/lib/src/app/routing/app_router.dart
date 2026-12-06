/// Routing with go_router (BK-037, D39; docs/12-architecture.md §6.3).
///
/// Route names are the screen IDs of docs/07-sitemap.md §2. Only screens
/// that exist are registered: A02 welcome, C01 child home, C02 skills
/// world. Child routes exist only while the Skill Building module flag is
/// on. Unknown locations show the calm error screen.
library;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/adult_gate_dialog.dart';
import '../../child/child_home_screen.dart';
import '../../child/child_nav_rail.dart';
import '../../child/child_shell.dart';
import '../../child/skills_world_screen.dart';
import '../../common/states/benaa_state_view.dart';
import '../../welcome/welcome_screen.dart';
import '../config/app_config.dart';
import '../logging/benaa_logger.dart';
import '../providers.dart';

/// A route of the app: sitemap screen ID (used as the go_router name) and
/// path.
enum AppRoute {
  /// A02 – Welcome (free orientation).
  welcome('A02', '/welcome'),

  /// C01 – Child home (landscape, D8).
  childHome('C01', '/child/:childRef/home'),

  /// C02 – Skills world (landscape, D8).
  skillsWorld('C02', '/child/:childRef/skills');

  const AppRoute(this.id, this.path);

  /// Screen ID of docs/07-sitemap.md (go_router route name).
  final String id;
  final String path;

  /// Location of this route for [childRef] (child routes).
  String location({String? childRef}) =>
      childRef == null ? path : path.replaceFirst(':childRef', childRef);

  static AppRoute? byId(String? id) {
    for (final route in values) {
      if (route.id == id) return route;
    }
    return null;
  }
}

/// Location shown at start-up. Overridden by tests.
final initialLocationProvider = Provider<String>(
  (ref) => AppRoute.welcome.path,
);

/// The app router (one per [ProviderScope]).
final routerProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter(
    config: ref.watch(appConfigProvider),
    logger: ref.watch(loggerProvider),
    initialLocation: ref.watch(initialLocationProvider),
    childRef: ref.watch(currentChildProvider).childRef,
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Child-mode width class (phones in landscape: short side < 600).
bool _compact(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide < BenaaBreakpoints.medium;

/// Builds the router for [config].
GoRouter createAppRouter({
  required AppConfig config,
  required BenaaLogger logger,
  required String initialLocation,
  required String childRef,
}) {
  final childMode = config.isEnabled(BenaaModule.skillBuilding);
  final router = GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      final path = state.uri.path;
      if (path == '/' || path.isEmpty) return AppRoute.welcome.path;
      return null;
    },
    errorBuilder: (context, state) => const RouteErrorScreen(),
    routes: [
      GoRoute(
        name: AppRoute.welcome.id,
        path: AppRoute.welcome.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: WelcomeScreen(
            onGetStarted: childMode
                ? () => context.goNamed(
                    AppRoute.childHome.id,
                    pathParameters: {'childRef': childRef},
                  )
                : null,
          ),
        ),
      ),
      if (childMode)
        ShellRoute(
          builder: (context, state, child) {
            final ref = state.pathParameters['childRef'] ?? childRef;
            return ChildShell(
              destination: state.topRoute?.name == AppRoute.skillsWorld.id
                  ? ChildDestination.skills
                  : ChildDestination.home,
              onNavigate: (destination) => context.goNamed(
                destination == ChildDestination.skills
                    ? AppRoute.skillsWorld.id
                    : AppRoute.childHome.id,
                pathParameters: {'childRef': ref},
              ),
              child: child,
            );
          },
          routes: [
            GoRoute(
              name: AppRoute.childHome.id,
              path: AppRoute.childHome.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: ChildHomeScreen(compact: _compact(context)),
              ),
            ),
            GoRoute(
              name: AppRoute.skillsWorld.id,
              path: AppRoute.skillsWorld.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: SkillsWorldScreen(
                  compact: _compact(context),
                  onSettings: () => showAdultGatePlaceholder(context),
                ),
              ),
            ),
          ],
        ),
    ],
  );
  // Navigation log: screen IDs only, never paths or parameters.
  String? last;
  void logRoute() {
    final match = router.routerDelegate.currentConfiguration;
    final id = match.isEmpty
        ? (match.isError ? 'error' : null)
        : router.state.topRoute?.name;
    if (id == last) return;
    logger.info('router', 'route_changed', {
      'routeId': id ?? 'unknown',
      'previousRouteId': last,
    });
    last = id;
  }

  router.routerDelegate.addListener(logRoute);
  return router;
}

/// Error screen for unknown locations: calm adult error state with a way
/// back to the first screen.
class RouteErrorScreen extends StatelessWidget {
  const RouteErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    return Scaffold(
      key: const Key('routeErrorScreen'),
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: BenaaStateView(
          state: BenaaScreenState.error,
          title: l10n.stateNotFoundTitle,
          actionLabel: l10n.backToStartAction,
          onAction: () => context.go(AppRoute.welcome.path),
        ),
      ),
    );
  }
}
