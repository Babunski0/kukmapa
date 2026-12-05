import 'dart:math' as math;

/// Pure Dart (no Flutter), so tools/ can use it with `dart run`.

/// East/north offset in metres from a local origin.
typedef Enu = ({double east, double north});

/// Local East-North tangent plane around ([lat0], [lon0]).
///
/// Uses the equirectangular approximation, which is accurate to well under a
/// centimetre over the ~1 km of the plateau, and keeps numbers small for a
/// numerically stable least-squares fit.
class LocalEnu {
  const LocalEnu(this.lat0, this.lon0);

  /// Centroid of the given WGS84 points.
  factory LocalEnu.centroidOf(Iterable<({double lat, double lon})> points) {
    var lat = 0.0;
    var lon = 0.0;
    var n = 0;
    for (final p in points) {
      lat += p.lat;
      lon += p.lon;
      n++;
    }
    if (n == 0) throw ArgumentError('No points');
    return LocalEnu(lat / n, lon / n);
  }

  /// Mean Earth radius (IUGG), metres.
  static const earthRadius = 6371008.8;
  static const _deg = math.pi / 180;

  final double lat0;
  final double lon0;

  double get _metersPerDegLat => earthRadius * _deg;
  double get _metersPerDegLon => earthRadius * _deg * math.cos(lat0 * _deg);

  Enu toEnu(double lat, double lon) => (
    east: (lon - lon0) * _metersPerDegLon,
    north: (lat - lat0) * _metersPerDegLat,
  );

  ({double lat, double lon}) toLatLon(double east, double north) => (
    lat: lat0 + north / _metersPerDegLat,
    lon: lon0 + east / _metersPerDegLon,
  );
}
