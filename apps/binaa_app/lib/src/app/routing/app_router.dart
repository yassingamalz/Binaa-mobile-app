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

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/adult_gate_dialog.dart';
import '../../child/child_home_screen.dart';
import '../../child/child_nav_rail.dart';
import '../../child/child_shell.dart';
import '../../child/coming_soon_screen.dart';
import '../../child/skill_world.dart';
import '../../child/skills_world_screen.dart';
import '../../child/world_activities.dart'
    show
        nextDemoActivityProvider,
        nextInTopicProvider,
        nextInWorldProvider,
        playedTodayProvider;
import '../../child/world_activities_screen.dart';
import '../../child/world_topics.dart';
import '../../choice/child_choice_screen.dart';
import '../../choice/child_gender.dart';
import '../../common/feedback.dart';
import '../../common/states/binaa_state_view.dart';
import '../../features/auth/account_screens.dart';
import '../../features/auth/auth_models.dart';
import '../../features/auth/session.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/child/activity_details_screen.dart';
import '../../features/child/child_comfort.dart';
import '../../features/child/child_data.dart';
import '../../features/child/known_child_gender.dart';
import '../../features/child/progress_screen.dart';
import '../../features/child/rewards_screens.dart';
import '../../features/child/sticker_garden_screen.dart';
import '../../features/child/today_activities_screen.dart';
import '../../features/communication/comm_announcements_screen.dart';
import '../../features/communication/comm_appointments_screen.dart';
import '../../features/communication/comm_documents_screen.dart';
import '../../features/communication/comm_form_screen.dart';
import '../../features/communication/comm_home_screen.dart';
import '../../features/communication/comm_messages_screen.dart';
import '../../features/notifications/notification_models.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/parent/parent_activities_screen.dart';
import '../../features/parent/parent_export_screen.dart';
import '../../features/parent/parent_games.dart';
import '../../features/parent/parent_home_screen.dart';
import '../../features/parent/parent_ideas.dart';
import '../../features/parent/parent_models.dart';
import '../../features/parent/parent_progress_screens.dart';
import '../../features/parent/parent_providers.dart' show parentChildProvider;
import '../../features/settings/settings_screen.dart';
import '../../features/specialist/specialist_screen.dart';
import '../../picker/picker_screen.dart';
import '../../picker/portrait_coming_soon_screen.dart';
import '../../play/activity_catalog.dart' show activityProvider;
import '../../play/activity_player_screen.dart';
import '../../rotate/rotate_phone_screen.dart';
import '../../splash/splash_screen.dart';
import '../../welcome/welcome_screen.dart';
import '../config/app_config.dart';
import '../logging/binaa_logger.dart';
import '../providers.dart';

/// A route of the app: sitemap screen ID (used as the go_router name) and
/// path.
enum AppRoute {
  /// A01 – Splash (BK-102): first screen, portrait on phones (D53); opens
  /// A02 when the loading bar is full.
  splash('A01', '/splash'),

  /// A02 – Welcome (portrait on phones, D53); "start now" opens A04.
  welcome('A02', '/welcome'),

  /// A03 – Sign in (BK-040): e-mail and password, password recovery,
  /// invitation (query parameters of [InvitationLink.fromQuery]). Only in
  /// builds with accounts.
  signIn('A03', '/sign-in'),

  /// A04 – Picker (BK-103): Skill Building, Parent, Specialist cards;
  /// portrait on phones (D53). With accounts: only the cards of the
  /// account's roles (D22, BK-040).
  picker('A04', '/picker'),

  /// A04 children of a guardian (BK-040, D22): the linked children; one
  /// without consent opens A05.
  guardianChildren('A04-CHILD', '/children'),

  /// A04 for an admin-only account: "use the web dashboard" (FR-ID-05);
  /// with other roles too, opened from the Admin card of the picker.
  adminOnly('A04-ADMIN', '/dashboard-only'),

  /// A05 – Consent (BK-041). Query parameter [consentChildParameter]: one
  /// child; [fromParameter] `children` returns to the children list.
  consent('A05', '/consent'),

  /// A06 – Settings (BK-044). Query parameter [fromParameter]: `child`
  /// (behind the adult gate, back to C01), `specialist` or none.
  settings('A06', '/settings'),

  /// S01 – Specialist unlock and child switcher (BK-043).
  specialist('S01', '/specialist'),

  /// P01 – Parent home (BK-075): child switcher, week summary, sync status.
  /// Portrait on phones, both orientations on tablets (D8, D53).
  parentHome('P01', '/parent'),

  /// P02 – Home activities and weekly plan (BK-076).
  parentActivities('P02', '/parent/activities'),

  /// P03 – Progress (BK-077, D26).
  parentProgress('P03', '/parent/progress'),

  /// P04 – Recommendations and notes (BK-077, D26).
  parentNotes('P04', '/parent/notes'),

  /// P07 – Ideas to play together, away from the screen (BK-128).
  parentIdeas('P07', '/parent/ideas'),

  /// P08 – What each game is for (BK-136), from P02 and P07. `from=ideas`
  /// leads back to P07.
  parentGames('P08', '/parent/games'),

  /// P03 summary to keep or share (BK-088, FR-RP-03).
  parentExport('P03-EXPORT', '/parent/progress/export'),

  /// A08 – Guardian notifications and their settings (BK-087).
  parentNotifications('A08', '/parent/notifications'),

  /// P06 – Communication with the center (BK-030, D81): hub with four
  /// tiles, and its pages.
  parentCommunication('P06', '/parent/communication'),
  commAnnouncements('P06-NEWS', '/parent/communication/news'),
  commMessages('P06-MESSAGES', '/parent/communication/messages'),
  commAppointments('P06-APPOINTMENTS', '/parent/communication/appointments'),
  commDocuments('P06-DOCUMENTS', '/parent/communication/documents'),

  /// One form. Path parameter `formId`.
  commForm('P06-FORM', '/parent/communication/forms/:formId'),

  /// P05 – Comfort settings of the selected child (BK-066, FR-PA-06).
  parentChildComfort('P05', '/parent/child-settings'),

  /// A-COMING – portrait coming-soon page for the picker cards whose area
  /// does not exist yet (specialist in the demo build). Query parameter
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

  /// C03 – Today's activities (BK-063): the plan items due today.
  todayActivities('C03', '/child/:childRef/today'),

  /// C04 – Activity details (BK-065), full screen before C05. Query
  /// parameter [assignmentParameter]: the assignment of today's list.
  activityDetails('C04', '/child/:childRef/details/:activityId'),

  /// C07 – Achievements (BK-067).
  achievements('C07', '/child/:childRef/achievements'),

  /// C08 – Rewards and avatar (BK-067, D24).
  rewards('C08', '/child/:childRef/rewards'),

  /// C-GARDEN – The child's sticker garden (BK-133, D24), opened from C08
  /// and from the end screen of a game.
  stickers('C-GARDEN', '/child/:childRef/stickers'),

  /// C09 – My progress (BK-067, D23).
  progress('C09', '/child/:childRef/progress'),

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

/// Query parameter of [AppRoute.settings] and [AppRoute.consent]: where
/// the screen was opened from.
const String fromParameter = 'from';

/// Query parameter of [AppRoute.consent]: the child to ask for.
const String consentChildParameter = 'child';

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

/// Query parameter of [AppRoute.skillWorld] and [AppRoute.activityPlayer]
/// (BK-143): name of the [WorldTopic] the child opened in a world with many
/// games. Leaving the player goes back to that topic.
const String topicParameter = 'topic';

/// Query parameter of [AppRoute.activityDetails] and
/// [AppRoute.activityPlayer] (BK-063): the plan assignment played.
const String assignmentParameter = 'assignment';

/// Query parameter of [AppRoute.childChoice] and [AppRoute.rotatePhone]
/// (BK-147): the game to open instead of the child home, chosen by the
/// parent on P01, with its [assignmentParameter].
const String playParameter = 'play';

/// Query parameter of [AppRoute.rotatePhone]: `1` when the app knew boy or
/// girl and did not ask, so "back" does not lead to the question (BK-147).
const String choiceSkippedParameter = 'known';

/// Query parameter of [AppRoute.activityPlayer]: `today` when opened from
/// today's list C03 (leaving goes back there).
const String playerFromParameter = 'from';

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
  if (name == AppRoute.achievements.id) return ChildDestination.achievements;
  if (name == AppRoute.rewards.id || name == AppRoute.stickers.id) {
    return ChildDestination.rewards;
  }
  if (name == AppRoute.progress.id) return ChildDestination.progress;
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
  // Session changes re-run the guards (BK-040) without a new router.
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = createAppRouter(
    config: ref.watch(appConfigProvider),
    logger: ref.watch(loggerProvider),
    initialLocation: ref.watch(initialLocationProvider),
    childRef: () => ref.read(currentChildProvider).childRef,
    session: () => ref.read(sessionProvider),
    refresh: refresh,
  );
  ref.onDispose(router.dispose);
  ref.onDispose(refresh.dispose);
  return router;
});

/// Where a signed-in [account] starts (BK-040; FR-ID-04, FR-ID-05,
/// docs/07 §3): admin only → the dashboard message; a guardian with
/// children without consent → A05 (first sign-in); a specialist without
/// another role → S01; otherwise (several roles, admin included) the
/// picker A04.
String homeLocationFor(AuthAccount account) {
  if (account.isAdminOnly) return AppRoute.adminOnly.path;
  if (account.has(AdultRole.guardian) &&
      account.childrenWithoutConsent.isNotEmpty) {
    return AppRoute.consent.path;
  }
  if (account.has(AdultRole.specialist) && account.roles.length == 1) {
    return AppRoute.specialist.path;
  }
  return AppRoute.picker.path;
}

/// The picker cards of [account] (D22): Skill Building and Parent for a
/// guardian, Specialist for a specialist, Admin (only "use the web
/// dashboard") for an admin.
List<PickerEntry> pickerEntriesFor(AuthAccount account) => [
  for (final entry in [...PickerEntry.all, PickerEntry.admin])
    if (switch (entry.area) {
      PickerArea.skillBuilding ||
      PickerArea.parent => account.has(AdultRole.guardian),
      PickerArea.specialist => account.has(AdultRole.specialist),
      PickerArea.admin => account.has(AdultRole.admin),
    })
      entry,
];

/// Where a `binaa://` link leads. An invitation opens A03 only when nobody
/// is signed in on this device: a link must not replace a session whose
/// child data is still here (sign out first, BK-044) and must not lead out
/// of child mode (FR-ID-07).
Future<String> _appLinkLocation(
  Uri uri, {
  required bool accounts,
  required SessionState Function() session,
  required SessionController Function() controller,
}) async {
  if (!accounts) return AppRoute.welcome.path;
  final active = session().activeChild;
  if (active != null) {
    return AppRoute.childHome.location(childRef: active.childRef);
  }
  // A link can start the app: the splash did not restore the session yet.
  final account = session().account ?? await controller().restore();
  if (account != null) return homeLocationFor(account);
  final invitation = InvitationLink.fromAppLink(uri);
  if (invitation == null) return AppRoute.welcome.path;
  return Uri(
    path: AppRoute.signIn.path,
    queryParameters: invitation.toQuery(),
  ).toString();
}

final RegExp _childPath = RegExp(r'^/child/([^/]+)');

/// Child-mode width class (phones in landscape: short side < 600).
bool _compact(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide < BinaaBreakpoints.medium;

/// Builds the router for [config].
GoRouter createAppRouter({
  required AppConfig config,
  required BinaaLogger logger,
  required String initialLocation,
  required String Function() childRef,
  SessionState Function()? session,
  Listenable? refresh,
}) {
  final childMode = config.isEnabled(BinaaModule.skillBuilding);
  final accounts = config.authMode.requiresSignIn;
  SessionState current() => session?.call() ?? const SessionState();
  const public = {'/splash', '/welcome', '/sign-in'};

  SessionController controller(BuildContext context) =>
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(sessionProvider.notifier);

  // Leaves child mode after the adult gate (BK-042): a specialist goes
  // back to the child switcher S01, a guardian (or the demo) to A04.
  void leaveChildMode(BuildContext context) {
    final router = GoRouter.of(context);
    final owner = current().owner;
    if (accounts) controller(context).endChildMode();
    router.goNamed(
      owner == ChildModeOwner.specialist
          ? AppRoute.specialist.id
          : AppRoute.picker.id,
    );
  }

  // Into child mode after boy or girl is known: the game the parent chose
  // (BK-147), or C01.
  void openChildMode(GoRouter router, Map<String, String> query) {
    final game = query[playParameter];
    if (game == null) {
      return router.goNamed(
        AppRoute.childHome.id,
        pathParameters: {'childRef': childRef()},
      );
    }
    router.goNamed(
      AppRoute.activityPlayer.id,
      pathParameters: {'childRef': childRef(), 'activityId': game},
      queryParameters: {
        playerFromParameter: 'today',
        assignmentParameter: ?query[assignmentParameter],
      },
    );
  }

  // Child mode is landscape (D8, D53): a screen in portrait first asks to
  // turn the phone (BK-109); tablets already in landscape go straight in.
  void turnAndOpen(
    GoRouter router,
    Orientation orientation,
    Map<String, String> query,
  ) => orientation == Orientation.landscape
      ? openChildMode(router, query)
      : router.goNamed(AppRoute.rotatePhone.id, queryParameters: query);

  void leaveChoice(BuildContext context, Map<String, String> query) =>
      context.goNamed(
        query[fromParameter] == 'parent'
            ? AppRoute.parentHome.id
            : current().owner == ChildModeOwner.specialist
            ? AppRoute.specialist.id
            : accounts
            ? AppRoute.guardianChildren.id
            : AppRoute.picker.id,
      );

  // "Start child mode" for the child the guardian chose (FR-PA-02): to C01
  // or straight to [play]. Boy or girl is asked only while the app does not
  // know it for this child (D66).
  Future<void> startChildMode(
    BuildContext context,
    LinkedChild child, {
    HomeAssignment? play,
    String from = 'parent',
  }) async {
    if (!childMode) return showComingSoon(context);
    final router = GoRouter.of(context);
    final orientation = MediaQuery.orientationOf(context);
    final container = ProviderScope.containerOf(context, listen: false);
    if (accounts) {
      final ok = await controller(context)
          .startChildMode(child, ChildModeOwner.guardian);
      if (!ok) return;
    } else {
      container.read(demoParentChildProvider.notifier).open(child);
    }
    // A game this version cannot open: the child home instead.
    var game = play?.activityId;
    if (game != null) {
      try {
        await container.read(activityProvider(game).future);
      } on Object {
        game = null;
      }
    }
    final query = {
      fromParameter: from,
      playParameter: ?game,
      // Results carry only real assignment ids; the fictional ones are not.
      if (game != null && isUuid(play!.id)) assignmentParameter: play.id,
    };
    ChildGender? known;
    try {
      known = await container.read(
        childGenderOfProvider(child.childRef).future,
      );
    } on Object {
      known = null;
    }
    if (known == null) {
      return router.goNamed(AppRoute.childChoice.id, queryParameters: query);
    }
    container.read(childGenderProvider.notifier).choose(known);
    turnAndOpen(router, orientation, {...query, choiceSkippedParameter: '1'});
  }

  var gateOpen = false;
  Future<void> gate(BuildContext context, ChildGateTarget target) async {
    if (gateOpen) return;
    gateOpen = true;
    final router = GoRouter.of(context);
    final passed = await showAdultGate(context);
    gateOpen = false;
    if (!context.mounted) return;
    if (!passed) {
      // Failed or cancelled: back to C01 (FR-ID-07).
      router.goNamed(
        AppRoute.childHome.id,
        pathParameters: {'childRef': childRef()},
      );
    } else if (target == ChildGateTarget.settings) {
      router.goNamed(
        AppRoute.settings.id,
        queryParameters: {fromParameter: 'child'},
      );
    } else {
      leaveChildMode(context);
    }
  }

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refresh,
    redirect: (context, state) {
      // binaa://… links of the platform (FR-ID-01), before any other rule.
      if (InvitationLink.isAppLink(state.uri)) {
        return _appLinkLocation(
          state.uri,
          accounts: accounts,
          session: current,
          controller: () => controller(context),
        );
      }
      final path = state.uri.path;
      if (path == '/' || path.isEmpty) return AppRoute.welcome.path;
      if (!accounts || public.contains(path)) return null;
      // Role guard (D22, FR-ID-05, FR-ID-06). UX only: RLS enforces.
      final s = current();
      final account = s.account;
      if (account == null) return AppRoute.signIn.path;
      if (account.isAdminOnly) {
        return path == AppRoute.adminOnly.path ? null : AppRoute.adminOnly.path;
      }
      if (path == AppRoute.adminOnly.path) {
        return account.has(AdultRole.admin) ? null : homeLocationFor(account);
      }
      final child = _childPath.firstMatch(path)?.group(1);
      final active = s.activeChild;
      if (child != null ||
          path == AppRoute.childChoice.path ||
          path == AppRoute.rotatePhone.path) {
        if (active == null) return homeLocationFor(account);
        if (child != null && child != active.childRef) {
          return AppRoute.childHome.location(childRef: active.childRef);
        }
      }
      if (path == AppRoute.specialist.path &&
          !account.has(AdultRole.specialist)) {
        return AppRoute.picker.path;
      }
      if ((path == AppRoute.consent.path ||
              path == AppRoute.guardianChildren.path ||
              path.startsWith(AppRoute.parentHome.path)) &&
          !account.has(AdultRole.guardian)) {
        return AppRoute.picker.path;
      }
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
            // Demo build: always the welcome screen. With accounts a
            // stored session goes on to the account's start (FR-ID-11).
            onFinished: () async {
              if (!accounts) return context.goNamed(AppRoute.welcome.id);
              final router = GoRouter.of(context);
              final account = await controller(context).restore();
              router.go(
                account == null
                    ? AppRoute.welcome.path
                    : homeLocationFor(account),
              );
            },
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.welcome.id,
        path: AppRoute.welcome.path,
        pageBuilder: (context, state) => _entryPage(
          state,
          WelcomeScreen(
            onGetStarted: () {
              final account = current().account;
              if (!accounts) return context.goNamed(AppRoute.picker.id);
              context.go(
                account == null
                    ? AppRoute.signIn.path
                    : homeLocationFor(account),
              );
            },
            onSignIn: accounts
                ? () => context.goNamed(AppRoute.signIn.id)
                : null,
          ),
        ),
      ),
      if (accounts)
        GoRoute(
          name: AppRoute.signIn.id,
          path: AppRoute.signIn.path,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: SignInScreen(
              invitation: InvitationLink.fromQuery(state.uri.queryParameters),
              onBack: () => context.goNamed(AppRoute.welcome.id),
              onSignedIn: (account) => context.go(homeLocationFor(account)),
            ),
          ),
        ),
      if (accounts)
        GoRoute(
          name: AppRoute.adminOnly.id,
          path: AppRoute.adminOnly.path,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: current().account?.isAdminOnly ?? true
                ? Consumer(
                    builder: (context, ref, _) => AdminOnlyScreen(
                      onSignOut: () => signOutWithPurge(
                        context,
                        ref,
                        () => context.goNamed(AppRoute.welcome.id),
                      ),
                    ),
                  )
                : AdminOnlyScreen.fromPicker(
                    onBack: () => context.goNamed(AppRoute.picker.id),
                  ),
          ),
        ),
      if (accounts)
        GoRoute(
          name: AppRoute.guardianChildren.id,
          path: AppRoute.guardianChildren.path,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: GuardianChildrenScreen(
              onBack: () => context.goNamed(AppRoute.picker.id),
              onPlay: (child) =>
                  startChildMode(context, child, from: 'children'),
              onConsent: (child) => context.goNamed(
                AppRoute.consent.id,
                queryParameters: {
                  consentChildParameter: child.childRef,
                  fromParameter: 'children',
                },
              ),
            ),
          ),
        ),
      if (accounts)
        GoRoute(
          name: AppRoute.consent.id,
          path: AppRoute.consent.path,
          pageBuilder: (context, state) {
            final query = state.uri.queryParameters;
            return NoTransitionPage<void>(
              key: state.pageKey,
              child: ConsentScreen(
                childRef: query[consentChildParameter],
                onDone: () => switch (query[fromParameter]) {
                  'children' => context.goNamed(AppRoute.guardianChildren.id),
                  'parent' => context.goNamed(AppRoute.parentHome.id),
                  _ => context.goNamed(AppRoute.picker.id),
                },
              ),
            );
          },
        ),
      if (accounts)
        GoRoute(
          name: AppRoute.specialist.id,
          path: AppRoute.specialist.path,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: SpecialistScreen(
              onBack: () => context.goNamed(AppRoute.picker.id),
              onChildChosen: (_) => context.goNamed(AppRoute.childChoice.id),
              onSettings: () => context.goNamed(
                AppRoute.settings.id,
                queryParameters: {fromParameter: 'specialist'},
              ),
            ),
          ),
        ),
      GoRoute(
        name: AppRoute.settings.id,
        path: AppRoute.settings.path,
        pageBuilder: (context, state) {
          final from = state.uri.queryParameters[fromParameter];
          final fromChild = from == 'child';
          return NoTransitionPage<void>(
            key: state.pageKey,
            child: SettingsScreen(
              fromChildMode: fromChild,
              onBack: () => fromChild
                  ? context.goNamed(
                      AppRoute.childHome.id,
                      pathParameters: {'childRef': childRef()},
                    )
                  : context.goNamed(switch (from) {
                      'specialist' => AppRoute.specialist.id,
                      'parent' => AppRoute.parentHome.id,
                      _ => AppRoute.picker.id,
                    }),
              onLeaveChildMode: fromChild
                  ? () => leaveChildMode(context)
                  : null,
              onSignedOut: () => context.goNamed(AppRoute.welcome.id),
            ),
          );
        },
      ),
      GoRoute(
        name: AppRoute.picker.id,
        path: AppRoute.picker.path,
        pageBuilder: (context, state) => _entryPage(
          state,
          PickerScreen(
            entries: switch (current().account) {
              final account? when accounts => pickerEntriesFor(account),
              _ => PickerEntry.all,
            },
            onBack: () => context.goNamed(AppRoute.welcome.id),
            onSelected: (area) {
              // The demo child of the picker, not the one of the parent area.
              ProviderScope.containerOf(
                context,
                listen: false,
              ).read(demoParentChildProvider.notifier).open(null);
              return switch (area) {
                // First boy or girl (BK-110), then Skill Building. With
                // accounts: first which linked child (D22, BK-040).
                PickerArea.skillBuilding =>
                  !childMode
                      ? showComingSoon(context)
                      : accounts
                      ? context.goNamed(AppRoute.guardianChildren.id)
                      : context.goNamed(AppRoute.childChoice.id),
                PickerArea.specialist when accounts => context.goNamed(
                  AppRoute.specialist.id,
                ),
                PickerArea.parent => context.goNamed(AppRoute.parentHome.id),
                // Only an explanation: administration is in the dashboard.
                PickerArea.admin => context.goNamed(AppRoute.adminOnly.id),
                PickerArea.specialist => context.goNamed(
                  AppRoute.pickerComingSoon.id,
                  queryParameters: {pickerAreaParameter: area.name},
                ),
              };
            },
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentHome.id,
        path: AppRoute.parentHome.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentHomeScreen(
            onBack: () => context.goNamed(AppRoute.picker.id),
            onStartChildMode: (child) => startChildMode(context, child),
            onPlay: (child, assignment) =>
                startChildMode(context, child, play: assignment),
            onOpenActivities: () =>
                context.goNamed(AppRoute.parentActivities.id),
            onOpenProgress: () => context.goNamed(AppRoute.parentProgress.id),
            onOpenNotes: () => context.goNamed(AppRoute.parentNotes.id),
            onOpenIdeas: () => context.goNamed(AppRoute.parentIdeas.id),
            onOpenCommunication: () =>
                context.goNamed(AppRoute.parentCommunication.id),
            onOpenNotifications: () =>
                context.goNamed(AppRoute.parentNotifications.id),
            onOpenChildComfort: () =>
                context.goNamed(AppRoute.parentChildComfort.id),
            onOpenSettings: () => context.goNamed(
              AppRoute.settings.id,
              queryParameters: {fromParameter: 'parent'},
            ),
            onConsent: (child) => context.goNamed(
              AppRoute.consent.id,
              queryParameters: {
                consentChildParameter: child.childRef,
                fromParameter: 'parent',
              },
            ),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentActivities.id,
        path: AppRoute.parentActivities.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentActivitiesScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
            onOpenGames: () => context.goNamed(AppRoute.parentGames.id),
            onStartChildMode: (child) => startChildMode(context, child),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentProgress.id,
        path: AppRoute.parentProgress.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentProgressScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
            onExport: () => context.goNamed(AppRoute.parentExport.id),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentExport.id,
        path: AppRoute.parentExport.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentExportScreen(
            onBack: () => context.goNamed(AppRoute.parentProgress.id),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentNotifications.id,
        path: AppRoute.parentNotifications.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: NotificationsScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
            onOpen: (kind) => context.goNamed(switch (kind) {
              NotificationKind.homeActivity ||
              NotificationKind.planChanged => AppRoute.parentActivities.id,
              NotificationKind.progressShared => AppRoute.parentProgress.id,
              NotificationKind.noteShared => AppRoute.parentNotes.id,
              NotificationKind.announcement => AppRoute.commAnnouncements.id,
              NotificationKind.message => AppRoute.commMessages.id,
              NotificationKind.appointment => AppRoute.commAppointments.id,
              NotificationKind.document => AppRoute.commDocuments.id,
            }),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentNotes.id,
        path: AppRoute.parentNotes.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentNotesScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentIdeas.id,
        path: AppRoute.parentIdeas.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentIdeasScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
            onOpenGames: () => context.goNamed(
              AppRoute.parentGames.id,
              queryParameters: {fromParameter: 'ideas'},
            ),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentGames.id,
        path: AppRoute.parentGames.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: ParentGamesScreen(
            onBack: () => context.goNamed(
              state.uri.queryParameters[fromParameter] == 'ideas'
                  ? AppRoute.parentIdeas.id
                  : AppRoute.parentActivities.id,
            ),
          ),
        ),
      ),
      GoRoute(
        name: AppRoute.parentCommunication.id,
        path: AppRoute.parentCommunication.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: CommHomeScreen(
            onBack: () => context.goNamed(AppRoute.parentHome.id),
            onOpenAnnouncements: () =>
                context.goNamed(AppRoute.commAnnouncements.id),
            onOpenMessages: () => context.goNamed(AppRoute.commMessages.id),
            onOpenAppointments: () =>
                context.goNamed(AppRoute.commAppointments.id),
            onOpenDocuments: () => context.goNamed(AppRoute.commDocuments.id),
          ),
        ),
      ),
      for (final (route, page)
          in <(AppRoute, Widget Function(BuildContext, GoRouterState))>[
            (
              AppRoute.commAnnouncements,
              (context, _) => CommAnnouncementsScreen(
                onBack: () => context.goNamed(AppRoute.parentCommunication.id),
              ),
            ),
            (
              AppRoute.commMessages,
              (context, _) => CommMessagesScreen(
                onBack: () => context.goNamed(AppRoute.parentCommunication.id),
              ),
            ),
            (
              AppRoute.commAppointments,
              (context, _) => CommAppointmentsScreen(
                onBack: () => context.goNamed(AppRoute.parentCommunication.id),
              ),
            ),
            (
              AppRoute.commDocuments,
              (context, _) => CommDocumentsScreen(
                onBack: () => context.goNamed(AppRoute.parentCommunication.id),
                onOpenForm: (id) => context.goNamed(
                  AppRoute.commForm.id,
                  pathParameters: {'formId': id},
                ),
              ),
            ),
            (
              AppRoute.commForm,
              (context, state) => CommFormScreen(
                formId: state.pathParameters['formId']!,
                onBack: () => context.goNamed(AppRoute.commDocuments.id),
              ),
            ),
          ])
        GoRoute(
          name: route.id,
          path: route.path,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: page(context, state),
          ),
        ),
      GoRoute(
        name: AppRoute.parentChildComfort.id,
        path: AppRoute.parentChildComfort.path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: Consumer(
            builder: (context, ref, _) {
              final child = ref.watch(parentChildProvider);
              void back() => context.goNamed(AppRoute.parentHome.id);
              if (child == null) {
                return PortraitComingSoonScreen(onBack: back);
              }
              return ChildComfortScreen(child: child, onBack: back);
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
              onBack: () => leaveChoice(context, state.uri.queryParameters),
              onChosen: (gender) {
                // The guardian's child: asked once (D66, BK-147). The demo
                // child and a specialist's tablet ask every time (D70).
                final container = ProviderScope.containerOf(
                  context,
                  listen: false,
                );
                if (current().owner == ChildModeOwner.guardian ||
                    container.read(demoParentChildProvider) != null) {
                  container
                      .read(childGenderOfProvider(childRef()).notifier)
                      .remember(gender);
                }
                turnAndOpen(
                  GoRouter.of(context),
                  MediaQuery.orientationOf(context),
                  state.uri.queryParameters,
                );
              },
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
              onBack: () {
                final query = state.uri.queryParameters;
                query[choiceSkippedParameter] == '1'
                    ? leaveChoice(context, query)
                    : context.goNamed(
                        AppRoute.childChoice.id,
                        queryParameters: query,
                      );
              },
              onDone: () => openChildMode(
                GoRouter.of(context),
                state.uri.queryParameters,
              ),
            ),
          ),
        ),
      if (childMode)
        GoRoute(
          name: AppRoute.activityDetails.id,
          path: AppRoute.activityDetails.path,
          pageBuilder: (context, state) {
            final ref = state.pathParameters['childRef'] ?? childRef();
            final activityId = state.pathParameters['activityId']!;
            final assignment = state.uri.queryParameters[assignmentParameter];
            return NoTransitionPage<void>(
              key: state.pageKey,
              child: ChildComfortScope(
                child: ActivityDetailsScreen(
                  activityId: activityId,
                  onBack: () => context.goNamed(
                    AppRoute.todayActivities.id,
                    pathParameters: {'childRef': ref},
                  ),
                  onStart: () => context.goNamed(
                    AppRoute.activityPlayer.id,
                    pathParameters: {'childRef': ref, 'activityId': activityId},
                    queryParameters: {
                      playerFromParameter: 'today',
                      assignmentParameter: ?assignment,
                    },
                  ),
                ),
              ),
            );
          },
        ),
      if (childMode)
        GoRoute(
          name: AppRoute.activityPlayer.id,
          path: AppRoute.activityPlayer.path,
          pageBuilder: (context, state) {
            final ref = state.pathParameters['childRef'] ?? childRef();
            final activityId = state.pathParameters['activityId']!;
            // Opened from a skill world (BK-064): leaving goes back there.
            final world = _worldNamed(
              state.uri.queryParameters[playerWorldParameter],
            );
            final topic = WorldTopic.named(
              state.uri.queryParameters[topicParameter],
            );
            final assignment = state.uri.queryParameters[assignmentParameter];
            final fromToday =
                state.uri.queryParameters[playerFromParameter] == 'today';
            final container = ProviderScope.containerOf(context, listen: false);
            // Today's list (BK-063): the next open item, or none when
            // this is the last one (C06 "day completed").
            List<TodayItem> todayItems() =>
                container.read(todayActivitiesProvider).value ?? const [];
            Set<String> doneToday() =>
                container.read(playedTodayProvider).value ?? const {};
            TodayItem? nextOfToday() {
              final done = doneToday();
              for (final item in todayItems()) {
                if (item.activityId != activityId &&
                    !done.contains(item.activityId)) {
                  return item;
                }
              }
              return null;
            }

            void toToday() => context.goNamed(
              AppRoute.todayActivities.id,
              pathParameters: {'childRef': ref},
            );
            void toStickers() => context.goNamed(
              AppRoute.stickers.id,
              pathParameters: {'childRef': ref},
            );
            if (fromToday) {
              final items = todayItems();
              final done = {...doneToday(), activityId};
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ChildComfortScope(
                  child: ActivityPlayerScreen(
                    activityId: activityId,
                    assignmentId: assignment,
                    lastOfToday: nextOfToday() == null,
                    nextActivityId: nextOfToday()?.activityId,
                    session: items.length < 2
                        ? null
                        : (
                            done: items
                                .where((i) => done.contains(i.activityId))
                                .length,
                            total: items.length,
                          ),
                    onExit: toToday,
                    onStickers: toStickers,
                    onNewActivity: () {
                      final next = nextOfToday();
                      if (next == null) return toToday();
                      // Straight into the next game (BK-127): the child
                      // asked for it, one tap is enough.
                      context.goNamed(
                        AppRoute.activityPlayer.id,
                        pathParameters: {
                          'childRef': ref,
                          'activityId': next.activityId,
                        },
                        queryParameters: {
                          playerFromParameter: 'today',
                          if (next.assignmentId case final a? when a.isNotEmpty)
                            assignmentParameter: a,
                        },
                      );
                    },
                  ),
                ),
              );
            }
            return NoTransitionPage<void>(
              key: state.pageKey,
              child: ChildComfortScope(
                child: ActivityPlayerScreen(
                  activityId: activityId,
                  onStickers: toStickers,
                  onExit: () => world == null
                      ? context.goNamed(
                          AppRoute.childHome.id,
                          pathParameters: {'childRef': ref},
                        )
                      : context.goNamed(
                          AppRoute.skillWorld.id,
                          pathParameters: {
                            'childRef': ref,
                            'world': world.name,
                          },
                          queryParameters: {
                            if (topic != null) topicParameter: topic.name,
                          },
                        ),
                  onNewActivity: () async {
                    if (world != null && topic != null) {
                      final next = await container.read(
                        nextInTopicProvider((
                          world: world,
                          topic: topic,
                          activityId: activityId,
                        )).future,
                      );
                      if (!context.mounted) return;
                      return context.goNamed(
                        AppRoute.activityPlayer.id,
                        pathParameters: {
                          'childRef': ref,
                          'activityId': next.activityId,
                        },
                        queryParameters: {
                          playerWorldParameter: world.name,
                          topicParameter: next.topic.name,
                        },
                      );
                    }
                    final next = await (world == null
                        ? container.read(
                            nextDemoActivityProvider(activityId).future,
                          )
                        : container.read(
                            nextInWorldProvider((
                              world: world,
                              activityId: activityId,
                            )).future,
                          ));
                    if (!context.mounted) return;
                    context.goNamed(
                      AppRoute.activityPlayer.id,
                      pathParameters: {'childRef': ref, 'activityId': next},
                      queryParameters: {
                        if (world != null) playerWorldParameter: world.name,
                      },
                    );
                  },
                ),
              ),
            );
          },
        ),
      if (childMode)
        ShellRoute(
          builder: (context, state, child) {
            final ref = state.pathParameters['childRef'] ?? childRef();
            final top = state.topRoute?.name;
            return ChildComfortScope(
              child: ChildShell(
                destination: _railDestination(state),
                scene: top == AppRoute.skillsWorld.id
                    ? ChildScene.skills
                    : top == AppRoute.skillWorld.id
                    ? ChildScene.skillWorld
                    : top == AppRoute.comingSoon.id
                    ? ChildScene.comingSoon
                    : top == AppRoute.todayActivities.id
                    ? ChildScene.today
                    : top == AppRoute.stickers.id
                    ? ChildScene.stickers
                    : top == AppRoute.achievements.id ||
                          top == AppRoute.rewards.id ||
                          top == AppRoute.progress.id
                    ? ChildScene.page
                    : ChildScene.home,
                onNavigate: (destination) => context.goNamed(
                  switch (destination) {
                    ChildDestination.skills => AppRoute.skillsWorld.id,
                    ChildDestination.achievements => AppRoute.achievements.id,
                    ChildDestination.rewards => AppRoute.rewards.id,
                    ChildDestination.progress => AppRoute.progress.id,
                    _ => AppRoute.childHome.id,
                  },
                  pathParameters: {'childRef': ref},
                ),
                onGate: (target) => gate(context, target),
                onComingSoon: (highlight) => context.goNamed(
                  AppRoute.comingSoon.id,
                  pathParameters: {'childRef': ref},
                  queryParameters: {comingSoonFromParameter: highlight.name},
                ),
                child: child,
              ),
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
                  // FR-CM-02: «ابدأ التدريب» opens today's list C03.
                  onStartTraining: () => context.goNamed(
                    AppRoute.todayActivities.id,
                    pathParameters: {
                      'childRef':
                          state.pathParameters['childRef'] ?? childRef(),
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              name: AppRoute.todayActivities.id,
              path: AppRoute.todayActivities.path,
              pageBuilder: (context, state) {
                final ref = state.pathParameters['childRef'] ?? childRef();
                return NoTransitionPage<void>(
                  key: state.pageKey,
                  child: TodayActivitiesScreen(
                    onHome: () => context.goNamed(
                      AppRoute.childHome.id,
                      pathParameters: {'childRef': ref},
                    ),
                    onOpen: (item) => context.goNamed(
                      AppRoute.activityDetails.id,
                      pathParameters: {
                        'childRef': ref,
                        'activityId': item.activityId,
                      },
                      queryParameters: {
                        if (item.assignmentId case final a? when a.isNotEmpty)
                          assignmentParameter: a,
                      },
                    ),
                  ),
                );
              },
            ),
            GoRoute(
              name: AppRoute.achievements.id,
              path: AppRoute.achievements.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: const AchievementsScreen(),
              ),
            ),
            GoRoute(
              name: AppRoute.rewards.id,
              path: AppRoute.rewards.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: RewardsScreen(
                  onOpenGarden: () => context.goNamed(
                    AppRoute.stickers.id,
                    pathParameters: {
                      'childRef':
                          state.pathParameters['childRef'] ?? childRef(),
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              name: AppRoute.stickers.id,
              path: AppRoute.stickers.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: StickerGardenScreen(
                  onBack: () => context.goNamed(
                    AppRoute.rewards.id,
                    pathParameters: {
                      'childRef':
                          state.pathParameters['childRef'] ?? childRef(),
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              name: AppRoute.progress.id,
              path: AppRoute.progress.path,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: const ProgressScreen(),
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
                      'childRef':
                          state.pathParameters['childRef'] ?? childRef(),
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
                      childRef: state.pathParameters['childRef'] ?? childRef(),
                    )
                  : null,
              pageBuilder: (context, state) {
                final ref = state.pathParameters['childRef'] ?? childRef();
                final world = _worldNamed(state.pathParameters['world'])!;
                return NoTransitionPage<void>(
                  key: state.pageKey,
                  child: WorldActivitiesScreen(
                    world: world,
                    topic: WorldTopic.named(
                      state.uri.queryParameters[topicParameter],
                    ),
                    compact: _compact(context),
                    onBack: () => context.goNamed(
                      AppRoute.skillsWorld.id,
                      pathParameters: {'childRef': ref},
                    ),
                    onOpenTopic: (topic) => context.goNamed(
                      AppRoute.skillWorld.id,
                      pathParameters: {'childRef': ref, 'world': world.name},
                      queryParameters: {
                        if (topic != null) topicParameter: topic.name,
                      },
                    ),
                    onPlay: (activityId, topic) => context.goNamed(
                      AppRoute.activityPlayer.id,
                      pathParameters: {
                        'childRef': ref,
                        'activityId': activityId,
                      },
                      queryParameters: {
                        playerWorldParameter: world.name,
                        if (topic != null) topicParameter: topic.name,
                      },
                    ),
                  ),
                );
              },
            ),
            GoRoute(
              name: AppRoute.comingSoon.id,
              path: AppRoute.comingSoon.path,
              pageBuilder: (context, state) {
                final ref = state.pathParameters['childRef'] ?? childRef();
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
    final tokens = BinaaTokens.of(context);
    return Scaffold(
      key: const Key('routeErrorScreen'),
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: BinaaStateView(
          state: BinaaScreenState.error,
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
