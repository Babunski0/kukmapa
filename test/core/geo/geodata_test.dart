import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/geo/affine_geo_transform.dart';
import 'package:lovcen_mapa/core/geo/area_zone.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/core/geo/geojson.dart';
import 'package:lovcen_mapa/core/location/gpx.dart';
import 'package:lovcen_mapa/features/map/georef.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/map/user_location.dart';
import 'package:lovcen_mapa/features/poi/model/poi.dart';
import 'package:lovcen_mapa/features/poi/poi_repository.dart';

/// Checks the bundled trails, plateau outline and simulation routes.
void main() {
  final fit = AffineGeoTransform.fit(
    parseControlPoints(File(controlPointsAsset).readAsStringSync()),
  );
  final meta = MapMeta.fromJson(
    jsonDecode(File(mapMetaAsset).readAsStringSync()) as Map<String, dynamic>,
  );
  bool onMap(double lat, double lon) {
    final p = fit.toPixel(lat, lon);
    return p.x >= 0 && p.y >= 0 && p.x <= meta.width && p.y <= meta.height;
  }

  final area = AreaZone(
    parseGeoJsonPolygons(File(areaAsset).readAsStringSync()),
  );

  test('every trail reaches the illustration', () {
    final trails = parseGeoJsonLines(File(pathsAsset).readAsStringSync());
    expect(trails, isNotEmpty);
    for (final t in trails) {
      expect(t.length, greaterThanOrEqualTo(2));
      // OSM ways may run on beyond the map edge; they must cross it.
      expect(t.any((p) => onMap(p.lat, p.lon)), isTrue, reason: '$t');
    }
  });

  test('the plateau contains the upper station', () {
    final polygons = parseGeoJsonPolygons(File(areaAsset).readAsStringSync());
    expect(polygons, isNotEmpty);
    final station = parsePois(File(poisAsset).readAsStringSync())
        .singleWhere((p) => p.id == 'upper-station');
    final gps = switch (station.pos) {
      PixelPosition(:final x, :final y) => fit.toLatLon(x, y),
      GpsPosition(:final lat, :final lon) => (lat: lat, lon: lon),
    };
    expect(area.contains(gps.lat, gps.lon), isTrue);
  });

  test('every simulation route parses and starts on the plateau', () {
    final routes = Directory(simRoutesDir)
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.gpx'));
    expect(routes, isNotEmpty);
    for (final r in routes) {
      final points = parseGpx(r.readAsStringSync());
      expect(
        area.contains(points.first.lat, points.first.lon),
        isTrue,
        reason: r.path,
      );
      for (final p in points) {
        expect(onMap(p.lat, p.lon), isTrue, reason: r.path);
      }
    }
  });
}
