// Generates placeholder GPS data for development while nothing is surveyed:
//   assets/data/area.geojson        plateau outline (from the placeholder map)
//   assets/data/paths.geojson       made-up trails between placeholder POIs
//   assets/data/sim_routes/*.gpx    walks for the GPX replay location source
//
// Shapes are drawn in illustration pixels (tools/src/placeholder_shapes.dart)
// and converted to WGS84 through the control points, so they line up with
// the map. Re-run after control_points.json changes, until real surveyed
// data replaces these files. Everything is marked TODO(data).
//
// Usage (from the project root):
//   dart run tools/make_placeholder_geodata.dart
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:lovcen_mapa/core/geo/affine_geo_transform.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/core/geo/geo_transform.dart';

import 'src/placeholder_shapes.dart';

const _note = 'TODO(data) placeholder, not surveyed';
const _mapSize = 4096;

void main() {
  final fit = AffineGeoTransform.fit(
    parseControlPoints(
      File('assets/data/control_points.json').readAsStringSync(),
    ),
  );
  List<double> lonLat(Px p) {
    final g = fit.toLatLon(p.x, p.y);
    return [_round(g.lon), _round(g.lat)];
  }

  final outline = plateauOutline(_mapSize);
  _writeJson('assets/data/area.geojson', {
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'properties': {'name': 'Kuk plateau', 'note': _note},
        'geometry': {
          'type': 'Polygon',
          'coordinates': [
            [
              for (final p in [...outline, outline.first]) lonLat(p),
            ],
          ],
        },
      },
    ],
  });

  _writeJson('assets/data/paths.geojson', {
    'type': 'FeatureCollection',
    'features': [
      for (final MapEntry(key: id, value: line) in placeholderTrails.entries)
        {
          'type': 'Feature',
          'properties': {'id': id, 'note': _note},
          'geometry': {
            'type': 'LineString',
            'coordinates': [for (final p in line) lonLat(p)],
          },
        },
    ],
  });

  const t = placeholderTrails;
  final routes = <String, (String, List<Px>)>{
    'walk_plateau': (
      'Upper station along the promenade to the hiking trails, '
          'with GPS-like wobble (shows snapping).',
      _wobble(t['promenade']!),
    ),
    'tour_east': (
      'Bazaar to the east viewpoint, back to Falcon Fly.',
      _wobble([
        ...t['east']!,
        ...t['east']!.reversed.skip(1).take(3),
        ...t['falcon']!.skip(1),
      ]),
    ),
    'leave_plateau': (
      'West viewpoint, off the plateau and back (shows the '
          '"not at the upper station" banner).',
      [
        (x: 1500, y: 1650),
        (x: 1200, y: 1680),
        (x: 600, y: 1640),
        (x: 250, y: 1600),
        (x: 600, y: 1640),
        (x: 1200, y: 1680),
      ],
    ),
  };
  Directory('assets/data/sim_routes').createSync(recursive: true);
  for (final MapEntry(key: name, value: (desc, line)) in routes.entries) {
    _write(
      'assets/data/sim_routes/$name.gpx',
      _gpx(name, desc, [for (final p in line) fit.toLatLon(p.x, p.y)]),
    );
  }
}

/// Densifies [line] (one point per ~40 px) and pushes points sideways by a
/// smooth, deterministic amount of up to ~25 px (~6 m): a walk recorded with
/// an ordinary phone GPS, still well inside the 20 m snapping threshold.
List<Px> _wobble(List<Px> line) {
  final out = <Px>[];
  var k = 0;
  for (var i = 0; i + 1 < line.length; i++) {
    final a = line[i];
    final b = line[i + 1];
    final len = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
    final n = math.max(1, (len / 40).round());
    for (var j = 0; j < n; j++) {
      final f = j / n;
      final off = 25 * math.sin(k * 0.7) * math.cos(k * 0.23);
      k++;
      out.add((
        x: a.x + (b.x - a.x) * f - (b.y - a.y) / len * off,
        y: a.y + (b.y - a.y) * f + (b.x - a.x) / len * off,
      ));
    }
  }
  return out..add(line.last);
}

String _gpx(String name, String desc, List<GeoPoint> points) {
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<gpx version="1.1" creator="tools/make_placeholder_geodata.dart" '
      'xmlns="http://www.topografix.com/GPX/1/1">',
    )
    ..writeln('  <metadata><name>$name</name>')
    ..writeln('    <desc>$_note. $desc</desc></metadata>')
    ..writeln('  <trk><name>$name</name><trkseg>');
  for (final p in points) {
    b.writeln('    <trkpt lat="${_round(p.lat)}" lon="${_round(p.lon)}"/>');
  }
  b
    ..writeln('  </trkseg></trk>')
    ..writeln('</gpx>');
  return b.toString();
}

double _round(double v) => (v * 1e7).round() / 1e7;

/// Indented JSON with each `[lon, lat]` pair kept on one line.
void _writeJson(String path, Object json) {
  final text = const JsonEncoder.withIndent('  ')
      .convert(json)
      .replaceAllMapped(_pair, (m) => '[${m[1]}, ${m[2]}]');
  _write(path, '$text\n');
}

final _pair = RegExp(r'\[\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\]');

void _write(String path, String text) {
  File(path).writeAsStringSync(text);
  print('Wrote $path');
}
