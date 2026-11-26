/// User administration data, keeping role grants separate from direct grants.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    required this.directPermissions,
  });

  final String id;
  final String name;
  final String email;
  final List<String> roles;
  final List<String> directPermissions;
}
