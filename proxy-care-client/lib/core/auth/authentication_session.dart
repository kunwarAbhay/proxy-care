import '../network/access_token_provider.dart';
import 'authentication_state.dart';

/// The app's view of the signed-in session. The identity provider owns the
/// token lifecycle; this only reads it and asks for a refresh when the API
/// rejects a token.
abstract interface class AuthenticationSession implements AccessTokenProvider {
  AuthenticationState get currentState;

  /// Every state change, starting after [currentState].
  Stream<AuthenticationState> get authStateChanges;

  /// Null when signed out. Refreshes first if the token is about to expire.
  @override
  Future<String?> getAccessToken();

  /// Aligns [currentState] with the session restored at start-up. No refresh.
  Future<void> restoreSession();

  /// Throws [SessionRefreshException]. An invalid session becomes
  /// [SessionExpired] and its credentials are removed; a transient failure
  /// leaves the session as is.
  Future<void> refreshSession();

  /// Signs out locally, removes stored credentials and moves to
  /// [Unauthenticated]. Never throws.
  Future<void> invalidateSession();
}

final class SessionRefreshException implements Exception {
  const SessionRefreshException({required this.sessionInvalid, this.cause});

  /// True when the user must sign in again; false for transient failures
  /// such as no network.
  final bool sessionInvalid;

  /// The provider's error, for logs. Contains no tokens.
  final Object? cause;

  @override
  String toString() =>
      'SessionRefreshException(sessionInvalid: $sessionInvalid)';
}

/// Used when Supabase is not configured (dev build): always signed out.
final class UnconfiguredAuthenticationSession implements AuthenticationSession {
  const UnconfiguredAuthenticationSession();

  @override
  AuthenticationState get currentState => const Unauthenticated();

  @override
  Stream<AuthenticationState> get authStateChanges => const Stream.empty();

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> refreshSession() async =>
      throw const SessionRefreshException(sessionInvalid: true);

  @override
  Future<void> invalidateSession() async {}
}
