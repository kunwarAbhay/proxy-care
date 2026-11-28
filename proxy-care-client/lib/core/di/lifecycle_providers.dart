import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lifecycle/app_lifecycle.dart';
import 'app_lifecycle_controller.dart';

/// The app's lifecycle phase. Services `ref.listen` to it (for example to
/// pause work in the background) instead of observing widgets.
final appLifecyclePhaseProvider =
    NotifierProvider<AppLifecycleController, AppLifecyclePhase>(
      AppLifecycleController.new,
    );
