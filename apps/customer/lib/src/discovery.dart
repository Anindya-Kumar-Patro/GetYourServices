import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_shell/gys_shell.dart';

/// Service categories, in admin sort order (the first three are the home
/// shortcuts; see docs/sections/SECTION_3.md).
final categoriesProvider = FutureProvider<Result<List<CategoryItem>>>(
  (ref) => ref.watch(discoveryRepositoryProvider).categories(),
);

/// The area the customer is browsing: the profile's area, until they pick
/// or detect another (which is saved back to the profile).
final selectedAreaProvider = NotifierProvider<SelectedArea, int?>(SelectedArea.new);

class SelectedArea extends Notifier<int?> {
  @override
  int? build() => switch (ref.watch(profileProvider)) {
    AsyncData(value: Ok(value: final p)) => p.areaId,
    _ => null,
  };

  Future<void> choose(int areaId) async {
    if (state == areaId) return;
    state = areaId;
    await ref.read(accountRepositoryProvider).saveArea(areaId);
  }
}

/// What a shop list asks the server for.
typedef ShopQuery = ({int areaId, int? categoryId, String? query, ShopFilters filters});

final FutureProviderFamily<Result<List<ShopSummary>>, ShopQuery> shopsProvider =
    FutureProvider.family<Result<List<ShopSummary>>, ShopQuery>(
      (ref, q) => ref
          .watch(discoveryRepositoryProvider)
          .shops(areaId: q.areaId, categoryId: q.categoryId, query: q.query, filters: q.filters),
    );

/// Where "use my location" stands.
sealed class DetectState {
  const new();
}

final class DetectIdle extends DetectState {
  const new();
}

final class DetectRunning extends DetectState {
  const new();
}

/// Detected; the selected area is now [area].
final class DetectDone extends DetectState {
  const new(this.area);

  final AreaItem area;
}

final class DetectFailed extends DetectState {
  const new(this.problem);

  /// Null: a fix, but outside the city.
  final LocationProblem? problem;
}

final locationDetectorProvider = NotifierProvider<LocationDetector, DetectState>(LocationDetector.new);

class LocationDetector extends Notifier<DetectState> {
  bool _launchCheckDone = false;

  @override
  DetectState build() => const DetectIdle();

  /// Once per app launch, from the home screen: the first time ever, ask for
  /// permission; later, re-detect only if permission is already granted, so
  /// the app never nags.
  Future<void> onLaunch() async {
    if (_launchCheckDone) return;
    _launchCheckDone = true;
    final store = ref.read(locationPromptStoreProvider);
    final location = ref.read(locationServiceProvider);
    if (!await store.asked()) {
      await store.markAsked();
      await detect();
    } else if (await location.isGranted()) {
      await detect(quiet: true);
    }
  }

  /// [quiet]: a background re-detect; problems are not shown.
  Future<void> detect({bool quiet = false}) async {
    if (state is DetectRunning) return;
    state = const DetectRunning();
    final result = await ref.read(locationServiceProvider).approximatePosition();
    final areas = switch (await ref.read(areasProvider.future)) {
      Ok(:final value) => value,
      Err() => const <AreaItem>[],
    };
    switch (result) {
      case LocationFound(:final lat, :final lng):
        final area = nearestArea(areas, lat, lng);
        if (area == null) {
          state = quiet ? const DetectIdle() : const DetectFailed(null);
          return;
        }
        final changed = ref.read(selectedAreaProvider) != area.id;
        await ref.read(selectedAreaProvider.notifier).choose(area.id);
        state = changed || !quiet ? DetectDone(area) : const DetectIdle();
      case LocationMissing(:final problem):
        state = quiet ? const DetectIdle() : DetectFailed(problem);
    }
  }

  void dismiss() => state = const DetectIdle();
}
