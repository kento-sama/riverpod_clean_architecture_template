import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clean_riverpod/core/presentation/error_message.dart';
import 'package:clean_riverpod/core/presentation/app_back_button.dart';
import 'package:clean_riverpod/core/presentation/responsive_layout.dart';
import 'package:clean_riverpod/core/presentation/pagination_bar.dart';
import 'package:clean_riverpod/features/auth/domain/entities/auth_user.dart';
import 'package:clean_riverpod/features/auth/presentation/providers/auth_providers.dart';
import 'package:clean_riverpod/features/permissions/permission_config.dart';
import 'package:clean_riverpod/features/roles/role_config.dart';
import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/presentation/screens/user_permissions_page.dart';
import 'package:clean_riverpod/features/users/presentation/providers/user_providers.dart';
import 'package:clean_riverpod/features/users/presentation/screens/user_roles_page.dart';
import 'package:clean_riverpod/features/users/user_config.dart';

class UserPage extends ConsumerWidget {
  const UserPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(userControllerProvider);
    final currentUser = ref.watch(authControllerProvider).value;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/dashboard'),
        title: const Text(userTitle),
      ),
      body: page.when(
        // Keep list loading and API errors visible rather than displaying
        // misleading empty data while a request is unresolved.
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _UserLoadError(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(userControllerProvider),
        ),
        data: (page) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  const Spacer(),
                  if (currentUser?.canAccess(userCreatePermission) ?? false)
                    FilledButton.icon(
                      onPressed: () => _edit(context, null),
                      icon: const Icon(Icons.add),
                      label: const Text('Create'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: page.items.isEmpty
                  ? const Center(child: Text('No users yet.'))
                  : ResponsiveLayout(
                      mobileBuilder: (context) => ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: page.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final user = page.items[index];
                          return Card(
                            child: ListTile(
                              title: Text(user.name),
                              subtitle: Text(
                                user.roles.isEmpty
                                    ? user.email
                                    : '${user.email} · ${user.roles.join(', ')}',
                              ),
                              trailing: _userActions(
                                context,
                                ref,
                                currentUser,
                                user,
                              ),
                            ),
                          );
                        },
                      ),
                      wideBuilder: (context) => SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('Name')),
                                DataColumn(label: Text('Email')),
                                DataColumn(label: Text('Roles')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: page.items
                                  .map(
                                    (user) => DataRow(
                                      cells: [
                                        DataCell(Text(user.name)),
                                        DataCell(Text(user.email)),
                                        DataCell(Text(user.roles.join(', '))),
                                        DataCell(
                                          _userActions(
                                            context,
                                            ref,
                                            currentUser,
                                            user,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            PaginationBar(
              currentPage: page.currentPage,
              lastPage: page.lastPage,
              pageSize: ref.read(userControllerProvider.notifier).length,
              onPageChanged: (value) =>
                  ref.read(userControllerProvider.notifier).setPage(value),
              onPageSizeChanged: (value) =>
                  ref.read(userControllerProvider.notifier).setPageSize(value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _userActions(
    BuildContext context,
    WidgetRef ref,
    AuthUser? currentUser,
    User user,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if ((currentUser?.canAccess(userAssignRolesPermission) ?? false) &&
          (currentUser?.canAccess(rolelistPermission) ?? false))
        IconButton(
          tooltip: 'Assign roles',
          icon: const Icon(Icons.manage_accounts_outlined),
          onPressed: () => _manageRoles(context, user),
        ),
      if ((currentUser?.canAccess(userAssignPermissionsPermission) ?? false) &&
          (currentUser?.canAccess(permissionlistPermission) ?? false))
        IconButton(
          tooltip: 'Manage direct permissions',
          icon: const Icon(Icons.key_outlined),
          onPressed: () => _managePermissions(context, user),
        ),
      if (currentUser?.canAccess(userUpdatePermission) ?? false)
        IconButton(
          tooltip: 'Edit user',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => _edit(context, user),
        ),
      if (currentUser?.canAccess(userDeletePermission) ?? false)
        IconButton(
          tooltip: 'Delete user',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(context, ref, user),
        ),
    ],
  );

  void _edit(BuildContext context, User? user) {
    if (user == null) {
      context.go('$userPath/create');
    } else {
      context.go('$userPath/${user.id}/edit', extra: user);
    }
  }

  void _manageRoles(BuildContext context, User user) {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => UserRolesPage(user: user)));
  }

  void _managePermissions(BuildContext context, User user) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => UserPermissionsPage(user: user)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete user?'),
        content: Text('Delete "${user.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(userControllerProvider.notifier).delete(user.id);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(errorMessage(error))));
  }
}

class _UserLoadError extends StatelessWidget {
  const _UserLoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}
