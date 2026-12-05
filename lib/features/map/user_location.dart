import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo_transform.dart';
import '../../core/location/geolocator_source.dart';
import '../../core/location/gpx.dart';
import '../../core/location/location_source.dart';
import '../../core/location/simulated_sources.dart';
import '../../core/location/track_replay.dart';
import '../../core/location/user_fix.dart';
import '../../core/utils/no_retry.dart';
import 'georef.dart';

enum LocationSourceKind { gps, gpxReplay, manualTap }

/// Where positions come from and how they are processed. The simulated
/// sources are picked in the debug panel.
class LocationSettings {
  const LocationSettings({
    this.kind = LocationSourceKind.gps,
    this.route,
    this.speed = 1,
    this.snapToTrails = true,
  });

  final LocationSourceKind kind;

  /// GPX asset replayed by [LocationSourceKind.gpxReplay]; `null` = first.
  final String? route;

  /// Replay speed factor (1x, 5x, 20x).
  final double speed;
  final bool snapToTrails;

  LocationSettings copyWith({
    LocationSourceKind? kind,
    String? route,
    double? speed,
    bool? snapToTrails,
  }) => LocationSettings(
    kind: kind ?? this.kind,
    route: route ?? this.route,
    speed: speed ?? this.speed,
    snapToTrails: snapToTrails ?? this.snapToTrails,
  );
}

class LocationSettingsNotifier extends Notifier<LocationSettings> {
  @override
  LocationSettings build() => const LocationSettings();

  // ignore: use_setters_to_change_properties
  void update(LocationSettings settings) => state = settings;
}

final locationSettingsProvider =
    NotifierProvider<LocationSettingsNotifier, LocationSettings>(
      LocationSettingsNotifier.new,
    );

const simRoutesDir = 'assets/data/sim_routes/';

/// Bundled GPX routes for the replay source.
final simRoutesProvider = FutureProvider<List<String>>((ref) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return manifest
      .listAssets()
      .where((a) => a.startsWith(simRoutesDir) && a.endsWith('.gpx'))
      .toList()
    ..sort();
}, retry: noRetry);

/// The active [LocationSource], rebuilt when the settings change.
final locationSourceProvider = FutureProvider<LocationSource>((ref) async {
  final settings = ref.watch(locationSettingsProvider);
  switch (settings.kind) {
    case LocationSourceKind.gps:
      return GeolocatorSource();
    case LocationSourceKind.manualTap:
      final source = ManualTapSource();
      ref.onDispose(source.dispose);
      return source;
    case LocationSourceKind.gpxReplay:
      final route =
          settings.route ?? (await ref.watch(simRoutesProvider.future)).first;
      final points = parseGpx(await rootBundle.loadString(route));
      return GpxReplaySource(TrackReplay(points), speed: settings.speed);
  }
}, retry: noRetry);

/// Whether the user switched location on (it is off until they ask).
class LocationEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void set(bool enabled) => state = enabled;
}

final locationEnabledProvider = NotifierProvider<LocationEnabledNotifier, bool>(
  LocationEnabledNotifier.new,
);

/// Raw location state: availability of the source and the latest fix.
class UserLocationState {
  const UserLocationState({this.enabled = false, this.availability, this.fix});

  final bool enabled;

  /// `null` while checking.
  final LocationAvailability? availability;
  final UserFix? fix;

  bool get active => enabled && availability == LocationAvailability.ready;
}

/// Listens to the active source while location is enabled. Rebuilds (and
/// re-checks permissions) when the source or the switch changes; call
/// `ref.invalidate(userLocationProvider)` after the user returns from the
/// system settings.
class UserLocationNotifier extends Notifier<UserLocationState> {
  @override
  UserLocationState build() {
    final enabled = ref.watch(locationEnabledProvider);
    // Not the previous source while a new one is being built.
    final async = ref.watch(locationSourceProvider);
    final source = async.isLoading ? null : async.value;
    if (!enabled) return const UserLocationState();
    if (source != null) unawaited(_start(source));
    return const UserLocationState(enabled: true);
  }

  Future<void> _start(LocationSource source) async {
    var disposed = false;
    StreamSubscription<UserFix>? sub;
    ref.onDispose(() {
      disposed = true;
      unawaited(sub?.cancel());
    });
    final availability = await source.check();
    if (disposed) return;
    state = UserLocationState(enabled: true, availability: availability);
    if (availability != LocationAvailability.ready) return;
    sub = source.watch().listen(
      (fix) => state = UserLocationState(
        enabled: true,
        availability: LocationAvailability.ready,
        fix: fix,
      ),
    );
  }
}

final userLocationProvider =
    NotifierProvider<UserLocationNotifier, UserLocationState>(
      UserLocationNotifier.new,
    );

/// Accuracy above this many metres counts as a weak signal.
const weakSignalAccuracy = 30.0;

/// A fix processed for display: snapped to a trail, checked against the
/// plateau and converted to an illustration pixel.
class UserPosition {
  const UserPosition({
    required this.fix,
    required this.point,
    required this.snapped,
    required this.trailDistance,
    required this.onKuk,
    required this.pixel,
  });

  final UserFix fix;

  /// Shown position: on the trail when [snapped], else the raw fix.
  final GeoPoint point;
  final bool snapped;

  /// Metres from the raw fix to the nearest trail; `null` without trails.
  final double? trailDistance;

  /// Inside the plateau (within the fix accuracy). `true` when the
  /// outline is unavailable, so a data problem does not hide the avatar.
  final bool onKuk;

  /// Illustration pixel of [point]; `null` without georeferencing.
  final PixelXY? pixel;

  bool get weakSignal => fix.accuracy > weakSignalAccuracy;
}

final userPositionProvider = Provider<UserPosition?>((ref) {
  final fix = ref.watch(userLocationProvider).fix;
  if (fix == null) return null;
  final snapper = ref.watch(pathSnapperProvider).value;
  final area = ref.watch(areaZoneProvider).value;
  final transform = ref.watch(geoTransformProvider).value;
  final snapOn = ref.watch(
    locationSettingsProvider.select((s) => s.snapToTrails),
  );

  final snap = snapper?.snap(fix.lat, fix.lon);
  final useSnap = snapOn && (snap?.snapped ?? false);
  final point = useSnap ? snap!.point : (lat: fix.lat, lon: fix.lon);
  return UserPosition(
    fix: fix,
    point: point,
    snapped: useSnap,
    trailDistance: snap?.distance.isFinite ?? false ? snap!.distance : null,
    onKuk: area?.contains(fix.lat, fix.lon, tolerance: fix.accuracy) ?? true,
    pixel: transform?.toPixel(point.lat, point.lon),
  );
});
