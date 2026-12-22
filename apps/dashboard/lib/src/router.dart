import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'backend/models.dart';
import 'screens/accept_invitation_screen.dart';
import 'screens/account_settings_screen.dart';
import 'screens/admin_reports_screen.dart';
import 'screens/child_profile_screen.dart';
import 'screens/child_report_screen.dart';
import 'screens/children_admin_screen.dart';
import 'screens/children_screen.dart';
import 'screens/contact_screen.dart';
import 'screens/content_review_screen.dart';
import 'screens/library_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/results_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/specialist_home_screen.dart';
import 'screens/users_screen.dart';
import 'session.dart';
import 'shell.dart';
import 'tools/builder_screen.dart';

/// Routes of the dashboard (docs/07-sitemap.md, W01 – W11).
abstract final class DashRoutes {
  static const signIn = '/sign-in';
  static const invite = '/invite';

  /// W01 specialist home (BK-073).
  static const specialistHome = '/home';

  /// W02 children list (specialist).
  static const children = '/children';

  /// W03 child profile.
  static String child(String id) => '/children/$id';

  /// W04 plan and goals (BK-068).
  static String plan(String id) => '/children/$id/plan';

  /// W07 progress and results (BK-072).
  static String results(String id) => '/children/$id/results';

  /// Printable report of a child for the last [weeks] (BK-088, FR-RP-02).
  static String report(String id, {int weeks = 8}) =>
      '/children/$id/report?weeks=$weeks';

  /// Admin reports (BK-088, BK-091): usage, audit log, retention and
  /// export.
  static const reports = '/admin/reports';
  static const audit = '/admin/reports/audit';
  static const dataRetention = '/admin/reports/data';

  /// W05 activity library (BK-069); for a child it offers W06.
  static const library = '/library';
  static String libraryFor(String childId, {String? replace}) => Uri(
    path: library,
    queryParameters: {'child': childId, 'replace': ?replace},
  ).toString();

  /// W10 content review and publish (BK-062).
  static const content = '/content';

  /// Activity builder (BK-092), reached from W10.
  static const builder = '/content/builder';

  /// W12 contact with families (BK-030, all staff): conversations, and its
  /// other tabs.
  static const contact = '/contact';
  static String contactTab(ContactTab tab) =>
      tab == ContactTab.messages ? contact : '$contact/${tab.name}';
  static String contactChild(String childId) => '$contact?child=$childId';

  /// W08 users and invitations (admin).
  static const users = '/admin/users';

  /// W09 children and guardians (admin).
  static const childrenAdmin = '/admin/children';
  static String childAdmin(String id) => '/admin/children/$id';

  /// W11 account settings (all staff).
  static const settings = '/settings';

  /// Start page by role (FR-ID-04): specialists start on W01, an admin-only
  /// account on W08.
  static String home(StaffUser user) =>
      user.isSpecialist ? specialistHome : users;
}

GoRouter buildRouter(SessionController session, {String? initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation ?? DashRoutes.signIn,
    refreshListenable: session,
    redirect: (context, state) {
      final path = state.uri.path;
      final open =
          path == DashRoutes.signIn || path.startsWith(DashRoutes.invite);
      final user = session.user;
      if (!session.restored) return null;
      if (user == null) {
        if (open) return null;
        return DashRoutes.signIn;
      }
      if (path == DashRoutes.signIn || path == '/') {
        return DashRoutes.home(user);
      }
      // Role guards: a route of a role the account lacks is never shown.
      if (path.startsWith('/admin') && !user.isAdmin) {
        return DashRoutes.home(user);
      }
      final specialistOnly =
          path == DashRoutes.children ||
          path == DashRoutes.specialistHome ||
          path.endsWith('/plan') ||
          path.endsWith('/results') ||
          path.endsWith('/report');
      if (specialistOnly && !user.isSpecialist) {
        return DashRoutes.home(user);
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => DashRoutes.signIn),
      GoRoute(
        path: DashRoutes.signIn,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SignInScreen()),
      ),
      GoRoute(
        path: '${DashRoutes.invite}/:token',
        pageBuilder: (context, state) => NoTransitionPage(
          child: AcceptInvitationScreen(token: state.pathParameters['token']!),
        ),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) => NoTransitionPage(
          child: DashboardShell(location: state.uri.path, child: child),
        ),
        routes: [
          GoRoute(
            path: DashRoutes.specialistHome,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SpecialistHomeScreen()),
          ),
          GoRoute(
            path: DashRoutes.library,
            pageBuilder: (context, state) => NoTransitionPage(
              child: LibraryScreen(
                key: ValueKey(state.uri.toString()),
                childId: state.uri.queryParameters['child'],
                replacing: state.uri.queryParameters['replace'],
              ),
            ),
          ),
          GoRoute(
            path: DashRoutes.content,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ContentReviewScreen()),
          ),
          // Its own page (not stacked over W10), so W10 reloads on return.
          GoRoute(
            path: DashRoutes.builder,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: BuilderScreen()),
          ),
          GoRoute(
            path: DashRoutes.children,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ChildrenScreen()),
            routes: [
              GoRoute(
                path: ':childId',
                pageBuilder: (context, state) => NoTransitionPage(
                  child: ChildProfileScreen(
                    key: ValueKey(state.pathParameters['childId']),
                    childId: state.pathParameters['childId']!,
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'results',
                    pageBuilder: (context, state) => NoTransitionPage(
                      child: ResultsScreen(
                        key: ValueKey(
                          'results_${state.pathParameters['childId']}',
                        ),
                        childId: state.pathParameters['childId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'report',
                    pageBuilder: (context, state) => NoTransitionPage(
                      child: ChildReportScreen(
                        key: ValueKey(
                          'report_${state.pathParameters['childId']}',
                        ),
                        childId: state.pathParameters['childId']!,
                        weeks:
                            int.tryParse(
                              state.uri.queryParameters['weeks'] ?? '',
                            ) ??
                            8,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'plan',
                    pageBuilder: (context, state) => NoTransitionPage(
                      child: PlanScreen(
                        key: ValueKey(
                          'plan_${state.pathParameters['childId']}',
                        ),
                        childId: state.pathParameters['childId']!,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: DashRoutes.contact,
            pageBuilder: (context, state) => NoTransitionPage(
              child: ContactScreen(
                key: ValueKey(state.uri.toString()),
                childId: state.uri.queryParameters['child'],
              ),
            ),
            routes: [
              for (final tab in ContactTab.values)
                if (tab != ContactTab.messages)
                  GoRoute(
                    path: tab.name,
                    pageBuilder: (context, state) => NoTransitionPage(
                      child: ContactScreen(key: ValueKey(tab), tab: tab),
                    ),
                  ),
            ],
          ),
          GoRoute(
            path: DashRoutes.users,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: UsersScreen()),
          ),
          GoRoute(
            path: DashRoutes.childrenAdmin,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ChildrenAdminScreen()),
            routes: [
              GoRoute(
                path: ':childId',
                pageBuilder: (context, state) => NoTransitionPage(
                  child: ChildrenAdminScreen(
                    selectedChildId: state.pathParameters['childId'],
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: DashRoutes.reports,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AdminReportsScreen(key: ValueKey('reports_usage')),
            ),
            routes: [
              GoRoute(
                path: 'audit',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: AdminReportsScreen(
                    key: ValueKey('reports_audit'),
                    tab: ReportsTab.audit,
                  ),
                ),
              ),
              GoRoute(
                path: 'data',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: AdminReportsScreen(
                    key: ValueKey('reports_data'),
                    tab: ReportsTab.data,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: DashRoutes.settings,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AccountSettingsScreen()),
          ),
        ],
      ),
    ],
  );
}
