import 'authorization/authorization.dart';

/// Pure Dart, free of identity-provider types.
sealed class AuthenticationState {
  const AuthenticationState();

  bool get isAuthenticated => this is Authenticated;
}

/// Start-up: the persisted session has not been checked yet.
final class AuthenticationInitializing extends AuthenticationState {
  const AuthenticationInitializing();
}

final class Authenticated extends AuthenticationState {
  const Authenticated({required this.user, required this.expiresAt});

  final AuthenticatedUser user;

  /// When the access token expires; the provider renews it before then.
  final DateTime expiresAt;
}

/// Never signed in, or signed out on purpose.
final class Unauthenticated extends AuthenticationState {
  const Unauthenticated();
}

/// The session ended without the user asking; they must sign in again.
final class SessionExpired extends AuthenticationState {
  const SessionExpired();
}

final class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.phone,
    this.roles = const {},
  });

  /// The JWT `sub`.
  final String id;

  final String phone;

  /// UI hints only; from server-controlled claims, never user metadata.
  final Set<Role> roles;

  @override
  bool operator ==(Object other) =>
      other is AuthenticatedUser &&
      other.id == id &&
      other.phone == phone &&
      other.roles.length == roles.length &&
      other.roles.containsAll(roles);

  @override
  int get hashCode => Object.hash(
    id,
    phone,
    Object.hashAllUnordered(roles),
  );

  /// Omits the phone number (PII).
  @override
  String toString() => 'AuthenticatedUser($id)';
}
