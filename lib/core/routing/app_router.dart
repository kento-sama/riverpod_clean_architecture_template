import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:clean_riverpod/app_modules.dart';
import 'package:clean_riverpod/features/auth/presentation/screens/auth_page.dart';
import 'package:clean_riverpod/features/auth/presentation/providers/auth_providers.dart';
import 'package:clean_riverpod/features/auth/presentation/screens/account_security_page.dart';
import 'package:clean_riverpod/features/auth/presentation/screens/account_page.dart';
import 'package:clean_riverpod/features/dashboard/presentation/screens/dashboard_page.dart';
import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/presentation/screens/user_form_page.dart';
import 'package:clean_riverpod/features/users/user_config.dart';
import 'package:clean_riverpod/features/roles/domain/entities/role.dart';
import 'package:clean_riverpod/features/roles/presentation/screens/role_form_page.dart';
import 'package:clean_riverpod/features/roles/role_config.dart';
import 'package:clean_riverpod/features/permissions/domain/entities/permission.dart';
import 'package:clean_riverpod/features/permissions/presentation/screens/permission_form_page.dart';
import 'package:clean_riverpod/features/permissions/permission_config.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    redirect: (context, state) {
      // Redirect rules centralize authentication and authorization. They are
      // presentation guardrails, not a replacement for Laravel permissions.
      final auth = ref.read(authControllerProvider);
      final user = auth.value;
      final path = state.matchedLocation;
      final isAuthPage = path == '/login' || path == '/signup';
      // Keep the requested route while the saved session is being restored.
      // Redirecting it to /loading loses the deep-link path and would send
      // refreshes back to the dashboard.
      if (auth.isLoading) return null;
      if (user == null) return isAuthPage ? null : '/login';
      if (isAuthPage || path == '/loading') return '/dashboard';

      // Module and its create/edit paths share the feature's view permission.
      final requiredPermission = appModules
          .where(
            (feature) =>
                path == feature.path || path.startsWith('${feature.path}/'),
          )
          .firstOrNull
          ?.listPermission;
      if (requiredPermission != null && !user.canAccess(requiredPermission)) {
        return '/forbidden';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/loading', builder: (_, _) => const LoadingPage()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const AuthPage(isSignup: false),
      ),
      GoRoute(
        path: '/signup',
        builder: (_, _) => const AuthPage(isSignup: true),
      ),
      GoRoute(path: '/dashboard', builder: (_, _) => const DashboardPage()),
      GoRoute(path: '/account', builder: (_, _) => const AccountPage()),
      GoRoute(
        path: '/account/security',
        builder: (_, _) => const AccountSecurityPage(),
      ),
      // Register module routes from the same feature list used by the UI.
      for (final feature in appModules)
        GoRoute(path: feature.path, builder: (_, _) => feature.pageBuilder()),
      GoRoute(
        path: '$userPath/create',
        redirect: (_, _) =>
            ref
                    .read(authControllerProvider)
                    .value
                    ?.canAccess(userCreatePermission) ==
                true
            ? null
            : '/forbidden',
        builder: (_, _) => const UserFormPage(),
      ),
      GoRoute(
        path: '$userPath/:id/edit',
        redirect: (_, state) {
          if (state.extra is! User) return userPath;
          return ref
                      .read(authControllerProvider)
                      .value
                      ?.canAccess(userUpdatePermission) ==
                  true
              ? null
              : '/forbidden';
        },
        builder: (_, state) => UserFormPage(
          user: state.extra is User ? state.extra as User : null,
        ),
      ),
      GoRoute(
        path: '$rolePath/create',
        redirect: (_, _) =>
            ref
                    .read(authControllerProvider)
                    .value
                    ?.canAccess(roleCreatePermission) ==
                true
            ? null
            : '/forbidden',
        builder: (_, _) => const RoleFormPage(),
      ),
      GoRoute(
        path: '$rolePath/:id/edit',
        redirect: (_, state) {
          if (state.extra is! Role) return rolePath;
          return ref
                      .read(authControllerProvider)
                      .value
                      ?.canAccess(roleUpdatePermission) ==
                  true
              ? null
              : '/forbidden';
        },
        builder: (_, state) => RoleFormPage(
          role: state.extra is Role ? state.extra as Role : null,
        ),
      ),
      GoRoute(
        path: '$permissionPath/create',
        redirect: (_, _) =>
            ref
                    .read(authControllerProvider)
                    .value
                    ?.canAccess(permissionCreatePermission) ==
                true
            ? null
            : '/forbidden',
        builder: (_, _) => const PermissionFormPage(),
      ),
      GoRoute(
        path: '$permissionPath/:id/edit',
        redirect: (_, state) {
          if (state.extra is! Permission) return permissionPath;
          return ref
                      .read(authControllerProvider)
                      .value
                      ?.canAccess(permissionUpdatePermission) ==
                  true
              ? null
              : '/forbidden';
        },
        builder: (_, state) => PermissionFormPage(
          permission: state.extra is Permission
              ? state.extra as Permission
              : null,
        ),
      ),
      GoRoute(path: '/forbidden', builder: (_, _) => const ForbiddenPage()),
    ],
  );
  // Keep the router instance stable and re-run its redirect after session changes.
  ref.listen(authControllerProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class ForbiddenPage extends StatelessWidget {
  const ForbiddenPage({super.key});
  @override
  Widget build(context) => Scaffold(
    appBar: AppBar(title: const Text('Access denied')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Your account does not have permission to use this feature. '
          'If you think this is a mistake, contact an administrator.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
