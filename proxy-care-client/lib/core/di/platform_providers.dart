import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../formatting/india_display_formatters.dart';
import '../platform/app_platform.dart';

/// The platform of this build.
final appPlatformProvider = Provider<AppPlatform>((ref) => AppPlatform.current);

/// Date, number and amount formatting (requires
/// `IndiaDisplayFormatters.initialize`, done in bootstrap).
final displayFormattersProvider = Provider<IndiaDisplayFormatters>(
  (ref) => IndiaDisplayFormatters(),
);
