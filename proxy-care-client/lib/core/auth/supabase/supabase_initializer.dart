import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/env.dart';
import '../../error/error_reporter.dart';
import '../../security/secure_key_value_store.dart';
import 'secure_supabase_storage.dart';

/// Initializes Supabase with secure storage in place before any session is
/// restored. Call only via `supabaseAuthClientProvider`.
///
/// Returns null when [env] has no Supabase settings (dev build).
Future<GoTrueClient?> initializeSupabase({
  required Env env,
  required SecureKeyValueStore secureStore,
  required ErrorReporter errorReporter,
}) async {
  final url = env.supabaseUrl;
  final key = env.supabasePublishableKey;
  if (url == null || key == null) return null;

  final supabase = await Supabase.initialize(
    url: url.toString(),
    publishableKey: key,
    // Session and PKCE verifiers use secure storage; other SDK defaults stay.
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureSupabaseLocalStorage(
        secureStore,
        errorReporter: errorReporter,
      ),
      pkceAsyncStorage: SecureGotrueAsyncStorage(
        secureStore,
        errorReporter: errorReporter,
      ),
    ),
    // SDK debug logs could include auth details.
    debug: false,
  );
  return supabase.client.auth;
}
