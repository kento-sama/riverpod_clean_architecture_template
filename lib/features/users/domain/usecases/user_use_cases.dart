import 'package:clean_riverpod/features/users/domain/entities/user.dart';
import 'package:clean_riverpod/features/users/domain/repositories/user_repository.dart';

class LoadUsers {
  const LoadUsers(this._repository);
  final UserRepository _repository;
  Future<List<User>> call() => _repository.list();
}

class CreateUser {
  const CreateUser(this._repository);
  final UserRepository _repository;
  Future<void> call(Map<String, Object?> values) => _repository.create(values);
}

class UpdateUser {
  const UpdateUser(this._repository);
  final UserRepository _repository;
  Future<void> call(String id, Map<String, Object?> values) =>
      _repository.update(id, values);
}

class DeleteUser {
  const DeleteUser(this._repository);
  final UserRepository _repository;
  Future<void> call(String id) => _repository.delete(id);
}
