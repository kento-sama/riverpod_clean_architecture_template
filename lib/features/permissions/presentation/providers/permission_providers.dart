import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/core/data/providers.dart';
import 'package:clean_riverpod/core/domain/entities/paginated_result.dart';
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
    AsyncNotifierProvider<PermissionController, PaginatedResult<Permission>>(
      PermissionController.new,
    );

/// Loads and mutates permissions, then refreshes the list after each write.
class PermissionController extends AsyncNotifier<PaginatedResult<Permission>> {
  int page = 1;
  int length = 10;

  @override
  Future<PaginatedResult<Permission>> build() => LoadPermissions(
    ref.read(permissionRepositoryProvider),
  )(length: length, page: page);

  Future<void> setPageSize(int value) async {
    if (length == value) return;
    length = value;
    page = 1;
    state = await AsyncValue.guard(build);
  }

  Future<void> setPage(int value) async {
    if (page == value) return;
    page = value;
    state = await AsyncValue.guard(build);
  }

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
