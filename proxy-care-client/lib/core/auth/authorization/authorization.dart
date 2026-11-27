/// Client-side authorization primitives.
/// **Not a security boundary.** These only decide what the UI offers.
library;

final class Role {
  const Role(this.name);

  static const user = Role('USER');

  static const caretaker = Role('CARETAKER');

  final String name;

  @override
  bool operator ==(Object other) => other is Role && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'Role($name)';
}

final class Permission {
  const Permission(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is Permission && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'Permission($name)';
}

sealed class AuthorizationDecision {
  const AuthorizationDecision();

  bool get isAllowed => this is Allowed;
}

final class Allowed extends AuthorizationDecision {
  const Allowed();
}

enum DenialReason {
  unauthenticated,
  missingPermission,
}

final class Denied extends AuthorizationDecision {
  const Denied(this.reason);
  final DenialReason reason;
}

abstract interface class PermissionEvaluator {
  bool grants(Set<Role> roles, Permission permission);
}

/// Fixed role → permissions table; unlisted roles grant nothing.
final class RolePermissionPolicy implements PermissionEvaluator {
  const RolePermissionPolicy(this.grantsByRole);

  final Map<Role, Set<Permission>> grantsByRole;

  @override
  bool grants(Set<Role> roles, Permission permission) => roles.any(
    (role) => grantsByRole[role]?.contains(permission) ?? false,
  );
}

final class AuthorizationService {
  const AuthorizationService(this.permissionEvaluator);

  final PermissionEvaluator permissionEvaluator;

  /// [roles] is null when nobody is signed in.
  AuthorizationDecision decide(Set<Role>? roles, Permission permission) {
    if (roles == null) return const Denied(DenialReason.unauthenticated);
    return permissionEvaluator.grants(roles, permission)
        ? const Allowed()
        : const Denied(DenialReason.missingPermission);
  }
}
