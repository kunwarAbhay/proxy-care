import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../error/error_reporter.dart';
import '../authentication_session.dart';
import '../authentication_state.dart';
import '../authorization/authorization.dart';
import 'secure_supabase_storage.dart';

/// Reads roles from server-controlled claims. The claim is not agreed with
/// the backend yet, so the default reads none. Never use `user_metadata`.
typedef RoleReader = Set<Role> Function(Map<String, dynamic> appMetadata);

Set<Role> _noRoles(Map<String, dynamic> appMetadata) => const {};

/// [AuthenticationSession] over [GoTrueClient]. The SDK persists, restores
/// and refreshes the session; this class only maps its events to
/// [AuthenticationState]s and forwards explicit requests.
final class SupabaseAuthenticationSession implements AuthenticationSession {
  SupabaseAuthenticationSession({
    required this.authClient,
    required this.localStorage,
    required this.errorReporter,
    this.roleReader = _noRoles,
  });

  final GoTrueClient authClient;
  final SecureSupabaseLocalStorage localStorage;
  final ErrorReporter errorReporter;
  final RoleReader roleReader;

  final StreamController<AuthenticationState> _changes =
      StreamController.broadcast();
  StreamSubscription<AuthState>? _subscription;
  AuthenticationState _state = const AuthenticationInitializing();

  @override
  AuthenticationState get currentState => _state;

  @override
  Stream<AuthenticationState> get authStateChanges => _changes.stream;

  /// Call once. The SDK replays its latest event, so none is missed.
  void start() {
    _subscription ??= authClient.onAuthStateChange.listen(
      _onAuthState,
      onError: _onAuthError,
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _changes.close();
  }

  @override
  Future<String?> getAccessToken() async {
    final session = authClient.currentSession;
    if (session == null) return null;
    if (session.isExpired) {
      // On a transient failure keep the old token and let the API decide.
      try {
        await refreshSession();
      } on SessionRefreshException catch (error) {
        if (error.sessionInvalid) return null;
      }
      return authClient.currentSession?.accessToken ?? session.accessToken;
    }
    return session.accessToken;
  }

  @override
  Future<void> restoreSession() async {
    // Supabase.initialize already loaded the session.
    if (_state is AuthenticationInitializing) {
      _setState(_stateFor(authClient.currentSession));
    }
  }

  @override
  Future<void> refreshSession() async {
    try {
      await authClient.refreshSession();
    } on AuthSessionMissingException catch (error) {
      await _expire();
      throw SessionRefreshException(sessionInvalid: true, cause: error);
    } on AuthRetryableFetchException catch (error) {
      throw SessionRefreshException(sessionInvalid: false, cause: error);
    } on AuthException catch (error) {
      // Refresh token rejected: the SDK signed out; sync state and storage.
      await _expire();
      throw SessionRefreshException(sessionInvalid: true, cause: error);
    } on Object catch (error) {
      // Unexpected failures are treated as transient.
      throw SessionRefreshException(sessionInvalid: false, cause: error);
    }
  }

  @override
  Future<void> invalidateSession() async {
    try {
      await authClient.signOut(scope: SignOutScope.local);
    } on Object catch (error, stackTrace) {
      errorReporter.report(error, stackTrace, context: 'auth');
    }
    await _clearStoredCredentials();
    _setState(const Unauthenticated());
  }

  void _onAuthState(AuthState data) {
    final next = switch (data.event) {
      AuthChangeEvent.signedOut => switch (data.signOutReason) {
        SignOutReason.sessionExpired ||
        SignOutReason.sessionMissing => const SessionExpired(),
        _ => const Unauthenticated(),
      },
      // Every other event: the state follows the session it carries.
      _ => _stateFor(data.session),
    };
    if (next is SessionExpired) unawaited(_clearStoredCredentials());
    _setState(next);
  }

  void _onAuthError(Object error, StackTrace stackTrace) {
    // The session is kept on retryable failures; an invalid one is followed
    // by a signedOut event.
    errorReporter.report(error, stackTrace, context: 'auth');
    if (_state is AuthenticationInitializing) {
      _setState(_stateFor(authClient.currentSession));
    }
  }

  Future<void> _expire() async {
    await _clearStoredCredentials();
    _setState(const SessionExpired());
  }

  Future<void> _clearStoredCredentials() async {
    try {
      await localStorage.removePersistedSession();
    } on Object {
      // The storage adapter already reported it.
    }
  }

  AuthenticationState _stateFor(Session? session) {
    if (session == null) return const Unauthenticated();
    final user = session.user;
    final phone = user.phone;
    final expiresAt = _expiry(session);
    if (phone == null || phone.isEmpty || expiresAt == null) {
      return const Unauthenticated();
    }
    return Authenticated(
      user: AuthenticatedUser(
        id: user.id,
        phone: phone,
        roles: roleReader(user.appMetadata),
      ),
      expiresAt: expiresAt,
    );
  }

  static DateTime? _expiry(Session? session) {
    final seconds = session?.expiresAt;
    return seconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
  }

  void _setState(AuthenticationState next) {
    if (_sameState(_state, next)) return;
    _state = next;
    if (!_changes.isClosed) _changes.add(next);
  }

  static bool _sameState(AuthenticationState a, AuthenticationState b) =>
      switch ((a, b)) {
        (
          Authenticated(user: final u1, expiresAt: final e1),
          Authenticated(user: final u2, expiresAt: final e2),
        ) =>
          u1 == u2 && e1 == e2,
        _ => a.runtimeType == b.runtimeType,
      };
}
