import 'dart:math' as math;

import 'geojson.dart';
import 'local_enu.dart';
import 'path_snapper.dart';

/// The plateau outline: "is the user at the upper station?". Pure Dart.
class AreaZone {
  factory AreaZone(List<GeoPolygon> polygons) {
    final enu = _origin(polygons);
    return AreaZone._(enu, [
      for (final poly in polygons)
        [
          for (final ring in poly)
            [for (final p in ring) enu.toEnu(p.lat, p.lon)],
        ],
    ]);
  }

  AreaZone._(this._enu, this._polygons);

  final LocalEnu _enu;
  final List<List<List<Enu>>> _polygons;

  /// Inside the area, or within [tolerance] metres of its edge (GPS
  /// accuracy, so a fix just outside the fence still counts).
  bool contains(double lat, double lon, {double tolerance = 0}) {
    final p = _enu.toEnu(lat, lon);
    for (final poly in _polygons) {
      if (_inRing(p, poly.first) &&
          !poly.skip(1).any((hole) => _inRing(p, hole))) {
        return true;
      }
    }
    return tolerance > 0 && distanceToEdge(lat, lon) <= tolerance;
  }

  /// Metres to the nearest edge of any ring.
  double distanceToEdge(double lat, double lon) {
    final p = _enu.toEnu(lat, lon);
    var best = double.infinity;
    for (final poly in _polygons) {
      for (final ring in poly) {
        for (var i = 0; i < ring.length; i++) {
          final a = ring[i];
          final b = ring[(i + 1) % ring.length];
          best = math.min(best, enuDistance(p, closestOnSegment(p, a, b)));
        }
      }
    }
    return best;
  }

  /// Even-odd ray casting; the ring may or may not repeat its first point.
  static bool _inRing(Enu p, List<Enu> ring) {
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i];
      final b = ring[j];
      if ((a.north > p.north) != (b.north > p.north) &&
          p.east <
              (b.east - a.east) * (p.north - a.north) / (b.north - a.north) +
                  a.east) {
        inside = !inside;
      }
    }
    return inside;
  }

  static LocalEnu _origin(List<GeoPolygon> polygons) {
    final all = [
      for (final p in polygons)
        for (final r in p) ...r,
    ];
    return all.isEmpty ? const LocalEnu(0, 0) : LocalEnu.centroidOf(all);
  }
}
