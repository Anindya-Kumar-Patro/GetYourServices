import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Swappable in tests.
final connectivityPluginProvider = Provider<Connectivity>((ref) => Connectivity());

/// True while the phone has any network (Wi-Fi, mobile data, ethernet).
///
/// This is "has a network", not "the internet works": a captive Wi-Fi
/// portal reads as online. Treat it as a hint for the OfflineBanner and
/// keep relying on request failures (NetworkFailure) for the truth.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final plugin = ref.watch(connectivityPluginProvider);
  bool online(List<ConnectivityResult> r) => r.any((c) => c != ConnectivityResult.none);
  yield online(await plugin.checkConnectivity());
  yield* plugin.onConnectivityChanged.map(online).distinct();
});
