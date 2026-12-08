import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'location_source.dart';
import 'user_fix.dart';

/// Real device location through `geolocator`, foreground only ("while in
/// use"). Nothing is sent anywhere.
class GeolocatorSource implements LocationSource {
  GeolocatorSource({GeolocatorApi? api}) : _api = api ?? const GeolocatorApi();

  final GeolocatorApi _api;

  @override
  Future<LocationAvailability> check() async {
    if (!await _api.isLocationServiceEnabled()) {
      return LocationAvailability.serviceDisabled;
    }
    return _availability(await _api.checkPermission());
  }

  @override
  Future<LocationAvailability> request() async {
    if (!await _api.isLocationServiceEnabled()) {
      return LocationAvailability.serviceDisabled;
    }
    var permission = await _api.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _api.requestPermission();
    }
    return _availability(permission);
  }

  @override
  Stream<UserFix> watch() => _api.positionStream().map(fixFromPosition);

  static LocationAvailability _availability(LocationPermission p) =>
      switch (p) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationAvailability.ready,
        LocationPermission.deniedForever => LocationAvailability.deniedForever,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine => LocationAvailability.denied,
      };

  /// Platforms report unknown speed/heading as negative values (iOS) or 0
  /// with a 0 accuracy (Android); both become `null`.
  static UserFix fixFromPosition(Position p) => UserFix(
    lat: p.latitude,
    lon: p.longitude,
    accuracy: p.accuracy,
    timestamp: p.timestamp,
    speed: p.speed < 0 ? null : p.speed,
    heading: p.heading < 0 || (p.heading == 0 && p.headingAccuracy <= 0)
        ? null
        : p.heading,
  );
}

/// Thin wrapper over the static `Geolocator` API so tests can mock it.
class GeolocatorApi {
  const GeolocatorApi();

  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  Stream<Position> positionStream() =>
      Geolocator.getPositionStream(locationSettings: locationSettings());

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// About one fix per second while walking; nothing runs in the background.
  ///
  /// On Android, Google Play services may ask the user to turn on its
  /// "Location Accuracy" when that phone setting is off. That dialog belongs
  /// to the phone, not to this app, and GPS works either way.
  static LocationSettings locationSettings() => kIsWeb
      ? const LocationSettings()
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => AndroidSettings(
            intervalDuration: const Duration(seconds: 1),
          ),
          TargetPlatform.iOS => AppleSettings(
            activityType: ActivityType.fitness,
            pauseLocationUpdatesAutomatically: false,
          ),
          _ => const LocationSettings(),
        };
}
