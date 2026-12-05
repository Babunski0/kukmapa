import 'dart:math' as math;

import 'geo_transform.dart';
import 'geojson.dart';
import 'local_enu.dart';

/// Result of [PathSnapper.snap].
class SnapResult {
  const SnapResult({
    required this.point,
    required this.snapped,
    required this.distance,
  });

  /// Where to draw the user: on the trail when [snapped], else the raw fix.
  final GeoPoint point;
  final bool snapped;

  /// Metres from the raw fix to the nearest trail (infinite without trails).
  final double distance;
}

/// Pulls a fix onto the nearest trail segment when it is within
/// [threshold] metres; GPS wobble then does not walk the avatar through
/// buildings. Pure Dart.
class PathSnapper {
  PathSnapper(List<GeoLine> lines, {this.threshold = defaultThreshold})
    : _enu = _origin(lines) {
    for (final line in lines) {
      for (var i = 0; i + 1 < line.length; i++) {
        _segments.add((
          _enu.toEnu(line[i].lat, line[i].lon),
          _enu.toEnu(line[i + 1].lat, line[i + 1].lon),
        ));
      }
    }
  }

  /// Metres; see CLAUDE.md.
  static const defaultThreshold = 20.0;

  final double threshold;
  final LocalEnu _enu;
  final _segments = <(Enu, Enu)>[];

  SnapResult snap(double lat, double lon) {
    final p = _enu.toEnu(lat, lon);
    Enu? best;
    var bestDist = double.infinity;
    for (final (a, b) in _segments) {
      final q = closestOnSegment(p, a, b);
      final d = enuDistance(p, q);
      if (d < bestDist) {
        bestDist = d;
        best = q;
      }
    }
    if (best == null || bestDist > threshold) {
      return SnapResult(
        point: (lat: lat, lon: lon),
        snapped: false,
        distance: bestDist,
      );
    }
    return SnapResult(
      point: _enu.toLatLon(best.east, best.north),
      snapped: true,
      distance: bestDist,
    );
  }

  static LocalEnu _origin(List<GeoLine> lines) {
    final all = [for (final l in lines) ...l];
    return all.isEmpty ? const LocalEnu(0, 0) : LocalEnu.centroidOf(all);
  }
}

/// Point of segment [a]-[b] closest to [p] (planar, metres).
Enu closestOnSegment(Enu p, Enu a, Enu b) {
  final dx = b.east - a.east;
  final dy = b.north - a.north;
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) return a;
  final t = (((p.east - a.east) * dx + (p.north - a.north) * dy) / len2).clamp(
    0.0,
    1.0,
  );
  return (east: a.east + t * dx, north: a.north + t * dy);
}

/// Planar distance, metres.
double enuDistance(Enu a, Enu b) =>
    math.sqrt(math.pow(a.east - b.east, 2) + math.pow(a.north - b.north, 2));
