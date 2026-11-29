import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clean_riverpod/core/presentation/error_message.dart';
import 'package:clean_riverpod/core/presentation/app_back_button.dart';
import 'package:clean_riverpod/core/presentation/responsive_choice_list.dart';
import 'package:clean_riverpod/features/auth/presentation/providers/auth_providers.dart';
import 'package:clean_riverpod/features/roles/presentation/providers/role_providers.dart';
import 'package:clean_riverpod/features/roles/role_config.dart';
import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/presentation/providers/user_providers.dart';
import 'package:clean_riverpod/features/users/user_config.dart';

class UserRolesPage extends ConsumerStatefulWidget {
  const UserRolesPage({required this.user, super.key});

  final User user;

  @override
  ConsumerState<UserRolesPage> createState() => _UserRolesPageState();
}

class _UserRolesPageState extends ConsumerState<UserRolesPage> {
  // The selected set reflects this user's assigned roles.
  late final Set<String> _selected = widget.user.roles.toSet();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authControllerProvider).value;
    if (currentUser?.canAccess(userAssignRolesPermission) != true ||
        currentUser?.canAccess(rolelistPermission) != true) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallback: userPath),
          title: Text('Roles for ${widget.user.name}'),
        ),
        body: const Center(
          child: Text('You are not authorized to manage user roles.'),
        ),
      );
    }

    final roles = ref.watch(roleControllerProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: userPath),
        title: Text('Roles for ${widget.user.name}'),
      ),
      body: roles.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _LoadError(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(roleControllerProvider),
        ),
        data: (page) {
          // Retain assignments that are no longer in the available role list
          // so they can still be removed.
          final names = {
            ...page.items.map((role) => role.name),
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
                    ? const Center(child: Text('No roles available.'))
                    : ResponsiveChoiceList(
                        choices: names,
                        isSelected: _selected.contains,
                        isSaving: _isSaving,
                        onChanged: _changeRole,
                      ),
              ),
              if (_isSaving) const LinearProgressIndicator(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _changeRole(String name, bool assign) async {
    setState(() => _isSaving = true);
    try {
      final controller = ref.read(userControllerProvider.notifier);
      if (assign) {
        await controller.assignRoles(widget.user.id, [name]);
      } else {
        await controller.unassignRoles(widget.user.id, [name]);
      }
      if (!mounted) return;
      setState(() {
        if (assign) {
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
