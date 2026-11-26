import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/core/data/providers.dart';
import 'package:clean_riverpod/features/roles/data/datasources/role_remote_data_source.dart';
import 'package:clean_riverpod/features/roles/data/repositories/role_repository_impl.dart';
import 'package:clean_riverpod/features/roles/domain/entities/role.dart';
import 'package:clean_riverpod/features/roles/domain/repositories/role_repository.dart';
import 'package:clean_riverpod/features/roles/domain/usecases/role_use_cases.dart';

final roleRepositoryProvider = Provider<RoleRepository>(
  (ref) => RoleRepositoryImpl(RoleRemoteDataSource(ref.watch(dioProvider))),
);

final roleControllerProvider =
    AsyncNotifierProvider<RoleController, List<Role>>(RoleController.new);

/// Owns the asynchronous role list and exposes API-backed mutations.
class RoleController extends AsyncNotifier<List<Role>> {
  @override
  Future<List<Role>> build() => LoadRoles(ref.read(roleRepositoryProvider))();

  Future<void> create(Map<String, Object?> values) async {
    await CreateRole(ref.read(roleRepositoryProvider))(values);
    state = AsyncData(await build());
  }

  Future<void> updateRole(String id, Map<String, Object?> values) async {
    await UpdateRole(ref.read(roleRepositoryProvider))(id, values);
    state = AsyncData(await build());
  }

  Future<void> grantPermissions(String id, List<String> permissions) async {
    await ref.read(roleRepositoryProvider).grantPermissions(id, permissions);
    // Reload via build() so the displayed relationship data comes from server.
    ref.invalidateSelf();
  }

  Future<void> revokePermissions(String id, List<String> permissions) async {
    await ref.read(roleRepositoryProvider).revokePermissions(id, permissions);
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await DeleteRole(ref.read(roleRepositoryProvider))(id);
    state = AsyncData(await build());
  }
}
