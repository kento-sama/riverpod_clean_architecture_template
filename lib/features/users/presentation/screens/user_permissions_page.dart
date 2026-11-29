import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clean_riverpod/core/presentation/error_message.dart';
import 'package:clean_riverpod/core/presentation/app_back_button.dart';
import 'package:clean_riverpod/core/presentation/responsive_choice_list.dart';
import 'package:clean_riverpod/features/auth/presentation/providers/auth_providers.dart';
import 'package:clean_riverpod/features/permissions/permission_config.dart';
import 'package:clean_riverpod/features/permissions/presentation/providers/permission_providers.dart';
import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/presentation/providers/user_providers.dart';
import 'package:clean_riverpod/features/users/user_config.dart';

class UserPermissionsPage extends ConsumerStatefulWidget {
  const UserPermissionsPage({required this.user, super.key});

  final User user;

  @override
  ConsumerState<UserPermissionsPage> createState() =>
      _UserPermissionsPageState();
}

class _UserPermissionsPageState extends ConsumerState<UserPermissionsPage> {
  // Track only direct grants; inherited role permissions are managed elsewhere.
  late final Set<String> _selected = widget.user.directPermissions.toSet();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authControllerProvider).value;
    if (currentUser?.canAccess(userAssignPermissionsPermission) != true ||
        currentUser?.canAccess(permissionlistPermission) != true) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallback: userPath),
          title: Text('Direct permissions for ${widget.user.name}'),
        ),
        body: const Center(
          child: Text('You are not authorized to manage user permissions.'),
        ),
      );
    }

    final permissions = ref.watch(permissionControllerProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: userPath),
        title: Text('Direct permissions for ${widget.user.name}'),
      ),
      body: permissions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _LoadError(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(permissionControllerProvider),
        ),
        data: (page) {
          // Keep existing assignments visible even if the catalog has changed,
          // allowing an administrator to remove stale grants.
          final names = {
            ...page.items.map((permission) => permission.name),
            ..._selected,
          }.toList()..sort();
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Changes are applied immediately.'),
              ),
              Expanded(
                child: names.isEmpty
                    ? const Center(child: Text('No permissions available.'))
                    : ResponsiveChoiceList(
                        choices: names,
                        isSelected: _selected.contains,
                        isSaving: _isSaving,
                        onChanged: _changePermission,
                      ),
              ),
              if (_isSaving) const LinearProgressIndicator(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _changePermission(String name, bool grant) async {
    setState(() => _isSaving = true);
    try {
      final controller = ref.read(userControllerProvider.notifier);
      if (grant) {
        await controller.grantPermissions(widget.user.id, [name]);
      } else {
        await controller.revokePermissions(widget.user.id, [name]);
      }
      if (!mounted) return;
      setState(() {
        if (grant) {
          _selected.add(name);
        } else {
          _selected.remove(name);
        }
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessage(error))));
    }
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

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
