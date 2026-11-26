import 'package:flutter_test/flutter_test.dart';
import 'package:clean_riverpod/features/auth/data/models/auth_user_model.dart';
import 'package:clean_riverpod/features/permissions/data/models/permission_model.dart';
import 'package:clean_riverpod/features/roles/data/models/role_model.dart';
import 'package:clean_riverpod/features/users/data/models/user_model.dart';

void main() {
  group('API data models', () {
    test('UserModel separates roles and direct permissions', () {
      final model = UserModel.fromJson({
        'id': 42,
        'name': 'Ada',
        'email': 'ada@example.com',
        'roles': [
          {'name': 'admin'},
        ],
        'direct_permissions': ['users.view'],
      });

      expect(model.id, '42');
      expect(model.roles, ['admin']);
      expect(model.directPermissions, ['users.view']);
    });

    test('UserModel rejects incomplete relationship data', () {
      expect(
        () => UserModel.fromJson({
          'id': 42,
          'name': 'Ada',
          'email': 'ada@example.com',
          'roles': [],
        }),
        throwsFormatException,
      );
    });

    test('RoleModel maps assigned permissions', () {
      final model = RoleModel.fromJson({
        'id': '7',
        'name': 'Manager',
        'permissions': [
          {'name': 'users.view'},
          {'name': 'users.update'},
        ],
      });

      expect(model.permissions, ['users.view', 'users.update']);
    });

    test('RoleModel rejects missing permission relationships', () {
      expect(
        () => RoleModel.fromJson({'id': '7', 'name': 'Manager'}),
        throwsFormatException,
      );
    });

    test('PermissionModel maps the API field name', () {
      final model = PermissionModel.fromJson({
        'id': 9,
        'name': 'users.view',
        'guard_name': 'web',
      });

      expect(model.id, '9');
      expect(model.guardName, 'web');
    });

    test('AuthUserModel grants superadmin access', () {
      final model = AuthUserModel.fromJson({
        'id': 1,
        'name': 'Root',
        'email': 'root@example.com',
        'permissions': [],
        'roles': [
          {'name': 'superadmin'},
        ],
      });

      expect(model.canAccess('users.delete'), isTrue);
    });
  });
}
