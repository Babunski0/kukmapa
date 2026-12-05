import 'dart:math' as math;

import '../geo/local_enu.dart';
import 'gpx.dart';
import 'user_fix.dart';

/// Position along a recorded or drawn track at any moment. Pure Dart.
///
/// Uses the GPX timestamps when every point has one (a real recording);
/// otherwise walks the track at [walkingSpeed].
class TrackReplay {
  TrackReplay(List<GpxPoint> points, {this.walkingSpeed = 1.4})
    : assert(points.length >= 2, 'Need at least two points'),
      _enu = LocalEnu(points.first.lat, points.first.lon),
      _points = points {
    final xy = [for (final p in points) _enu.toEnu(p.lat, p.lon)];
    final timed = points.every((p) => p.time != null) && _increasing(points);
    var t = 0.0;
    for (var i = 0; i < xy.length; i++) {
      if (i > 0) {
        t += timed
            ? points[i].time!.difference(points[i - 1].time!).inMicroseconds /
                  1e6
            : _dist(xy[i - 1], xy[i]) / walkingSpeed;
      }
      _xy.add(xy[i]);
      _t.add(t);
    }
  }

  /// Metres per second used for tracks without timestamps.
  final double walkingSpeed;

  final LocalEnu _enu;
  final List<GpxPoint> _points;
  final _xy = <Enu>[];
  final _t = <double>[]; // seconds from the start, non-decreasing

  /// Time to walk the whole track once.
  Duration get duration => Duration(microseconds: (_t.last * 1e6).round());

  List<GpxPoint> get points => List.unmodifiable(_points);

  /// The fix [elapsed] after the start, looping back to the start after
  /// [duration]. [accuracy] is the simulated accuracy radius in metres.
  UserFix fixAt(
    Duration elapsed, {
    required DateTime timestamp,
    double accuracy = 5,
  }) {
    final total = _t.last;
    var t = total <= 0 ? 0.0 : (elapsed.inMicroseconds / 1e6) % total;
    if (t < 0) t += total;
    // Segment i..i+1 containing t (skipping zero-length time steps).
    var i = 0;
    while (i < _t.length - 2 && _t[i + 1] <= t) {
      i++;
    }
    final a = _xy[i];
    final b = _xy[i + 1];
    final dt = _t[i + 1] - _t[i];
    final f = dt <= 0 ? 0.0 : ((t - _t[i]) / dt).clamp(0.0, 1.0);
    final east = a.east + (b.east - a.east) * f;
    final north = a.north + (b.north - a.north) * f;
    final len = _dist(a, b);
    final pos = _enu.toLatLon(east, north);
    return UserFix(
      lat: pos.lat,
      lon: pos.lon,
      accuracy: accuracy,
      timestamp: timestamp,
      speed: dt <= 0 ? 0 : len / dt,
      heading: len < 1e-6 ? null : bearing(a, b),
    );
  }

  static bool _increasing(List<GpxPoint> p) {
    for (var i = 1; i < p.length; i++) {
      if (p[i].time!.isBefore(p[i - 1].time!)) return false;
    }
    return true;
  }

  static double _dist(Enu a, Enu b) =>
      math.sqrt(math.pow(b.east - a.east, 2) + math.pow(b.north - a.north, 2));
}

/// Compass bearing from [a] to [b], degrees clockwise from north, [0, 360).
double bearing(Enu a, Enu b) {
  final deg = math.atan2(b.east - a.east, b.north - a.north) * 180 / math.pi;
  return (deg + 360) % 360;
}
