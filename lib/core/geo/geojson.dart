import 'dart:convert';

import 'geo_transform.dart';

/// Minimal GeoJSON reading for the bundled files. Pure Dart.
///
/// Coordinates are `[lon, lat]` (WGS84) as the standard says.
typedef GeoLine = List<GeoPoint>;

/// Outer ring first, then holes.
typedef GeoPolygon = List<GeoLine>;

/// All `LineString`/`MultiLineString` geometries in a GeoJSON document
/// (bare geometry, `Feature` or `FeatureCollection`).
List<GeoLine> parseGeoJsonLines(String source) => [
  for (final g in _geometries(jsonDecode(source)))
    ...switch (g['type']) {
      'LineString' => [_line(g['coordinates'])],
      'MultiLineString' => [
        for (final l in g['coordinates'] as List<Object?>) _line(l),
      ],
      _ => const <GeoLine>[],
    },
];

/// All `Polygon`/`MultiPolygon` geometries in a GeoJSON document.
List<GeoPolygon> parseGeoJsonPolygons(String source) => [
  for (final g in _geometries(jsonDecode(source)))
    ...switch (g['type']) {
      'Polygon' => [_polygon(g['coordinates'])],
      'MultiPolygon' => [
        for (final p in g['coordinates'] as List<Object?>) _polygon(p),
      ],
      _ => const <GeoPolygon>[],
    },
];

Iterable<Map<String, Object?>> _geometries(Object? node) sync* {
  if (node is! Map<String, Object?>) {
    throw const FormatException('GeoJSON object expected');
  }
  switch (node['type']) {
    case 'FeatureCollection':
      for (final f in node['features'] as List<Object?>? ?? const []) {
        yield* _geometries(f);
      }
    case 'Feature':
      if (node['geometry'] case final Map<String, Object?> g) {
        yield* _geometries(g);
      }
    case 'GeometryCollection':
      for (final g in node['geometries'] as List<Object?>? ?? const []) {
        yield* _geometries(g);
      }
    case final String _:
      yield node;
    default:
      throw const FormatException('GeoJSON object without "type"');
  }
}

GeoLine _line(Object? coords) {
  if (coords is! List<Object?>) {
    throw const FormatException('Coordinate list expected');
  }
  return [
    for (final c in coords)
      if (c case [final num lon, final num lat, ...])
        (lat: lat.toDouble(), lon: lon.toDouble())
      else
        throw FormatException('Bad GeoJSON position', '$c'),
  ];
}

GeoPolygon _polygon(Object? rings) {
  if (rings is! List<Object?> || rings.isEmpty) {
    throw const FormatException('Polygon without rings');
  }
  return [for (final r in rings) _line(r)];
}
