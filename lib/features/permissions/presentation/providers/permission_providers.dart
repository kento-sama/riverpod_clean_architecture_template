import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/core/data/providers.dart';
import 'package:clean_riverpod/features/permissions/data/datasources/permission_remote_data_source.dart';
import 'package:clean_riverpod/features/permissions/data/repositories/permission_repository_impl.dart';
import 'package:clean_riverpod/features/permissions/domain/entities/permission.dart';
import 'package:clean_riverpod/features/permissions/domain/repositories/permission_repository.dart';
import 'package:clean_riverpod/features/permissions/domain/usecases/permission_use_cases.dart';

final permissionRepositoryProvider = Provider<PermissionRepository>(
  (ref) => PermissionRepositoryImpl(
    PermissionRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final permissionControllerProvider =
    AsyncNotifierProvider<PermissionController, List<Permission>>(
      PermissionController.new,
    );

/// Loads and mutates permissions, then refreshes the list after each write.
class PermissionController extends AsyncNotifier<List<Permission>> {
  @override
  Future<List<Permission>> build() =>
      LoadPermissions(ref.read(permissionRepositoryProvider))();

  Future<void> create(Map<String, Object?> values) async {
    await CreatePermissionUseCase(ref.read(permissionRepositoryProvider))(
      values,
    );
    state = AsyncData(await build());
  }

  Future<void> updatePermission(String id, Map<String, Object?> values) async {
    await UpdatePermissionUseCase(ref.read(permissionRepositoryProvider))(
      id,
      values,
    );
    state = AsyncData(await build());
  }

  Future<void> delete(String id) async {
    await DeletePermissionUseCase(ref.read(permissionRepositoryProvider))(id);
    state = AsyncData(await build());
  }
}
