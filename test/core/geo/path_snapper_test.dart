import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/geo/area_zone.dart';
import 'package:lovcen_mapa/core/geo/geojson.dart';
import 'package:lovcen_mapa/core/geo/local_enu.dart';
import 'package:lovcen_mapa/core/geo/path_snapper.dart';

/// Builds lat/lon from metres around a fixed origin, so tests read in metres.
const enu = LocalEnu(42.4, 18.8);
({double lat, double lon}) m(double east, double north) =>
    enu.toLatLon(east, north);

void main() {
  group('closestOnSegment', () {
    const a = (east: 0.0, north: 0.0);
    const b = (east: 10.0, north: 0.0);
    test('projects inside the segment', () {
      expect(closestOnSegment((east: 4, north: 3), a, b), (east: 4, north: 0));
    });
    test('clamps to the end points', () {
      expect(closestOnSegment((east: -5, north: 1), a, b), a);
      expect(closestOnSegment((east: 15, north: -1), a, b), b);
    });
    test('degenerate segment', () {
      expect(closestOnSegment((east: 3, north: 4), a, a), a);
    });
  });

  group('PathSnapper', () {
    // An L-shaped trail: 100 m east, then 100 m north.
    final snapper = PathSnapper([
      [m(0, 0), m(100, 0), m(100, 100)],
    ]);

    test('snaps a nearby fix onto the trail', () {
      final p = m(50, 12);
      final r = snapper.snap(p.lat, p.lon);
      expect(r.snapped, isTrue);
      expect(r.distance, closeTo(12, 0.01));
      final e = enu.toEnu(r.point.lat, r.point.lon);
      expect(e.east, closeTo(50, 0.01));
      expect(e.north, closeTo(0, 0.01));
    });

    test('picks the nearest of several segments', () {
      final p = m(95, 60);
      final e = enu.toEnu(
        snapper.snap(p.lat, p.lon).point.lat,
        snapper.snap(p.lat, p.lon).point.lon,
      );
      expect(e.east, closeTo(100, 0.01));
      expect(e.north, closeTo(60, 0.01));
    });

    test('keeps the raw fix beyond the threshold', () {
      final p = m(50, 25);
      final r = snapper.snap(p.lat, p.lon);
      expect(r.snapped, isFalse);
      expect(r.point, p);
      expect(r.distance, closeTo(25, 0.01));
    });

    test('threshold is configurable', () {
      final p = m(50, 25);
      final r = PathSnapper([
        [m(0, 0), m(100, 0)],
      ], threshold: 30).snap(p.lat, p.lon);
      expect(r.snapped, isTrue);
    });

    test('without trails nothing snaps', () {
      final r = PathSnapper(const []).snap(42.4, 18.8);
      expect(r.snapped, isFalse);
      expect(r.distance, double.infinity);
    });
  });

  group('AreaZone', () {
    // 100 x 100 m square with a 20 x 20 m hole in the middle.
    final zone = AreaZone([
      [
        [m(0, 0), m(100, 0), m(100, 100), m(0, 100), m(0, 0)],
        [m(40, 40), m(60, 40), m(60, 60), m(40, 60)],
      ],
    ]);
    bool inside(double e, double n, [double tolerance = 0]) {
      final p = m(e, n);
      return zone.contains(p.lat, p.lon, tolerance: tolerance);
    }

    test('inside, outside and in the hole', () {
      expect(inside(10, 10), isTrue);
      expect(inside(90, 50), isTrue);
      expect(inside(110, 50), isFalse);
      expect(inside(50, 50), isFalse);
    });

    test('accuracy counts as tolerance at the edge', () {
      expect(inside(108, 50), isFalse);
      expect(inside(108, 50, 10), isTrue);
      expect(inside(130, 50, 10), isFalse);
    });

    test('distance to the edge', () {
      final p = m(130, 50);
      expect(zone.distanceToEdge(p.lat, p.lon), closeTo(30, 0.01));
    });
  });

  group('GeoJSON', () {
    test('reads lines from a FeatureCollection', () {
      final lines = parseGeoJsonLines('''
      {"type": "FeatureCollection", "features": [
        {"type": "Feature", "properties": {},
         "geometry": {"type": "LineString", "coordinates": [[18.8, 42.4], [18.81, 42.41, 1300]]}},
        {"type": "Feature", "properties": {},
         "geometry": {"type": "MultiLineString", "coordinates": [[[1, 2], [3, 4]], [[5, 6], [7, 8]]]}},
        {"type": "Feature", "properties": {},
         "geometry": {"type": "Point", "coordinates": [1, 2]}}
      ]}''');
      expect(lines, hasLength(3));
      expect(lines.first.last, (lat: 42.41, lon: 18.81));
    });

    test('reads polygons, bare geometry too', () {
      final polys = parseGeoJsonPolygons(
        '{"type": "Polygon", "coordinates": [[[0, 0], [1, 0], [1, 1], [0, 0]]]}',
      );
      expect(polys.single.single, hasLength(4));
    });

    test('rejects broken input', () {
      expect(() => parseGeoJsonLines('[]'), throwsFormatException);
      expect(
        () => parseGeoJsonLines(
          '{"type": "LineString", "coordinates": [[1], [2, 3]]}',
        ),
        throwsFormatException,
      );
    });
  });
}
