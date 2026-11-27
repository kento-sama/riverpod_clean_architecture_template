import 'package:flutter_test/flutter_test.dart';
import 'package:clean_riverpod/features/auth/data/models/auth_user_model.dart';
import 'package:clean_riverpod/features/auth/data/models/two_factor_setup_model.dart';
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

    test('AuthUserModel reads the 2FA status', () {
      final model = AuthUserModel.fromJson({
        'id': 1,
        'name': 'Example User',
        'email': 'user@example.com',
        'permissions': [],
        'roles': [],
        'two_factor_enabled': true,
      });

      expect(model.twoFactorEnabled, isTrue);
    });

    test('TwoFactorSetupModel maps activation details', () {
      final model = TwoFactorSetupModel.fromJson({
        'secret': 'JBSWY3DPEHPK3PXP',
        'provisioning_uri':
            'otpauth://totp/Example:user@example.test?secret=ABC',
        'recovery_codes': ['code-one', 'code-two'],
      });

      expect(model.secret, 'JBSWY3DPEHPK3PXP');
      expect(model.provisioningUri, startsWith('otpauth://totp/'));
      expect(model.recoveryCodes, ['code-one', 'code-two']);
    });

    test('TwoFactorSetupModel rejects an incomplete setup response', () {
      expect(
        () => TwoFactorSetupModel.fromJson({'secret': 'JBSWY3DPEHPK3PXP'}),
        throwsFormatException,
      );
    });
  });
}
