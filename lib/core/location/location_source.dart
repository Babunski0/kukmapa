import 'user_fix.dart';

/// Whether a [LocationSource] can deliver fixes right now.
enum LocationAvailability {
  ready,

  /// Location (GPS) is switched off on the device.
  serviceDisabled,

  /// The user has not granted access yet, or declined it once.
  denied,

  /// Declined permanently; only the system settings can change it.
  deniedForever,
}

/// Where the user's position comes from: real GPS, a replayed GPX track or
/// taps on the map. Development happens while the cable car is closed, so
/// the simulated sources matter as much as the real one.
abstract interface class LocationSource {
  /// Current availability, without showing any system dialog.
  Future<LocationAvailability> check();

  /// Like [check], but may show the system permission dialog.
  Future<LocationAvailability> request();

  /// Fixes while listened to. Only call when [check] returned `ready`.
  Stream<UserFix> watch();
}
