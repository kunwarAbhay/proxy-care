/// Optional biometric unlock (not implemented). Only gates the UI; never
/// touches tokens. See AUTHENTICATION.md.
abstract interface class BiometricGate {
  Future<bool> isAvailable();

  /// [reason] is shown by the platform prompt.
  Future<BiometricResult> confirm({required String reason});
}

enum BiometricResult {
  confirmed,
  rejected,

  /// Biometrics are unavailable; the app continues without them.
  unavailable,
}

/// The MVP gate: biometrics are never required.
final class DisabledBiometricGate implements BiometricGate {
  const DisabledBiometricGate();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<BiometricResult> confirm({required String reason}) async =>
      BiometricResult.unavailable;
}
