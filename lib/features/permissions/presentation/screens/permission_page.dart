import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clean_riverpod/core/presentation/error_message.dart';
import 'package:clean_riverpod/core/presentation/app_back_button.dart';
import 'package:clean_riverpod/core/presentation/responsive_layout.dart';
import 'package:clean_riverpod/core/presentation/pagination_bar.dart';
import 'package:clean_riverpod/features/auth/presentation/providers/auth_providers.dart';
import 'package:clean_riverpod/features/permissions/domain/entities/permission.dart';
import 'package:clean_riverpod/features/permissions/permission_config.dart';
import 'package:clean_riverpod/features/permissions/presentation/providers/permission_providers.dart';

class PermissionPage extends ConsumerWidget {
  const PermissionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(permissionControllerProvider);
    final user = ref.watch(authControllerProvider).value;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/dashboard'),
        title: const Text(permissionTitle),
      ),
      body: page.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _PermissionLoadError(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(permissionControllerProvider),
        ),
        data: (page) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  const Spacer(),
                  if (user?.canAccess(permissionCreatePermission) ?? false)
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
                  ? const Center(child: Text('No permissions yet.'))
                  : ResponsiveLayout(
                      mobileBuilder: (context) => ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: page.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final permission = page.items[index];
                          return Card(
                            child: ListTile(
                              title: Text(permission.name),
                              subtitle: permission.guardName.isEmpty
                                  ? null
                                  : Text(permission.guardName),
                              trailing: Wrap(
                                children: [
                                  if (user?.canAccess(
                                        permissionUpdatePermission,
                                      ) ??
                                      false)
                                    IconButton(
                                      tooltip: 'Edit permission',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () =>
                                          _edit(context, permission),
                                    ),
                                  if (user?.canAccess(
                                        permissionDeletePermission,
                                      ) ??
                                      false)
                                    IconButton(
                                      tooltip: 'Delete permission',
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () =>
                                          _delete(context, ref, permission),
                                    ),
                                ],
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
                                DataColumn(label: Text('Guard')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: page.items
                                  .map(
                                    (permission) => DataRow(
                                      cells: [
                                        DataCell(Text(permission.name)),
                                        DataCell(Text(permission.guardName)),
                                        DataCell(
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (user?.canAccess(
                                                    permissionUpdatePermission,
                                                  ) ??
                                                  false)
                                                IconButton(
                                                  tooltip: 'Edit permission',
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                  onPressed: () => _edit(
                                                    context,
                                                    permission,
                                                  ),
                                                ),
                                              if (user?.canAccess(
                                                    permissionDeletePermission,
                                                  ) ??
                                                  false)
                                                IconButton(
                                                  tooltip: 'Delete permission',
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                  ),
                                                  onPressed: () => _delete(
                                                    context,
                                                    ref,
                                                    permission,
                                                  ),
                                                ),
                                            ],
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
              pageSize: ref.read(permissionControllerProvider.notifier).length,
              onPageChanged: (value) => ref
                  .read(permissionControllerProvider.notifier)
                  .setPage(value),
              onPageSizeChanged: (value) => ref
                  .read(permissionControllerProvider.notifier)
                  .setPageSize(value),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context, Permission? permission) {
    if (permission == null) {
      context.go('$permissionPath/create');
    } else {
      context.go('$permissionPath/${permission.id}/edit', extra: permission);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Permission permission,
  ) async {
    // Ask before a destructive request; cancellation leaves server and UI data
    // unchanged.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete permission?'),
        content: Text('Delete "${permission.name}"? This cannot be undone.'),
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
      await ref
          .read(permissionControllerProvider.notifier)
          .delete(permission.id);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(errorMessage(error))));
  }
}

class _PermissionLoadError extends StatelessWidget {
  const _PermissionLoadError({required this.message, required this.onRetry});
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
