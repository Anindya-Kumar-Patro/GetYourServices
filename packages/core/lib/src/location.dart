import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:gys_core/src/account.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why there is no position.
enum LocationProblem {
  /// The person said no this time (we may ask again later).
  denied,

  /// "Don't ask again": only the system settings can change it.
  deniedForever,

  /// Location is switched off on the phone.
  serviceOff,

  /// No fix in time, or the platform failed.
  unavailable,

  /// Only an approximate position: "Precise location" is off, or the fix is
  /// too rough to mark a shop (partner app).
  imprecise,
}

/// A coarse position, or why there is none. Coordinates stay in memory: the
/// app only keeps the nearest *area* (privacy, docs/sections/SECTION_3.md).
sealed class LocationResult {
  const new();
}

final class LocationFound extends LocationResult {
  const new(this.lat, this.lng);

  final double lat;
  final double lng;

  @override
  String toString() => 'LocationFound(…)'; // never log coordinates
}

final class LocationMissing extends LocationResult {
  const new(this.problem);

  final LocationProblem problem;
}

/// Asks for (coarse) location permission when needed and returns a fix.
abstract interface class LocationService {
  /// Asks for permission when it has not been decided yet.
  Future<LocationResult> approximatePosition();

  /// A fix good enough to mark a shop's door (≤ [precisePositionMaxError]),
  /// for "I'm at the shop". Partner app only (needs fine location).
  Future<LocationResult> precisePosition();

  /// Whether permission is already granted (never prompts).
  Future<bool> isGranted();
  Future<void> openSettings(LocationProblem problem);
}

/// Worst accuracy (metres) accepted for a shop's spot.
const precisePositionMaxError = 100.0;

/// Remembers that the app has asked for location once, so it never nags:
/// later launches re-detect only when permission is already granted.
class LocationPromptStore {
  new(this._prefs);

  static const _key = 'location_prompted';
  final SharedPreferencesAsync _prefs;

  Future<bool> asked() async => await _prefs.getBool(_key) ?? false;
  Future<void> markAsked() => _prefs.setBool(_key, true);
}

final locationPromptStoreProvider = Provider<LocationPromptStore>(
  (ref) => LocationPromptStore(SharedPreferencesAsync()),
);

/// Android: `geolocator_android` through the platform interface (the
/// `geolocator` umbrella package conflicts with `connectivity_plus` over a
/// Linux-only dependency; see docs/DECISIONS.md).
class DeviceLocationService implements LocationService {
  const new();

  static const _timeout = Duration(seconds: 12);

  GeolocatorPlatform get _geo => GeolocatorPlatform.instance;

  @override
  Future<LocationResult> approximatePosition() async {
    try {
      if (!await _geo.isLocationServiceEnabled()) return const LocationMissing(LocationProblem.serviceOff);
      var permission = await _geo.checkPermission();
      if (permission == LocationPermission.denied) permission = await _geo.requestPermission();
      switch (permission) {
        case LocationPermission.denied || LocationPermission.unableToDetermine:
          return const LocationMissing(LocationProblem.denied);
        case LocationPermission.deniedForever:
          return const LocationMissing(LocationProblem.deniedForever);
        case LocationPermission.whileInUse || LocationPermission.always:
          break;
      }
      // A recent cached fix is plenty for "which area am I in".
      final last = await _geo.getLastKnownPosition();
      if (last != null && DateTime.now().difference(last.timestamp) < const Duration(minutes: 10)) {
        return LocationFound(last.latitude, last.longitude);
      }
      final p = await _geo.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: _timeout),
      );
      return LocationFound(p.latitude, p.longitude);
    } on Object {
      return const LocationMissing(LocationProblem.unavailable);
    }
  }

  @override
  Future<LocationResult> precisePosition() async {
    try {
      if (!await _geo.isLocationServiceEnabled()) return const LocationMissing(LocationProblem.serviceOff);
      var permission = await _geo.checkPermission();
      if (permission == LocationPermission.denied) permission = await _geo.requestPermission();
      switch (permission) {
        case LocationPermission.denied || LocationPermission.unableToDetermine:
          return const LocationMissing(LocationProblem.denied);
        case LocationPermission.deniedForever:
          return const LocationMissing(LocationProblem.deniedForever);
        case LocationPermission.whileInUse || LocationPermission.always:
          break;
      }
      // Android 12+: the person may have allowed only "approximate".
      if (await _geo.getLocationAccuracy() == LocationAccuracyStatus.reduced) {
        return const LocationMissing(LocationProblem.imprecise);
      }
      final p = await _geo.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)),
      );
      if (p.accuracy > precisePositionMaxError) return const LocationMissing(LocationProblem.imprecise);
      return LocationFound(p.latitude, p.longitude);
    } on Object {
      return const LocationMissing(LocationProblem.unavailable);
    }
  }

  @override
  Future<bool> isGranted() async {
    try {
      final p = await _geo.checkPermission();
      return p == LocationPermission.whileInUse || p == LocationPermission.always;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    try {
      if (problem == LocationProblem.serviceOff) {
        await _geo.openLocationSettings();
      } else {
        await _geo.openAppSettings();
      }
    } on Object {
      // Nothing more we can do.
    }
  }
}

final locationServiceProvider = Provider<LocationService>((ref) => const DeviceLocationService());

/// Great-circle distance in metres (same formula as `public.distance_m`).
double distanceMetres(double lat1, double lng1, double lat2, double lng2) {
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * 6371000 * math.asin(math.sqrt(a));
}

/// The area whose centre is closest to ([lat], [lng]), if it is within
/// [maxMetres] (otherwise the person is outside the cities we serve; Cuttack is
/// ~12 km from Patia, every part of Bhubaneswar is within a few km of a centre).
AreaItem? nearestArea(List<AreaItem> areas, double lat, double lng, {double maxMetres = 8000}) {
  AreaItem? best;
  var bestD = double.infinity;
  for (final a in areas) {
    final aLat = a.lat;
    final aLng = a.lng;
    if (aLat == null || aLng == null) continue;
    final d = distanceMetres(lat, lng, aLat, aLng);
    if (d < bestD) {
      bestD = d;
      best = a;
    }
  }
  return bestD <= maxMetres ? best : null;
}
