import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/geo/affine_geo_transform.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/core/geo/geo_transform.dart';
import 'package:lovcen_mapa/core/geo/local_enu.dart';

/// Ground truth used to fabricate control points: 0.25 m per pixel, the
/// illustration rotated 12° against north and sheared a little (affine).
const _origin = LocalEnu(42.4, 18.8);
const _a = 3.9, _b = 0.83, _c = 2048.0;
const _d = 0.95, _f = -4.05, _g = 2100.0;

PixelXY truePixel(double lat, double lon) {
  final p = _origin.toEnu(lat, lon);
  return (
    x: _a * p.east + _b * p.north + _c,
    y: _d * p.east + _f * p.north + _g,
  );
}

ControlPoint pointAt(
  String id,
  double east,
  double north, {
  double dx = 0,
  double dy = 0,
}) {
  final g = _origin.toLatLon(east, north);
  final px = truePixel(g.lat, g.lon);
  return ControlPoint(
    id: id,
    lat: g.lat,
    lon: g.lon,
    px: px.x + dx,
    py: px.y + dy,
  );
}

final _plateau = [
  pointAt('cp1', -300, 120),
  pointAt('cp2', -80, 260),
  pointAt('cp3', 240, 200),
  pointAt('cp4', 320, -90),
  pointAt('cp5', 60, -250),
  pointAt('cp6', -220, -180),
];

/// Deterministic standard normal samples (Box–Muller).
Iterable<double> gaussian(int seed) sync* {
  final random = math.Random(seed);
  while (true) {
    final u1 = 1 - random.nextDouble();
    final u2 = random.nextDouble();
    final r = math.sqrt(-2 * math.log(u1));
    yield r * math.cos(2 * math.pi * u2);
    yield r * math.sin(2 * math.pi * u2);
  }
}

void main() {
  group('LocalEnu', () {
    test('round trip and scale', () {
      const enu = LocalEnu(42.4, 18.8);
      final p = enu.toEnu(42.401, 18.802);
      expect(p.north, closeTo(111.195, 0.01)); // 0.001° of latitude
      expect(
        p.east,
        closeTo(164.225, 0.01),
      ); // 0.002° · 111.195 km · cos(42.4°)
      final back = enu.toLatLon(p.east, p.north);
      expect(back.lat, closeTo(42.401, 1e-12));
      expect(back.lon, closeTo(18.802, 1e-12));
    });
  });

  group('AffineGeoTransform.fit', () {
    test('recovers a known affine transform exactly', () {
      final t = AffineGeoTransform.fit(_plateau);

      expect(t.rmsePx, lessThan(1e-6));
      for (final r in t.residuals) {
        expect(r.distancePx, lessThan(1e-6), reason: r.point.id);
      }
      // Points that were not used for the fit.
      for (final (e, n) in [(0.0, 0.0), (500.0, 400.0), (-450.0, -30.0)]) {
        final g = _origin.toLatLon(e, n);
        final expected = truePixel(g.lat, g.lon);
        final actual = t.toPixel(g.lat, g.lon);
        expect(actual.x, closeTo(expected.x, 1e-6));
        expect(actual.y, closeTo(expected.y, 1e-6));
        // Inverse.
        final back = t.toLatLon(actual.x, actual.y);
        expect(back.lat, closeTo(g.lat, 1e-10));
        expect(back.lon, closeTo(g.lon, 1e-10));
      }
      final det = (_a * _f - _b * _d).abs();
      // Fit frame is centred on the point centroid (slightly different
      // cos(lat) than the generating frame), hence the looser tolerance.
      expect(t.metersPerPixel, closeTo(1 / math.sqrt(det), 1e-5));
    });

    test('three points are enough for an exact fit', () {
      final t = AffineGeoTransform.fit(_plateau.take(3).toList());
      final g = _origin.toLatLon(100, 50);
      expect(
        t.toPixel(g.lat, g.lon).x,
        closeTo(truePixel(g.lat, g.lon).x, 1e-6),
      );
    });

    test('pixel noise gives the expected RMSE', () {
      // 400 points on a 20x20 grid, ±2 px Gaussian noise on each axis.
      // For least squares with 3 parameters per axis, the expected residual
      // RMSE is sigma * sqrt(2 * (n - 3) / n).
      const sigma = 2.0;
      final noise = gaussian(42).iterator;
      double next() => (noise..moveNext()).current * sigma;
      final points = [
        for (var i = 0; i < 20; i++)
          for (var j = 0; j < 20; j++)
            pointAt(
              'p$i-$j',
              -400 + 40.0 * i,
              -400 + 40.0 * j,
              dx: next(),
              dy: next(),
            ),
      ];

      final t = AffineGeoTransform.fit(points);

      final n = points.length;
      expect(t.rmsePx, closeTo(sigma * math.sqrt(2 * (n - 3) / n), 0.15));
      // The fit itself is still close to the truth.
      final g = _origin.toLatLon(0, 0);
      final p = t.toPixel(g.lat, g.lon);
      expect(p.x, closeTo(_c, 0.5));
      expect(p.y, closeTo(_g, 0.5));
    });

    test('a misplaced point stands out in the residuals', () {
      final points = [..._plateau.take(5), pointAt('bad', -220, -180, dx: 60)];
      final t = AffineGeoTransform.fit(points);
      final worst = t.residuals.reduce(
        (a, b) => a.distancePx > b.distancePx ? a : b,
      );
      expect(worst.point.id, 'bad');
      expect(t.rmsePx, greaterThan(10));
    });

    test('rejects too few, collinear or coincident points', () {
      expect(
        () => AffineGeoTransform.fit(_plateau.take(2).toList()),
        throwsA(isA<GeoFitException>()),
      );
      expect(
        () => AffineGeoTransform.fit([
          pointAt('a', 0, 0),
          pointAt('b', 100, 100),
          pointAt('c', 250, 250),
        ]),
        throwsA(isA<GeoFitException>()),
      );
      expect(
        () => AffineGeoTransform.fit([
          pointAt('a', 10, 10),
          pointAt('b', 10, 10),
          pointAt('c', 10, 10),
        ]),
        throwsA(isA<GeoFitException>()),
      );
      // Ground fine, but every pixel the same.
      final same = [
        for (final p in _plateau.take(3))
          ControlPoint(id: p.id, lat: p.lat, lon: p.lon, px: 5, py: 5),
      ];
      expect(
        () => AffineGeoTransform.fit(same),
        throwsA(isA<GeoFitException>()),
      );
    });
  });

  test('parseControlPoints', () {
    final points = parseControlPoints(
      '[{"id":"cp1","lat":42.4,"lon":18.8,"px":10,"py":20,"note":"gate"},'
      '{"id":"cp2","lat":42.41,"lon":18.81,"px":30,"py":40}]',
    );
    expect(points, hasLength(2));
    expect(points.first.note, 'gate');
    expect(points.last.note, '');
    expect(
      () => parseControlPoints(
        '[{"id":"x","lat":1,"lon":1,"px":1,"py":1},'
        '{"id":"x","lat":2,"lon":2,"px":2,"py":2}]',
      ),
      throwsFormatException,
    );
  });
}
