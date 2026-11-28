import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/authentication_state.dart';
import 'auth_providers.dart';

/// Mirrors [AuthenticationSession.authStateChanges]. State transitions are
/// decided in one place, the session; this only exposes them to widgets
/// and cancels its subscription when the provider is disposed.
class AuthenticationStateController extends Notifier<AuthenticationState> {
  @override
  AuthenticationState build() {
    final session = ref.watch(authenticationSessionProvider);
    final subscription = session.authStateChanges.listen(
      (next) => state = next,
    );
    ref.onDispose(subscription.cancel);
    return session.currentState;
  }
}
