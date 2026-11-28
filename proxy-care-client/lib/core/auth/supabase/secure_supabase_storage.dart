import 'package:supabase_flutter/supabase_flutter.dart';

import '../../error/error_reporter.dart';
import '../../security/secure_key_value_store.dart';

/// Secure-storage keys. The values are secrets; never log them.
abstract final class SupabaseStorageKeys {
  /// The whole serialized session, written by the SDK as one value.
  static const String session = 'proxycare.supabase.session';

  static const String pkcePrefix = 'proxycare.supabase.pkce.';
}

const String _storageErrorContext = 'secure-storage';

/// Reports a [SecureStorageException] (never the value) and rethrows it.
Future<T> _reportAndRethrowStorageFailure<T>(
  ErrorReporter errorReporter,
  Future<T> Function() operation,
) async {
  try {
    return await operation();
  } on SecureStorageException catch (error, stackTrace) {
    errorReporter.report(error, stackTrace, context: _storageErrorContext);
    rethrow;
  }
}

/// Supabase session [LocalStorage] over [SecureKeyValueStore], replacing the
/// SharedPreferences default.
///
/// A failed read is reported and treated as "no session". A failed write or
/// delete is reported and rethrown. There is no fallback store.
final class SecureSupabaseLocalStorage extends LocalStorage {
  const SecureSupabaseLocalStorage(
    this.secureStore, {
    required this.errorReporter,
  });

  final SecureKeyValueStore secureStore;
  final ErrorReporter errorReporter;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  /// Despite the SDK's name, returns the whole session string.
  @override
  Future<String?> accessToken() async {
    try {
      final value = await _reportAndRethrowStorageFailure(
        errorReporter,
        () => secureStore.read(SupabaseStorageKeys.session),
      );
      return value == null || value.isEmpty ? null : value;
    } on SecureStorageException {
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) =>
      _reportAndRethrowStorageFailure(
        errorReporter,
        () => secureStore.write(
          SupabaseStorageKeys.session,
          persistSessionString,
        ),
      );

  @override
  Future<void> removePersistedSession() => _reportAndRethrowStorageFailure(
    errorReporter,
    () => secureStore.delete(SupabaseStorageKeys.session),
  );
}

/// PKCE code-verifier storage over [SecureKeyValueStore]. Failures are
/// reported and rethrown so sign-in fails visibly.
final class SecureGotrueAsyncStorage extends GotrueAsyncStorage {
  const SecureGotrueAsyncStorage(
    this.secureStore, {
    required this.errorReporter,
  });

  final SecureKeyValueStore secureStore;
  final ErrorReporter errorReporter;

  static String _key(String key) => '${SupabaseStorageKeys.pkcePrefix}$key';

  @override
  Future<String?> getItem({required String key}) =>
      _reportAndRethrowStorageFailure(
        errorReporter,
        () => secureStore.read(_key(key)),
      );

  @override
  Future<void> setItem({required String key, required String value}) =>
      _reportAndRethrowStorageFailure(
        errorReporter,
        () => secureStore.write(_key(key), value),
      );

  @override
  Future<void> removeItem({required String key}) =>
      _reportAndRethrowStorageFailure(
        errorReporter,
        () => secureStore.delete(_key(key)),
      );
}
