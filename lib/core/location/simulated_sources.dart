import 'dart:async';

import '../geo/local_enu.dart';
import 'location_source.dart';
import 'track_replay.dart';
import 'user_fix.dart';

/// Replays a GPX track, [speed] times faster than real time, one fix per
/// [tick] (like a phone GPS). Loops at the end of the track.
class GpxReplaySource implements LocationSource {
  GpxReplaySource(
    this.replay, {
    this.speed = 1,
    this.tick = const Duration(seconds: 1),
    this.accuracy = 5,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TrackReplay replay;
  final double speed;
  final Duration tick;

  /// Simulated accuracy radius, metres.
  final double accuracy;
  final DateTime Function() _clock;

  @override
  Future<LocationAvailability> check() async => LocationAvailability.ready;

  @override
  Future<LocationAvailability> request() => check();

  @override
  Stream<UserFix> watch() async* {
    for (var i = 0; ; i++) {
      yield replay.fixAt(
        tick * (i * speed),
        timestamp: _clock(),
        accuracy: accuracy,
      );
      await Future<void>.delayed(tick);
    }
  }
}

/// Position set by tapping the map (debug). Heading points from the
/// previous tap to the new one.
class ManualTapSource implements LocationSource {
  ManualTapSource({this.accuracy = 5, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Simulated accuracy radius, metres.
  final double accuracy;
  final DateTime Function() _clock;
  final _controller = StreamController<UserFix>.broadcast();
  UserFix? _last;

  @override
  Future<LocationAvailability> check() async => LocationAvailability.ready;

  @override
  Future<LocationAvailability> request() => check();

  /// Emits the last tapped position first (if any), then every new tap.
  /// Subscribes synchronously, so a tap right after `listen` is not lost.
  @override
  Stream<UserFix> watch() {
    StreamSubscription<UserFix>? taps;
    // Closed in onCancel.
    // ignore: close_sinks
    late final StreamController<UserFix> out;
    out = StreamController<UserFix>(
      onListen: () {
        if (_last case final last?) out.add(last);
        taps = _controller.stream.listen(out.add);
      },
      onCancel: () async {
        await taps?.cancel();
        await out.close();
      },
    );
    return out.stream;
  }

  void place(double lat, double lon) {
    final prev = _last;
    final heading = prev == null
        ? null
        : switch (LocalEnu(prev.lat, prev.lon)) {
            final enu => bearing(
              enu.toEnu(prev.lat, prev.lon),
              enu.toEnu(lat, lon),
            ),
          };
    final fix = UserFix(
      lat: lat,
      lon: lon,
      accuracy: accuracy,
      timestamp: _clock(),
      speed: 0,
      heading: heading,
    );
    _last = fix;
    _controller.add(fix);
  }

  Future<void> dispose() => _controller.close();
}
