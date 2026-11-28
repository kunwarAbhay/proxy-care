import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_variant.dart';
import '../config/env.dart';

// Conventions (see ARCHITECTURE.md, "Dependency injection"):
// * Providers are top-level `final` variables named `<thing>Provider`.
// * A provider's type is the abstraction callers need (for example
//   `ErrorReporter`), not the implementation class.
// * Resources that hold handles are closed with `ref.onDispose`.
// * Feature providers live in `features/<feature>/<feature>_providers.dart`.

/// The validated build configuration.
///
/// Has no default value: `createAppContainer` overrides it with the `Env`
/// read at start-up, and tests override it with a fixture. Reading it
/// without an override is a wiring bug.
final envProvider = Provider<Env>(
  (ref) => throw UnimplementedError(
    'envProvider has no default; override it (see createAppContainer).',
  ),
);

/// Which app this build is (User or Caretaker).
///
/// Has no default value: `createAppContainer` overrides it with the
/// `AppVariant` read at start-up, and tests override it with the variant
/// they need.
/// Reading it without an override is a wiring bug.
final appVariantProvider = Provider<AppVariant>(
  (ref) => throw UnimplementedError(
    'appVariantProvider has no default; override it (see createAppContainer).',
  ),
);
