import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/geo/affine_geo_transform.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/features/map/georef.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/poi/model/poi.dart';
import 'package:lovcen_mapa/features/poi/poi_repository.dart';

/// Checks the real bundled control points, so a bad edit fails CI.
void main() {
  final points = parseControlPoints(
    File(controlPointsAsset).readAsStringSync(),
  );
  final meta = MapMeta.fromJson(
    jsonDecode(File(mapMetaAsset).readAsStringSync()) as Map<String, dynamic>,
  );

  bool insideMap(double x, double y) =>
      x >= 0 && y >= 0 && x <= meta.width && y <= meta.height;

  test('has enough points, all on the illustration', () {
    expect(points.length, greaterThanOrEqualTo(AffineGeoTransform.minPoints));
    for (final p in points) {
      expect(insideMap(p.px, p.py), isTrue, reason: p.id);
      expect(p.lat, inInclusiveRange(42.3, 42.5), reason: '${p.id} near Kuk');
      expect(p.lon, inInclusiveRange(18.7, 18.9), reason: '${p.id} near Kuk');
    }
  });

  test('fits with a small error', () {
    final fit = AffineGeoTransform.fit(points);
    // Field-measured points should stay within a few metres.
    expect(fit.rmsePx * fit.metersPerPixel, lessThan(5));
  });

  test('GPS POIs land on the illustration', () {
    final fit = AffineGeoTransform.fit(points);
    final pois = parsePois(File(poisAsset).readAsStringSync());
    for (final poi in pois) {
      if (poi.pos case GpsPosition(:final lat, :final lon)) {
        final px = fit.toPixel(lat, lon);
        expect(insideMap(px.x, px.y), isTrue, reason: poi.id);
      }
    }
  });
}
