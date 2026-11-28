import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';
import '../logging/app_logger.dart';
import '../logging/package_app_logger.dart';
import '../observability/analytics_service.dart';
import '../observability/performance_monitor.dart';
import 'config_providers.dart';

/// Application logger, at the level the environment allows
/// (`logLevelFor`); error text only in development. Sensitive data is
/// redacted before writing.
///
/// Lives for the whole app and is closed when the container is disposed.
final loggerProvider = Provider<AppLogger>((ref) {
  final env = ref.watch(envProvider);
  final logger = PackageAppLogger(
    minimumLevel: logLevelFor(env),
    includeErrorDetails: env.environment == AppEnvironment.development,
  );
  ref.onDispose(logger.close);
  return logger;
});

/// The analytics vendor adapter. A no-op until a vendor is chosen; override
/// it then. Features use [analyticsServiceProvider], never this.
final analyticsAdapterProvider = Provider<AnalyticsService>(
  (ref) => const NoopAnalyticsService(),
);

/// Product analytics for features: every event is filtered
/// ([FilteringAnalyticsService]) before reaching the adapter.
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => FilteringAnalyticsService(ref.watch(analyticsAdapterProvider)),
);

/// Performance tracing. A no-op until a vendor is chosen; override it then.
final performanceMonitorProvider = Provider<PerformanceMonitor>(
  (ref) => const NoopPerformanceMonitor(),
);
