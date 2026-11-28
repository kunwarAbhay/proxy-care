import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../connectivity/connectivity_monitor.dart';

final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => PluginConnectivityMonitor.device(),
);

/// The current [ConnectivityStatus]: loading until first known, then
/// updated on every change. A network connection is not proof that the API
/// is reachable (see [ConnectivityStatus]).
final connectivityStatusProvider = StreamProvider<ConnectivityStatus>((
  ref,
) async* {
  final monitor = ref.watch(connectivityMonitorProvider);
  yield await monitor.current();
  yield* monitor.changes;
});
