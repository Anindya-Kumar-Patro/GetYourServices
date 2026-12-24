import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart' show AppMotion;
import 'package:package_info_plus/package_info_plus.dart';

/// Where the app goes once start-up work is done.
sealed class StartupResult {
  const new();
}

/// Carry on. [languageCode] is null until the person picks one.
final class StartupReady extends StartupResult {
  const new({this.languageCode});

  final String? languageCode;
}

/// `app_config.maintenance_mode`, or the backend is unreachable while the
/// phone is online (e.g. a paused Supabase project).
final class StartupMaintenance extends StartupResult {
  const new();
}

/// This build is older than `app_config.min_version`.
final class StartupUpdateRequired extends StartupResult {
  const new();
}

/// Build-time config is missing or invalid: a developer problem, never a
/// release state (CI builds always pass the env file).
final class StartupConfigError extends StartupResult {
  const new(this.message);

  final String message;
}

// Each step is its own provider so tests and previews can override it.

final appConfigResultProvider = Provider<Result<AppConfig>>((ref) => AppConfig.fromEnvironment());

final supabaseReadyProvider = FutureProvider<void>((ref) async {
  final config = ref.watch(appConfigResultProvider).valueOrNull;
  if (config != null) await initSupabase(config);
});

final appVersionProvider = FutureProvider<String>((ref) async => (await PackageInfo.fromPlatform()).version);

final remoteAppConfigProvider = FutureProvider<Result<RemoteAppConfig>>(
  (ref) => ref.watch(remoteAppConfigRepositoryProvider).fetch(),
);

/// Which kinds of shop the apps show (salons only for now). Until the
/// server answers: salons.
final visibleVerticalsProvider = Provider<List<String>>(
  (ref) => ref.watch(remoteAppConfigProvider).value?.valueOrNull?.visibleVerticals ?? const ['beauty'],
);

/// How long the splash shows at least, so it reads as a moment rather than
/// a flicker. Zero in tests.
final minimumSplashProvider = Provider<Duration>((ref) => AppMotion.splashMinimum);

final startupProvider = FutureProvider<StartupResult>((ref) async {
  final minimum = Future<void>.delayed(ref.watch(minimumSplashProvider));
  final result = await _decide(ref);
  await minimum;
  Log.info('startup', {'status': result.runtimeType.toString()});
  return result;
});

Future<StartupResult> _decide(Ref ref) async {
  final config = ref.watch(appConfigResultProvider);
  if (config case Err(:final failure)) {
    return StartupConfigError(failure.debugMessage ?? 'invalid build config');
  }
  await ref.watch(supabaseReadyProvider.future);
  final language = await ref.watch(languagePreferenceProvider).read();
  final remote = await ref.watch(remoteAppConfigProvider.future);

  switch (remote) {
    case Ok(value: final cfg):
      if (cfg.maintenanceMode) return const StartupMaintenance();
      final version = await ref.watch(appVersionProvider.future);
      if (compareVersions(version, cfg.minVersion) < 0) return const StartupUpdateRequired();
    case Err(failure: NetworkFailure()):
      // The phone is offline: let people in to see saved details; the
      // offline banner explains. The check runs again next launch.
      break;
    case Err():
      // Online but the backend failed (paused project, outage).
      return const StartupMaintenance();
  }
  return StartupReady(languageCode: language);
}
