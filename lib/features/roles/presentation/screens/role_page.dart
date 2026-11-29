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
import 'package:clean_riverpod/features/roles/domain/entities/role.dart';
import 'package:clean_riverpod/features/roles/presentation/screens/role_permissions_page.dart';
import 'package:clean_riverpod/features/roles/presentation/providers/role_providers.dart';
import 'package:clean_riverpod/features/roles/role_config.dart';

class RolePage extends ConsumerWidget {
  const RolePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(roleControllerProvider);
    final user = ref.watch(authControllerProvider).value;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/dashboard'),
        title: const Text(roleTitle),
      ),
      body: page.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _RoleLoadError(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(roleControllerProvider),
        ),
        data: (page) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  const Spacer(),
                  if (user?.canAccess(roleCreatePermission) ?? false)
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
                  ? const Center(child: Text('No roles yet.'))
                  : ResponsiveLayout(
                      mobileBuilder: (context) => ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: page.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final role = page.items[index];
                          return Card(
                            child: ListTile(
                              title: Text(role.name),
                              subtitle: role.permissions.isEmpty
                                  ? null
                                  : Tooltip(
                                      message: role.permissions.join(', '),
                                      child: SizedBox(
                                        width: 360,
                                        child: Text(
                                          role.permissions.join(', '),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                              trailing: _roleActions(context, ref, user, role),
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
                                DataColumn(label: Text('Role')),
                                DataColumn(label: Text('Permissions')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: page.items
                                  .map(
                                    (role) => DataRow(
                                      cells: [
                                        DataCell(Text(role.name)),
                                        DataCell(
                                          Tooltip(
                                            message: role.permissions.join(
                                              ', ',
                                            ),
                                            child: SizedBox(
                                              width: 360,
                                              child: Text(
                                                role.permissions.join(', '),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          _roleActions(
                                            context,
                                            ref,
                                            user,
                                            role,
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
              pageSize: ref.read(roleControllerProvider.notifier).length,
              onPageChanged: (value) =>
                  ref.read(roleControllerProvider.notifier).setPage(value),
              onPageSizeChanged: (value) =>
                  ref.read(roleControllerProvider.notifier).setPageSize(value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleActions(
    BuildContext context,
    WidgetRef ref,
    AuthUser? user,
    Role role,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if ((user?.canAccess(roleAssignPermissionsPermission) ?? false) &&
          (user?.canAccess(permissionlistPermission) ?? false))
        IconButton(
          tooltip: 'Manage role permissions',
          icon: const Icon(Icons.admin_panel_settings),
          onPressed: () => _managePermissions(context, role),
        ),
      if (user?.canAccess(roleUpdatePermission) ?? false)
        IconButton(
          tooltip: 'Edit role',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => _edit(context, role),
        ),
      if (user?.canAccess(roleDeletePermission) ?? false)
        IconButton(
          tooltip: 'Delete role',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(context, ref, role),
        ),
    ],
  );

  void _edit(BuildContext context, Role? role) {
    if (role == null) {
      context.go('$rolePath/create');
    } else {
      context.go('$rolePath/${role.id}/edit', extra: role);
    }
  }

  void _managePermissions(BuildContext context, Role role) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => RolePermissionsPage(role: role)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Role role) async {
    // Confirm destructive actions before calling the API.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete role?'),
        content: Text('Delete "${role.name}"? This cannot be undone.'),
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
      await ref.read(roleControllerProvider.notifier).delete(role.id);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(errorMessage(error))));
  }
}

class _RoleLoadError extends StatelessWidget {
  const _RoleLoadError({required this.message, required this.onRetry});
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
