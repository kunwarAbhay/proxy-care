import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/authentication_session.dart';
import '../auth/authentication_state.dart';
import '../auth/authorization/authorization.dart';
import '../auth/biometric_gate.dart';
import '../auth/supabase/secure_supabase_storage.dart';
import '../auth/supabase/supabase_authentication_session.dart';
import '../auth/supabase/supabase_initializer.dart';
import '../security/secure_key_value_store.dart';
import '../security/session_cleanup.dart';
import 'authentication_state_controller.dart';
import 'config_providers.dart';
import 'error_providers.dart';

// Authentication providers. Supabase types appear only here and in
// core/auth/supabase; everything else uses AuthenticationSession and
// AuthenticationState.

/// The secure store for credentials.
final secureKeyValueStoreProvider = Provider<SecureKeyValueStore>(
  (ref) => FlutterSecureKeyValueStore(),
);

/// Initializes Supabase (once) and yields its auth client, or null when the
/// environment has no Supabase settings. Bootstrap awaits it before the
/// first frame; it is the only place Supabase is initialized.
final supabaseAuthClientProvider = FutureProvider<GoTrueClient?>(
  (ref) => initializeSupabase(
    env: ref.watch(envProvider),
    secureStore: ref.watch(secureKeyValueStoreProvider),
    errorReporter: ref.watch(errorReporterProvider),
  ),
);

/// The app's authentication session. Requires [supabaseAuthClientProvider]
/// to have completed (bootstrap guarantees it).
final authenticationSessionProvider = Provider<AuthenticationSession>((ref) {
  final auth = ref.watch(supabaseAuthClientProvider).requireValue;
  if (auth == null) return const UnconfiguredAuthenticationSession();

  final errorReporter = ref.watch(errorReporterProvider);
  final session = SupabaseAuthenticationSession(
    authClient: auth,
    localStorage: SecureSupabaseLocalStorage(
      ref.watch(secureKeyValueStoreProvider),
      errorReporter: errorReporter,
    ),
    errorReporter: errorReporter,
  )..start();
  ref.onDispose(session.dispose);
  return session;
});

/// The current authentication state, kept in sync with the session.
final authenticationStateProvider =
    NotifierProvider<AuthenticationStateController, AuthenticationState>(
      AuthenticationStateController.new,
    );

/// Tasks that clear per-user data when the session ends. Runs them when
/// the authentication state leaves `Authenticated`. Read once at start-up
/// (bootstrap) so it follows the session from the beginning.
final sessionCleanupProvider = Provider<SessionCleanup>((ref) {
  final cleanup = SessionCleanup(ref.watch(errorReporterProvider));
  ref.listen(authenticationStateProvider, (previous, next) {
    if (previous is Authenticated && next is! Authenticated) {
      unawaited(cleanup.run());
    }
  });
  return cleanup;
});

/// Client-side permission checks (UI hints only; the API enforces access).
/// MVP: the policy is empty, so no role is granted any permission yet.
final authorizationServiceProvider = Provider<AuthorizationService>(
  (ref) => const AuthorizationService(RolePermissionPolicy({})),
);

/// Optional biometric unlock; disabled in the MVP.
final biometricGateProvider = Provider<BiometricGate>(
  (ref) => const DisabledBiometricGate(),
);
