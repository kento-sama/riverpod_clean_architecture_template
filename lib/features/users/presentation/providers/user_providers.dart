import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/core/data/providers.dart';
import 'package:clean_riverpod/core/domain/entities/paginated_result.dart';
import 'package:clean_riverpod/features/users/data/datasources/user_remote_data_source.dart';
import 'package:clean_riverpod/features/users/data/repositories/user_repository_impl.dart';
import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/domain/repositories/user_repository.dart';
import 'package:clean_riverpod/features/users/domain/usecases/user_use_cases.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepositoryImpl(UserRemoteDataSource(ref.watch(dioProvider))),
);

final userControllerProvider =
    AsyncNotifierProvider<UserController, PaginatedResult<User>>(
      UserController.new,
    );

/// Owns the user list and refreshes it when user or relationship data changes.
class UserController extends AsyncNotifier<PaginatedResult<User>> {
  int page = 1;
  int length = 10;

  @override
  Future<PaginatedResult<User>> build() =>
      LoadUsers(ref.read(userRepositoryProvider))(length: length, page: page);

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
    await CreateUser(ref.read(userRepositoryProvider))(values);
    state = AsyncData(await build());
  }

  Future<void> updateUser(String id, Map<String, Object?> values) async {
    await UpdateUser(ref.read(userRepositoryProvider))(id, values);
    state = AsyncData(await build());
  }

  Future<void> assignRoles(String id, List<String> roles) async {
    await ref.read(userRepositoryProvider).assignRoles(id, roles);
    // Re-fetch server state after relationship updates.
    ref.invalidateSelf();
  }

  Future<void> unassignRoles(String id, List<String> roles) async {
    await ref.read(userRepositoryProvider).unassignRoles(id, roles);
    ref.invalidateSelf();
  }

  Future<void> grantPermissions(String id, List<String> permissions) async {
    await ref.read(userRepositoryProvider).grantPermissions(id, permissions);
    ref.invalidateSelf();
  }

  Future<void> revokePermissions(String id, List<String> permissions) async {
    await ref.read(userRepositoryProvider).revokePermissions(id, permissions);
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await DeleteUser(ref.read(userRepositoryProvider))(id);
    state = AsyncData(await build());
  }
}
