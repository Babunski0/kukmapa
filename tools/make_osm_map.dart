// Interim map of the Kuk plateau drawn from OpenStreetMap data, until the
// commissioned illustration exists. Stylized "game map" look: textured
// ground, forest canopies, roads and paths, raised buildings.
//
// Usage (from the project root):
//   dart run tools/make_osm_map.dart
//   dart run tools/make_tiles.dart build/osm_map.png --attribution "© OpenStreetMap contributors"
//
// Reads tools/osm/kuk_osm.json (an OSM API extract, see tools/osm/README.md)
// and writes:
//   build/osm_map.png                 the map image (cut it with make_tiles)
//   assets/data/control_points.json   exact: the projection is known here
//   assets/data/paths.geojson         OSM paths, footways, service roads
//   assets/data/area.geojson          plateau outline (hull of the venue)
//   assets/data/sim_routes/*.gpx      walks routed along the OSM paths
//
// Map data © OpenStreetMap contributors, ODbL 1.0. The app shows the
// attribution on the map.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:lovcen_mapa/core/geo/geo_transform.dart';
import 'package:lovcen_mapa/core/geo/local_enu.dart';

import 'src/osm.dart';

const _source = 'tools/osm/kuk_osm.json';
const _out = 'build/osm_map.png';
const _size = 4096;

/// Square of 900 m around the venue (station plus 225 m east, 100 m north).
const _extent = 900.0;
const _stationNode = 11048334043;

/// Walking network for snapping and routing (no main road).
const _walkable = {
  'path',
  'footway',
  'pedestrian',
  'steps',
  'service',
  'track',
  'living_street',
};

void main() {
  final osm = OsmData.parse(File(_source).readAsStringSync());
  final station = osm.nodes[_stationNode]!;
  final center = LocalEnu(station.lat, station.lon).toLatLon(225, 100);
  final proj = MapProjection(
    center: center,
    extentMeters: _extent,
    sizePx: _size,
  );
  final mpp = proj.metersPerPixel;
  print('Scale ${mpp.toStringAsFixed(3)} m/px');

  final r = _Renderer(osm, proj);
  final image = r.render();
  Directory('build').createSync();
  File(_out).writeAsBytesSync(img.encodePng(image, level: 6));
  print('Wrote $_out');

  _writeControlPoints(proj);
  _writeTrails(osm, proj);
  final hull = _writeArea(osm, proj, station);
  _writeRoutes(osm, proj, hull);
  _printPoiCandidates(osm);
}

// ---------------------------------------------------------------- data out

void _writeControlPoints(MapProjection proj) {
  const spots = [
    (id: 'cp1', x: 700.0, y: 700.0),
    (id: 'cp2', x: 3400.0, y: 700.0),
    (id: 'cp3', x: 2048.0, y: 2048.0),
    (id: 'cp4', x: 700.0, y: 3400.0),
    (id: 'cp5', x: 3400.0, y: 3400.0),
    (id: 'cp6', x: 2048.0, y: 900.0),
  ];
  final list = [
    for (final s in spots)
      {
        'id': s.id,
        'lat': _round(proj.toGeo(s.x, s.y).lat),
        'lon': _round(proj.toGeo(s.x, s.y).lon),
        'px': s.x,
        'py': s.y,
        'note':
            'TODO(data) derived from the OSM map projection '
            '(tools/make_osm_map.dart); replace with surveyed points for '
            'the final illustration',
      },
  ];
  _write(
    'assets/data/control_points.json',
    '[\n${list.map(jsonEncode).join(',\n')}\n]\n',
  );
}

/// Walkable OSM ways that reach the map square.
void _writeTrails(OsmData osm, MapProjection proj) {
  bool onMap(GeoPoint p) {
    final px = proj.toPx(p.lat, p.lon);
    return px.x >= 0 && px.y >= 0 && px.x <= proj.sizePx && px.y <= proj.sizePx;
  }

  final features = [
    for (final w in osm.ways.values)
      if (_walkable.contains(w.tags['highway']) &&
          w.tags['access'] != 'private' &&
          osm.geometry(w).any(onMap))
        {
          'type': 'Feature',
          'properties': {
            'osm_way': w.id,
            'highway': w.tags['highway'],
            'name': ?w.tags['name'],
          },
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final p in osm.geometry(w)) [_round(p.lon), _round(p.lat)],
            ],
          },
        },
  ];
  _writeJson('assets/data/paths.geojson', {
    'type': 'FeatureCollection',
    'note': 'Map data © OpenStreetMap contributors, ODbL 1.0',
    'features': features,
  });
}

/// Hull of everything that belongs to the venue (within 480 m of the
/// station), widened by 25 m. TODO(data): replace with a walked outline.
List<Px> _writeArea(OsmData osm, MapProjection proj, OsmNode station) {
  final enu = LocalEnu(station.lat, station.lon);
  bool near(double lat, double lon) {
    final e = enu.toEnu(lat, lon);
    return e.east * e.east + e.north * e.north < 480 * 480;
  }

  bool venue(Map<String, String> t) =>
      t.containsKey('building') ||
      t.containsKey('leisure') ||
      t.containsKey('amenity') ||
      t.containsKey('shop') ||
      t['tourism'] == 'attraction' ||
      t['aerialway'] == 'station' ||
      (t['highway'] == 'path' && t['bicycle'] == 'no');

  final pts = <Px>[
    for (final n in osm.nodes.values)
      if (venue(n.tags) && near(n.lat, n.lon)) proj.toPx(n.lat, n.lon),
    for (final w in osm.ways.values)
      if (venue(w.tags))
        for (final p in osm.geometry(w))
          if (near(p.lat, p.lon)) proj.toPx(p.lat, p.lon),
  ];
  final hull = inflate(convexHull(pts), 25 / proj.metersPerPixel);
  final ring = [
    for (final p in [...hull, hull.first]) proj.toGeo(p.x, p.y),
  ];
  _writeJson('assets/data/area.geojson', {
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'properties': {
          'name': 'Kuk plateau',
          'note':
              'TODO(data) hull of OSM venue features + 25 m; '
              'replace with a walked outline',
        },
        'geometry': {
          'type': 'Polygon',
          'coordinates': [
            [
              for (final p in ring) [_round(p.lon), _round(p.lat)],
            ],
          ],
        },
      },
    ],
  });
  return hull;
}

void _writeRoutes(OsmData osm, MapProjection proj, List<Px> hull) {
  final graph = WayGraph(
    osm,
    (w) =>
        _walkable.contains(w.tags['highway']) && w.tags['access'] != 'private',
  );
  GeoPoint at(String type, int id) => osm.centerOf(type, id)!;
  // Far (east) end of the "Kuk" mountain path: off the plateau.
  final kukPath = osm.geometry(osm.ways[167032759]!);
  final offPlateau = kukPath.firstWhere((p) {
    final px = proj.toPx(p.lat, p.lon);
    return !pointInRing(px, hull);
  }, orElse: () => kukPath.last);
  // Turn back while still well inside the image.
  final farEnd = kukPath.lastWhere((p) {
    final px = proj.toPx(p.lat, p.lon);
    final m = proj.sizePx * 0.05;
    return px.x > m &&
        px.y > m &&
        px.x < proj.sizePx - m &&
        px.y < proj.sizePx - m;
  });

  final routes = {
    'walk_plateau': (
      'Upper station along the promenade to Monte 1350 Bar and the juice bar',
      [
        at('node', _stationNode),
        at('node', 13244264796),
        at('way', 1455421210),
      ],
    ),
    'tour_south': (
      'Station, amphitheatre, binocular viewpoint, playground',
      [
        at('node', _stationNode),
        at('way', 1443292606),
        at('node', 13244016997),
        at('way', 1443309357),
      ],
    ),
    'leave_plateau': (
      'Velo Experience, out along the Kuk mountain path and back '
          '(shows the "not at the upper station" banner)',
      [at('node', 13836642043), offPlateau, farEnd, at('node', 13836642043)],
    ),
  };
  final dir = Directory('assets/data/sim_routes');
  for (final f in dir.listSync().whereType<File>()) {
    if (f.path.endsWith('.gpx')) f.deleteSync();
  }
  for (final MapEntry(key: name, value: (desc, stops)) in routes.entries) {
    final line = <GeoPoint>[];
    for (var i = 0; i + 1 < stops.length; i++) {
      final leg = graph.route(stops[i], stops[i + 1]);
      line.addAll(line.isEmpty ? leg : leg.skip(1));
    }
    final walk = _wobble(line);
    _write('${dir.path}/$name.gpx', _gpx(name, desc, walk));
    print('  $name: ${walk.length} points');
  }
}

/// One point every ~6 m, pushed sideways by up to ~4 m like phone GPS.
List<GeoPoint> _wobble(List<GeoPoint> line) {
  final enu = LocalEnu(line.first.lat, line.first.lon);
  final xy = [for (final p in line) enu.toEnu(p.lat, p.lon)];
  final out = <GeoPoint>[];
  var k = 0;
  for (var i = 0; i + 1 < xy.length; i++) {
    final a = xy[i];
    final b = xy[i + 1];
    final dx = b.east - a.east;
    final dy = b.north - a.north;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.01) continue;
    final n = math.max(1, (len / 6).round());
    for (var j = 0; j < n; j++) {
      final f = j / n;
      final off = 4 * math.sin(k * 0.7) * math.cos(k * 0.23);
      k++;
      out.add(
        enu.toLatLon(
          a.east + dx * f - dy / len * off,
          a.north + dy * f + dx / len * off,
        ),
      );
    }
  }
  return out..add(line.last);
}

void _printPoiCandidates(OsmData osm) {
  print('POI candidates (lat, lon):');
  const refs = {
    'upper-station': ('way', 1298802656),
    'forza-kuk': ('way', 1298802429),
    'montebar': ('node', 13244264796),
    'hard-rock': ('node', 13243866544),
    'bike-rental': ('node', 13836642043),
    'playground': ('way', 1443309357),
    'amphitheatre': ('way', 1443292606),
    'alpine-coaster': ('way', 1443292605),
    'pump-track': ('relation', 21083831),
    'wc': ('node', 13244016964),
    'viewpoint-1': ('node', 13244016989),
    'viewpoint-2': ('node', 13347606641),
  };
  for (final MapEntry(key: id, value: (type, ref)) in refs.entries) {
    final c = osm.centerOf(type, ref);
    print('  $id: ${c == null ? '-' : '${_round(c.lat)}, ${_round(c.lon)}'}');
  }
}

String _gpx(String name, String desc, List<GeoPoint> points) {
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<gpx version="1.1" creator="tools/make_osm_map.dart" '
      'xmlns="http://www.topografix.com/GPX/1/1">',
    )
    ..writeln('  <metadata><name>$name</name>')
    ..writeln(
      '    <desc>TODO(data) simulated walk on OpenStreetMap paths. '
      '$desc</desc></metadata>',
    )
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

// ---------------------------------------------------------------- drawing

img.Color _c(int rgb, [int a = 255]) =>
    img.ColorRgba8((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF, a);

class _Renderer {
  _Renderer(this.osm, this.proj);

  final OsmData osm;
  final MapProjection proj;
  final _rnd = math.Random(1348);
  late final img.Image _im = img.Image(
    width: proj.sizePx,
    height: proj.sizePx,
    numChannels: 4,
  );

  double get _mpp => proj.metersPerPixel;
  double _m(double meters) => meters / _mpp;

  List<Px> _px(List<GeoPoint> pts) => [
    for (final p in pts) proj.toPx(p.lat, p.lon),
  ];

  List<Px> _way(OsmWay w) => _px(osm.geometry(w));

  img.Image render() {
    _ground();
    _areas();
    _forest();
    _lines();
    _roads();
    _aerialways();
    _details();
    _buildings();
    _frame();
    return _im;
  }

  void _ground() {
    // Karst meadow with a faint mottled texture.
    final base = [0xC9, 0xD3, 0x9C];
    for (var y = 0; y < _im.height; y++) {
      for (var x = 0; x < _im.width; x++) {
        final n =
            (math.sin(x * 0.013) +
                    math.cos(y * 0.011) +
                    math.sin((x + y) * 0.004)) *
                4 +
            _rnd.nextInt(7) -
            3;
        _im.setPixelRgba(
          x,
          y,
          (base[0] + n).clamp(0, 255),
          (base[1] + n).clamp(0, 255),
          (base[2] + n * 0.6).clamp(0, 255),
          255,
        );
      }
    }
    // Scattered limestone outcrops typical of Lovćen.
    for (var i = 0; i < 2600; i++) {
      final x = _rnd.nextInt(_im.width);
      final y = _rnd.nextInt(_im.height);
      final r = 3 + _rnd.nextInt(7);
      img.fillCircle(
        _im,
        x: x + 2,
        y: y + 2,
        radius: r,
        color: _c(0x8A8F6A, 70),
        antialias: true,
      );
      img.fillCircle(
        _im,
        x: x,
        y: y,
        radius: r,
        color: _c(0xE4E1D2, 190),
        antialias: true,
      );
    }
  }

  void _fill(
    List<Px> ring,
    img.Color color, {
    img.Color? outline,
    double width = 3,
  }) {
    if (ring.length < 3) return;
    img.fillPolygon(
      _im,
      vertices: [for (final p in ring) img.Point(p.x, p.y)],
      color: color,
    );
    if (outline != null) _stroke(ring, outline, width, closed: true);
  }

  void _stroke(
    List<Px> line,
    img.Color color,
    double width, {
    bool closed = false,
  }) {
    final pts = closed && line.isNotEmpty ? [...line, line.first] : line;
    for (var i = 0; i + 1 < pts.length; i++) {
      img.drawLine(
        _im,
        x1: pts[i].x.round(),
        y1: pts[i].y.round(),
        x2: pts[i + 1].x.round(),
        y2: pts[i + 1].y.round(),
        color: color,
        thickness: width,
        antialias: true,
      );
    }
    if (width > 4) {
      for (final p in pts) {
        img.fillCircle(
          _im,
          x: p.x.round(),
          y: p.y.round(),
          radius: (width / 2).round(),
          color: color,
          antialias: true,
        );
      }
    }
  }

  void _dashed(
    List<Px> line,
    img.Color color,
    double width,
    double dash,
    double gap,
  ) {
    var on = true;
    var left = dash;
    for (var i = 0; i + 1 < line.length; i++) {
      var a = line[i];
      final b = line[i + 1];
      var segLen = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
      while (segLen > 0) {
        final step = math.min(left, segLen);
        final f = step / segLen;
        final c = (x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f);
        if (on) _stroke([a, c], color, width);
        a = c;
        segLen -= step;
        left -= step;
        if (left <= 0) {
          on = !on;
          left = on ? dash : gap;
        }
      }
    }
  }

  void _areas() {
    for (final w in osm.ways.values) {
      if (!w.closed) continue;
      final t = w.tags;
      final ring = _way(w);
      if (t['landuse'] == 'meadow' || t['natural'] == 'grassland') {
        _fill(ring, _c(0xB7CC86, 200));
      } else if (t['natural'] == 'rock' ||
          t['natural'] == 'bare_rock' ||
          t['natural'] == 'scree') {
        _fill(ring, _c(0xD8D3C2), outline: _c(0xA9A28C), width: 4);
      }
    }
    for (final w in osm.ways.values) {
      if (!w.closed) continue;
      final t = w.tags;
      final ring = _way(w);
      if (t['amenity'] == 'parking') {
        _fill(ring, _c(0xD9D4C7), outline: _c(0xA59C88), width: 5);
        _parkingLines(ring);
      } else if (t['leisure'] == 'outdoor_seating') {
        _fill(ring, _c(0xE8CFA0), outline: _c(0xB8955E), width: 4);
      } else if (t['leisure'] == 'playground') {
        _fill(ring, _c(0xF0C9A4), outline: _c(0xC88E5C), width: 5);
      } else if (t['amenity'] == 'theatre') {
        _amphitheatre(ring);
      }
    }
    for (final rel in osm.relations.values) {
      if (rel.tags['leisure'] == 'track') {
        // Asphalt pump track loops with grass islands inside.
        for (final ring in osm.rings(rel, 'outer')) {
          _fill(_px(ring), _c(0x6F6A66), outline: _c(0x4A4643), width: 4);
        }
        for (final ring in osm.rings(rel, 'inner')) {
          _fill(_px(ring), _c(0xB7CC86), outline: _c(0x4A4643), width: 3);
        }
      }
    }
  }

  void _parkingLines(List<Px> ring) {
    final xs = ring.map((p) => p.x);
    final ys = ring.map((p) => p.y);
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    for (var x = minX + 12; x < maxX - 6; x += _m(2.6)) {
      for (var y = minY + 10; y < maxY - 20; y += _m(11)) {
        if (pointInRing((x: x, y: y), ring) &&
            pointInRing((x: x, y: y + _m(4.5)), ring)) {
          _stroke([(x: x, y: y), (x: x, y: y + _m(4.5))], _c(0xFFFFFF, 200), 2);
        }
      }
    }
  }

  void _amphitheatre(List<Px> ring) {
    _fill(ring, _c(0xCFC6B0), outline: _c(0x9E927A), width: 5);
    final cx = ring.map((p) => p.x).reduce((a, b) => a + b) / ring.length;
    final cy = ring.map((p) => p.y).reduce((a, b) => a + b) / ring.length;
    // Stone terraces: concentric bands clipped to the outline.
    for (var r = 18.0; r < 200; r += 14) {
      for (var a = 0.0; a < 2 * math.pi; a += 0.02) {
        final p = (x: cx + r * math.cos(a), y: cy + r * math.sin(a));
        if (pointInRing(p, ring)) {
          _im.setPixel(p.x.round(), p.y.round(), _c(0x9E927A));
          _im.setPixel(p.x.round(), p.y.round() + 1, _c(0x9E927A));
        }
      }
    }
  }

  void _forest() {
    final rings = <List<Px>>[
      for (final w in osm.ways.values)
        if (w.closed && w.tags['natural'] == 'wood') _way(w),
      for (final rel in osm.relations.values)
        if (rel.tags['natural'] == 'wood')
          for (final r in osm.rings(rel, 'outer')) _px(r),
    ];
    for (final ring in rings) {
      _fill(ring, _c(0x7FA463));
    }
    // Canopies: jittered grid of round crowns with a shadow.
    const step = 26.0;
    for (var gy = 0.0; gy < _im.height; gy += step) {
      for (var gx = 0.0; gx < _im.width; gx += step) {
        final p = (
          x: gx + _rnd.nextDouble() * step,
          y: gy + _rnd.nextDouble() * step,
        );
        if (!rings.any((r) => _inBox(p, r) && pointInRing(p, r))) continue;
        final r = 12 + _rnd.nextInt(8);
        final tone = _rnd.nextInt(3);
        img.fillCircle(
          _im,
          x: p.x.round() + 5,
          y: p.y.round() + 6,
          radius: r,
          color: _c(0x2F4A2A, 90),
          antialias: true,
        );
        img.fillCircle(
          _im,
          x: p.x.round(),
          y: p.y.round(),
          radius: r,
          color: _c(const [0x4F7D44, 0x5E8C4C, 0x467339][tone]),
          antialias: true,
        );
        img.fillCircle(
          _im,
          x: p.x.round() - r ~/ 3,
          y: p.y.round() - r ~/ 3,
          radius: r ~/ 2,
          color: _c(0x8DB86E, 120),
          antialias: true,
        );
      }
    }
  }

  final _boxes = <List<Px>, (double, double, double, double)>{};
  bool _inBox(Px p, List<Px> ring) {
    final b = _boxes.putIfAbsent(ring, () {
      final xs = ring.map((q) => q.x);
      final ys = ring.map((q) => q.y);
      return (
        xs.reduce(math.min),
        ys.reduce(math.min),
        xs.reduce(math.max),
        ys.reduce(math.max),
      );
    });
    return p.x >= b.$1 && p.y >= b.$2 && p.x <= b.$3 && p.y <= b.$4;
  }

  void _lines() {
    for (final w in osm.ways.values) {
      final t = w.tags;
      if (t['natural'] == 'ridge') {
        _stroke(_way(w), _c(0x8C7A5B, 150), _m(3));
      } else if (t['waterway'] != null) {
        _stroke(_way(w), _c(0x6FA8C9), _m(1.2));
      } else if (t['barrier'] == 'wall') {
        _stroke(_way(w), _c(0x8E8676), _m(0.8));
      }
    }
  }

  void _roads() {
    // (width m, fill, casing) per highway type; casings first.
    final styles = <String, (double, int, int)>{
      'secondary': (7, 0xF5EEDC, 0x8F806A),
      'service': (3.6, 0xDCD6CB, 0x9C9484),
      'living_street': (3.6, 0xDCD6CB, 0x9C9484),
      'pedestrian': (3, 0xEADFC4, 0xA8977A),
      'footway': (1.8, 0xF1E6CB, 0xA8977A),
      'path': (1.6, 0xEADBB6, 0x9F8B69),
      'steps': (1.6, 0xEADBB6, 0x9F8B69),
    };
    final ways = osm.ways.values
        .where((w) => w.tags['highway'] != null && !w.closed)
        .toList();
    for (final pass in [0, 1]) {
      for (final w in ways) {
        final h = w.tags['highway']!;
        final line = _way(w);
        if (h == 'track') {
          if (pass == 1) _dashed(line, _c(0x9A7B55), _m(1.4), _m(4), _m(2.5));
          continue;
        }
        final s = styles[h];
        if (s == null) continue;
        final (width, fill, casing) = s;
        final surface = w.tags['surface'];
        final unpaved =
            surface == 'ground' || surface == 'rock' || surface == 'unpaved';
        if (pass == 0) {
          _stroke(line, _c(casing), _m(width) + 4);
        } else {
          _stroke(
            line,
            _c(unpaved && h != 'secondary' ? 0xE2CFA6 : fill),
            _m(width),
          );
        }
      }
    }
  }

  void _aerialways() {
    for (final w in osm.ways.values) {
      final a = w.tags['aerialway'];
      if (a == null || w.closed || a == 'station') continue;
      final line = _way(w);
      if (a == 'gondola' || a == 'cable_car') {
        _stroke(line, _c(0x2E2620, 200), 5);
      } else {
        _dashed(line, _c(0x3B3530), 3, 14, 8);
      }
    }
    for (final n in osm.nodes.values) {
      if (n.tags['aerialway'] == 'pylon') {
        final p = proj.toPx(n.lat, n.lon);
        img.fillRect(
          _im,
          x1: p.x.round() - 7,
          y1: p.y.round() - 7,
          x2: p.x.round() + 7,
          y2: p.y.round() + 7,
          color: _c(0x4A4440),
        );
      }
    }
  }

  void _details() {
    for (final n in osm.nodes.values) {
      final t = n.tags;
      final p = proj.toPx(n.lat, n.lon);
      final x = p.x.round();
      final y = p.y.round();
      if (t['leisure'] == 'picnic_table') {
        img.fillRect(
          _im,
          x1: x - 9,
          y1: y - 6,
          x2: x + 9,
          y2: y + 6,
          color: _c(0x8B6A45),
          radius: 2,
        );
      } else if (t['amenity'] == 'bench') {
        img.fillRect(
          _im,
          x1: x - 7,
          y1: y - 3,
          x2: x + 7,
          y2: y + 3,
          color: _c(0x8B6A45),
          radius: 1,
        );
      } else if (t['highway'] == 'street_lamp') {
        img.fillCircle(
          _im,
          x: x,
          y: y,
          radius: 4,
          color: _c(0x4A4440),
          antialias: true,
        );
        img.fillCircle(
          _im,
          x: x,
          y: y,
          radius: 2,
          color: _c(0xFFE7A3),
          antialias: true,
        );
      }
    }
  }

  void _buildings() {
    final list = [
      for (final w in osm.ways.values)
        if (w.closed && w.tags['building'] != null) w,
    ]..sort((a, b) => _maxY(_way(a)).compareTo(_maxY(_way(b))));
    for (final w in list) {
      final ring = _way(w);
      final t = w.tags;
      final levels = double.tryParse(t['building:levels'] ?? '') ?? 1;
      final h = _m(levels * 3.4) * 0.7;
      final roof = switch (t) {
        {'aerialway': 'station'} => 0x5D7FA3,
        {'amenity': 'restaurant'} || {'amenity': 'fast_food'} => 0xB5553C,
        {'building': 'retail'} => 0xC7743D,
        {'building': 'roof'} => 0xA89F8F,
        {'building': 'construction'} => 0xBDB5A6,
        {'attraction': _} => 0xD9822B,
        _ => 0xB0694A,
      };
      // Shadow, walls (darker), then the raised roof.
      _fill([
        for (final p in ring) (x: p.x + h * 0.6, y: p.y + h * 0.25),
      ], _c(0x2E2A20, 70));
      for (var i = 0; i + 1 < ring.length; i++) {
        final a = ring[i];
        final b = ring[i + 1];
        final facingViewer = b.x < a.x; // bottom edges of a clockwise ring
        _fill([
          a,
          b,
          (x: b.x, y: b.y - h),
          (x: a.x, y: a.y - h),
        ], _c(facingViewer ? 0xE9DFCB : 0xCFC3AA));
      }
      final top = [for (final p in ring) (x: p.x, y: p.y - h)];
      _fill(top, _c(roof), outline: _c(_darker(roof)), width: 3);
      // Ridge highlight.
      _stroke(
        [for (final p in top) (x: p.x - 2, y: p.y - 2)],
        _c(0xFFFFFF, 50),
        2,
        closed: true,
      );
    }
  }

  static double _maxY(List<Px> r) => r.map((p) => p.y).reduce(math.max);

  static int _darker(int rgb) {
    int ch(int s) => (((rgb >> s) & 0xFF) * 0.7).round() << s;
    return ch(16) | ch(8) | ch(0);
  }

  void _frame() {
    final s = _im.width - 1;
    img.drawRect(
      _im,
      x1: 0,
      y1: 0,
      x2: s,
      y2: s,
      color: _c(0x4A3426),
      thickness: 10,
    );
  }
}
