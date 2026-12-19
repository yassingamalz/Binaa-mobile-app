import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'backend/models.dart';
import 'screens/accept_invitation_screen.dart';
import 'screens/account_settings_screen.dart';
import 'screens/child_profile_screen.dart';
import 'screens/children_admin_screen.dart';
import 'screens/children_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/users_screen.dart';
import 'session.dart';
import 'shell.dart';

/// Routes of the dashboard (docs/07-sitemap.md, W01 – W11).
abstract final class DashRoutes {
  static const signIn = '/sign-in';
  static const invite = '/invite';

  /// W02 children list (specialist).
  static const children = '/children';

  /// W03 child profile.
  static String child(String id) => '/children/$id';

  /// W08 users and invitations (admin).
  static const users = '/admin/users';

  /// W09 children and guardians (admin).
  static const childrenAdmin = '/admin/children';
  static String childAdmin(String id) => '/admin/children/$id';

  /// W11 account settings (all staff).
  static const settings = '/settings';

  /// Start page by role (FR-ID-04): specialists start on W02, an admin-only
  /// account on W08.
  static String home(StaffUser user) => user.isSpecialist ? children : users;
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
      if (path == DashRoutes.children && !user.isSpecialist) {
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
            path: DashRoutes.settings,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AccountSettingsScreen()),
          ),
        ],
      ),
    ],
  );
}
