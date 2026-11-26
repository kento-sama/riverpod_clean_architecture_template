import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/core/data/providers.dart';
import 'package:clean_riverpod/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:clean_riverpod/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:clean_riverpod/features/auth/domain/repositories/auth_repository.dart';
import 'package:clean_riverpod/features/auth/domain/usecases/auth_use_cases.dart';
import 'package:clean_riverpod/features/auth/domain/entities/auth_user.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(dioProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(tokenStorageProvider),
  ),
);

final restoreSessionProvider = Provider<RestoreSession>(
  (ref) => RestoreSession(ref.watch(authRepositoryProvider)),
);
final loginProvider = Provider<Login>(
  (ref) => Login(ref.watch(authRepositoryProvider)),
);
final signupProvider = Provider<Signup>(
  (ref) => Signup(ref.watch(authRepositoryProvider)),
);
final logoutProvider = Provider<Logout>(
  (ref) => Logout(ref.watch(authRepositoryProvider)),
);

/// AsyncNotifier represents the session lifecycle for the whole application.
/// Its AsyncValue also gives routing and forms a shared loading/error state.
final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  // Restore a saved session once when the notifier is first created.
  Future<AuthUser?> build() => ref.read(restoreSessionProvider)();

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    try {
      state = AsyncData(await ref.read(loginProvider)(email, password));
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      state = AsyncData(
        await ref.read(signupProvider)(
          name: name,
          email: email,
          password: password,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await ref.read(logoutProvider)();
    } finally {
      state = const AsyncData(null);
    }
  }
}
