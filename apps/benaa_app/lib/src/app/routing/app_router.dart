/// Routing with go_router (BK-037, D39; docs/12-architecture.md §6.3).
///
/// Route names are the screen IDs of docs/07-sitemap.md §2. Only screens
/// that exist are registered: A01 splash (initial location, BK-102), A02
/// welcome, A04 picker (BK-103), A-GENDER boy / girl (BK-110), A-COMING (portrait coming-soon page of
/// the picker cards without screens yet), C01 child home, C02 skills
/// world, C02-WORLD one world with its assigned activities (BK-064), C05
/// the activity player (D71, first game), and C-COMING, the
/// one generic coming-soon page (BK-101) shown for
/// every child destination or tile not developed yet. Child routes exist
/// only while the Skill Building module flag is on. Unknown locations show
/// the calm error screen.
library;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/child_home_screen.dart';
import '../../child/child_nav_rail.dart';
import '../../child/child_shell.dart';
import '../../child/coming_soon_screen.dart';
import '../../child/skill_world.dart';
import '../../child/skills_world_screen.dart';
import '../../child/world_activities_screen.dart';
import '../../choice/child_choice_screen.dart';
import '../../play/activity_catalog.dart';
import '../../play/activity_player_screen.dart';
import '../../common/feedback.dart';
import '../../common/states/benaa_state_view.dart';
import '../../picker/picker_screen.dart';
import '../../picker/portrait_coming_soon_screen.dart';
import '../../rotate/rotate_phone_screen.dart';
import '../../splash/splash_screen.dart';
import '../../welcome/welcome_screen.dart';
import '../config/app_config.dart';
import '../logging/benaa_logger.dart';
import '../providers.dart';

/// A route of the app: sitemap screen ID (used as the go_router name) and
/// path.
enum AppRoute {
  /// A01 – Splash (BK-102): first screen, portrait on phones (D53); opens
  /// A02 when the loading bar is full.
  splash('A01', '/splash'),

  /// A02 – Welcome (portrait on phones, D53); "start now" opens A04.
  welcome('A02', '/welcome'),

  /// A04 – Picker (BK-103): Skill Building, Parent, Specialist cards;
  /// portrait on phones (D53).
  picker('A04', '/picker'),

  /// A-COMING – portrait coming-soon page for the picker cards whose area
  /// does not exist yet (parent, specialist). Query parameter
  /// [pickerAreaParameter]: the card that opened it.
  pickerComingSoon('A-COMING', '/coming-soon'),

  /// A-GENDER – "Who's playing today?" (BK-110, D66 C, D70): boy or
  /// girl, each time Skill Building is opened from the picker.
  childChoice('A-GENDER', '/choose'),

  /// A-ROTATE – "turn your phone" (BK-109): between the choice A-GENDER
  /// and Skill Building when the screen is in portrait (D8, D53).
  rotatePhone('A-ROTATE', '/rotate'),

  /// C01 – Child home (landscape, D8).
  childHome('C01', '/child/:childRef/home'),

  /// C02 – Skills world (landscape, D8).
  skillsWorld('C02', '/child/:childRef/skills'),

  /// C02-WORLD – one skill world opened from C02 (BK-064): the child's
  /// assigned activities of its domain. Path parameter `world`: the
  /// [SkillWorld] name. No sitemap ID of its own yet (docs/07 C02 "world
  /// detail").
  skillWorld('C02-WORLD', '/child/:childRef/skills/:world'),

  /// C05 – Activity player (D71: the first game), with C06 completed at
  /// its end. Full screen, outside the child shell (references C05_01,
  /// C06_01); landscape (D8).
  activityPlayer('C05', '/child/:childRef/play/:activityId'),

  /// C-COMING – generic coming-soon page inside the child shell (BK-101).
  /// Query parameter [comingSoonFromParameter]: the rail item to highlight.
  comingSoon('C-COMING', '/child/:childRef/coming-soon');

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

/// Query parameter of [AppRoute.pickerComingSoon]: name of the
/// [PickerArea] whose card opened the page.
const String pickerAreaParameter = 'area';

/// Query parameter of [AppRoute.comingSoon]: name of the
/// [ChildDestination] highlighted in the rail.
const String comingSoonFromParameter = 'from';

/// Query parameter of [AppRoute.activityPlayer] (BK-064): name of the
/// [SkillWorld] the activity was opened from; leaving the player goes back
/// to that world instead of the child home.
const String playerWorldParameter = 'world';

/// The [SkillWorld] named [name], or null.
SkillWorld? _worldNamed(String? name) {
  for (final w in SkillWorld.values) {
    if (w.name == name) return w;
  }
  return null;
}

/// Rail item highlighted for the child route of [state].
ChildDestination _railDestination(GoRouterState state) {
  final name = state.topRoute?.name;
  if (name == AppRoute.skillsWorld.id || name == AppRoute.skillWorld.id) {
    return ChildDestination.skills;
  }
  if (name == AppRoute.comingSoon.id) {
    final from = state.uri.queryParameters[comingSoonFromParameter];
    for (final d in ChildDestination.values) {
      if (d.name == from) return d;
    }
  }
  return ChildDestination.home;
}

/// Location shown at start-up: the splash (BK-102). Overridden by tests.
final initialLocationProvider = Provider<String>((ref) => AppRoute.splash.path);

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
        name: AppRoute.splash.id,
        path: AppRoute.splash.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: SplashScreen(
            // No session logic yet: always the welcome screen (docs/07).
            onFinished: () => context.goNamed(AppRoute.welcome.id),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.welcome.id,
        path: AppRoute.welcome.path,
        pageBuilder: (context, state) => _entryPage(
          state,
          WelcomeScreen(
            onGetStarted: () => context.goNamed(AppRoute.picker.id),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.picker.id,
        path: AppRoute.picker.path,
        pageBuilder: (context, state) => _entryPage(
          state,
          PickerScreen(
            onBack: () => context.goNamed(AppRoute.welcome.id),
            onSelected: (area) => switch (area) {
              // First boy or girl (BK-110), then Skill Building.
              PickerArea.skillBuilding =>
                !childMode
                    ? showComingSoon(context)
                    : context.goNamed(AppRoute.childChoice.id),
              PickerArea.parent || PickerArea.specialist => context.goNamed(
                AppRoute.pickerComingSoon.id,
                queryParameters: {pickerAreaParameter: area.name},
              ),
            },
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.pickerComingSoon.id,
        path: AppRoute.pickerComingSoon.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: PortraitComingSoonScreen(
            onBack: () => context.goNamed(AppRoute.picker.id),
          ),
        ),
      ),
      if (childMode)
        GoRoute(
          name: AppRoute.childChoice.id,
          path: AppRoute.childChoice.path,
          pageBuilder: (context, state) => _entryPage(
            state,
            ChildChoiceScreen(
              onBack: () => context.goNamed(AppRoute.picker.id),
              // Child mode is landscape (D8, D53): a screen in portrait
              // first asks to turn the phone (BK-109); tablets already in
              // landscape go straight in.
              onChosen: (_) =>
                  MediaQuery.orientationOf(context) == Orientation.landscape
                  ? context.goNamed(
                      AppRoute.childHome.id,
                      pathParameters: {'childRef': childRef},
                    )
                  : context.goNamed(AppRoute.rotatePhone.id),
            ),
          ),
        ),
      if (childMode)
        GoRoute(
          name: AppRoute.rotatePhone.id,
          path: AppRoute.rotatePhone.path,
          pageBuilder: (context, state) => _entryPage(
            state,
            RotatePhoneScreen(
              onBack: () => context.goNamed(AppRoute.childChoice.id),
              onDone: () => context.goNamed(
                AppRoute.childHome.id,
                pathParameters: {'childRef': childRef},
              ),
            ),
          ),
        ),
      if (childMode)
        GoRoute(
          name: AppRoute.activityPlayer.id,
          path: AppRoute.activityPlayer.path,
          pageBuilder: (context, state) {
            final ref = state.pathParameters['childRef'] ?? childRef;
            final activityId = state.pathParameters['activityId']!;
            // Opened from a skill world (BK-064): leaving goes back there.
            final world = _worldNamed(
              state.uri.queryParameters[playerWorldParameter],
            );
            return NoTransitionPage<void>(
              key: state.pageKey,
              child: ActivityPlayerScreen(
                activityId: activityId,
                onExit: () => world == null
                    ? context.goNamed(
                        AppRoute.childHome.id,
                        pathParameters: {'childRef': ref},
                      )
                    : context.goNamed(
                        AppRoute.skillWorld.id,
                        pathParameters: {'childRef': ref, 'world': world.name},
                      ),
                onNewActivity: () => context.goNamed(
                  AppRoute.activityPlayer.id,
                  pathParameters: {
                    'childRef': ref,
                    'activityId': nextDemoActivity(activityId),
                  },
                  queryParameters: {
                    if (world != null) playerWorldParameter: world.name,
                  },
                ),
              ),
            );
          },
        ),
      if (childMode)
        ShellRoute(
          builder: (context, state, child) {
            final ref = state.pathParameters['childRef'] ?? childRef;
            final top = state.topRoute?.name;
            return ChildShell(
              destination: _railDestination(state),
              scene: top == AppRoute.skillsWorld.id
                  ? ChildScene.skills
                  : top == AppRoute.skillWorld.id
                  ? ChildScene.skillWorld
                  : top == AppRoute.comingSoon.id
                  ? ChildScene.comingSoon
                  : ChildScene.home,
              onNavigate: (destination) => context.goNamed(
                destination == ChildDestination.skills
                    ? AppRoute.skillsWorld.id
                    : AppRoute.childHome.id,
                pathParameters: {'childRef': ref},
              ),
              onComingSoon: (highlight) => context.goNamed(
                AppRoute.comingSoon.id,
                pathParameters: {'childRef': ref},
                queryParameters: {comingSoonFromParameter: highlight.name},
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
                child: ChildHomeScreen(
                  compact: _compact(context),
                  onStartTraining: () => context.goNamed(
                    AppRoute.activityPlayer.id,
                    pathParameters: {
                      'childRef': state.pathParameters['childRef'] ?? childRef,
                      'activityId': demoActivityIds.first,
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              name: AppRoute.skillsWorld.id,
              path: AppRoute.skillsWorld.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: SkillsWorldScreen(
                  compact: _compact(context),
                  onOpenWorld: (world) => context.goNamed(
                    AppRoute.skillWorld.id,
                    pathParameters: {
                      'childRef': state.pathParameters['childRef'] ?? childRef,
                      'world': world.name,
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              name: AppRoute.skillWorld.id,
              path: AppRoute.skillWorld.path,
              // An unknown world name goes back to the skills world.
              redirect: (context, state) =>
                  _worldNamed(state.pathParameters['world']) == null
                  ? AppRoute.skillsWorld.location(
                      childRef: state.pathParameters['childRef'] ?? childRef,
                    )
                  : null,
              pageBuilder: (context, state) {
                final ref = state.pathParameters['childRef'] ?? childRef;
                final world = _worldNamed(state.pathParameters['world'])!;
                return NoTransitionPage<void>(
                  key: state.pageKey,
                  child: WorldActivitiesScreen(
                    world: world,
                    compact: _compact(context),
                    onBack: () => context.goNamed(
                      AppRoute.skillsWorld.id,
                      pathParameters: {'childRef': ref},
                    ),
                    onPlay: (activityId) => context.goNamed(
                      AppRoute.activityPlayer.id,
                      pathParameters: {
                        'childRef': ref,
                        'activityId': activityId,
                      },
                      queryParameters: {playerWorldParameter: world.name},
                    ),
                  ),
                );
              },
            ),
            GoRoute(
              name: AppRoute.comingSoon.id,
              path: AppRoute.comingSoon.path,
              pageBuilder: (context, state) {
                final ref = state.pathParameters['childRef'] ?? childRef;
                return NoTransitionPage<void>(
                  key: state.pageKey,
                  child: ComingSoonScreen(
                    compact: _compact(context),
                    onBackHome: () => context.goNamed(
                      AppRoute.childHome.id,
                      pathParameters: {'childRef': ref},
                    ),
                    onExplore: () => context.goNamed(
                      AppRoute.skillsWorld.id,
                      pathParameters: {'childRef': ref},
                    ),
                  ),
                );
              },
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

/// How long the welcome and the picker take to cross-fade.
const Duration entryFadeDuration = Duration(milliseconds: 300);

/// Welcome ⇄ picker: a short cross-fade. Logo and background are the same
/// on both, so only the content seems to change (user 2026-12-08); the
/// cards of the picker then come in one after the other.
Page<void> _entryPage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: entryFadeDuration,
      reverseTransitionDuration: entryFadeDuration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
    );
