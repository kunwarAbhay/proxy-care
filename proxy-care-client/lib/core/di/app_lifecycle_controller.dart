import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lifecycle/app_lifecycle.dart';

/// Follows Flutter's [AppLifecycleListener]. Requires an initialized
/// binding.
final class AppLifecycleController extends Notifier<AppLifecyclePhase> {
  @override
  AppLifecyclePhase build() {
    final listener = AppLifecycleListener(
      onStateChange: (lifecycle) => state = phaseOf(lifecycle),
    );
    ref.onDispose(listener.dispose);
    return phaseOf(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
  }
}
