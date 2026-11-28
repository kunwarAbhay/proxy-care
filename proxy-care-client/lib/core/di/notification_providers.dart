import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/authentication_state.dart';
import '../notifications/push_notifications.dart';
import 'auth_providers.dart';
import 'error_providers.dart';
import 'platform_providers.dart';
import 'router_providers.dart';

/// The push provider adapter. Unavailable until a provider is chosen
/// (backlog: push notifications); override it then.
final pushMessagingServiceProvider = Provider<PushMessagingService>(
  (ref) => const UnavailablePushMessagingService(),
);

/// Backend registration of push tokens. A no-op until the endpoint exists.
final deviceTokenRegistryProvider = Provider<DeviceTokenRegistry>(
  (ref) => const NoopDeviceTokenRegistry(),
);

/// Connects push notifications to the session and the router. Read once at
/// start-up (bootstrap).
final pushNotificationCoordinatorProvider =
    Provider<PushNotificationCoordinator>((ref) {
      final coordinator = PushNotificationCoordinator(
        messaging: ref.watch(pushMessagingServiceProvider),
        registry: ref.watch(deviceTokenRegistryProvider),
        platform: ref.watch(appPlatformProvider),
        open: (payload) =>
            ref.read(notificationNavigatorProvider).open(payload),
        reporter: ref.watch(errorReporterProvider),
      );
      ref.watch(sessionCleanupProvider).register('push', coordinator.signedOut);
      ref.listen(authenticationStateProvider, (previous, next) {
        if (next is Authenticated && previous is! Authenticated) {
          unawaited(coordinator.signedIn());
        }
      }, fireImmediately: true);
      unawaited(coordinator.start());
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });
