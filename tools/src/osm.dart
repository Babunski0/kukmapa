/// Reading an OpenStreetMap API extract (`/api/0.6/map.json`) and the
/// geometry helpers the map renderer needs. Pure Dart.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:lovcen_mapa/core/geo/geo_transform.dart';
import 'package:lovcen_mapa/core/geo/local_enu.dart';

typedef Px = ({double x, double y});

class OsmNode {
  const OsmNode(this.id, this.lat, this.lon, this.tags);
  final int id;
  final double lat;
  final double lon;
  final Map<String, String> tags;
}

class OsmWay {
  const OsmWay(this.id, this.nodeIds, this.tags);
  final int id;
  final List<int> nodeIds;
  final Map<String, String> tags;

  bool get closed => nodeIds.length > 3 && nodeIds.first == nodeIds.last;
}

class OsmMember {
  const OsmMember(this.type, this.ref, this.role);
  final String type;
  final int ref;
  final String role;
}

class OsmRelation {
  const OsmRelation(this.id, this.members, this.tags);
  final int id;
  final List<OsmMember> members;
  final Map<String, String> tags;
}

class OsmData {
  OsmData._(this.nodes, this.ways, this.relations);

  factory OsmData.parse(String json) {
    final nodes = <int, OsmNode>{};
    final ways = <int, OsmWay>{};
    final relations = <int, OsmRelation>{};
    final root = jsonDecode(json) as Map<String, Object?>;
    for (final e in (root['elements']! as List).cast<Map<String, Object?>>()) {
      final id = e['id']! as int;
      final tags = {
        for (final MapEntry(:key, :value)
            in ((e['tags'] as Map<String, Object?>?) ?? const {}).entries)
          key: '$value',
      };
      switch (e['type']) {
        case 'node':
          nodes[id] = OsmNode(
            id,
            (e['lat']! as num).toDouble(),
            (e['lon']! as num).toDouble(),
            tags,
          );
        case 'way':
          ways[id] = OsmWay(id, (e['nodes']! as List).cast<int>(), tags);
        case 'relation':
          relations[id] = OsmRelation(id, [
            for (final m
                in (e['members']! as List).cast<Map<String, Object?>>())
              OsmMember(
                m['type']! as String,
                m['ref']! as int,
                m['role']! as String,
              ),
          ], tags);
      }
    }
    return OsmData._(nodes, ways, relations);
  }

  final Map<int, OsmNode> nodes;
  final Map<int, OsmWay> ways;
  final Map<int, OsmRelation> relations;

  /// Node coordinates of [way]; nodes missing from the extract are skipped.
  List<GeoPoint> geometry(OsmWay way) => [
    for (final id in way.nodeIds)
      if (nodes[id] case final n?) (lat: n.lat, lon: n.lon),
  ];

  /// Closed rings of a multipolygon relation with [role] (`outer` or
  /// `inner`), joining split member ways end to end. Rings that cannot be
  /// closed (members outside the extract) are dropped.
  List<List<GeoPoint>> rings(OsmRelation rel, String role) {
    final open = <List<int>>[];
    final done = <List<int>>[];
    for (final m in rel.members) {
      if (m.type != 'way' || m.role != role) continue;
      final w = ways[m.ref];
      if (w == null) continue;
      if (w.closed) {
        done.add(w.nodeIds);
      } else {
        open.add(List.of(w.nodeIds));
      }
    }
    while (open.isNotEmpty) {
      final ring = open.removeLast();
      var grew = true;
      while (ring.first != ring.last && grew) {
        grew = false;
        for (var i = 0; i < open.length; i++) {
          final o = open[i];
          if (o.first == ring.last) {
            ring.addAll(o.skip(1));
          } else if (o.last == ring.last) {
            ring.addAll(o.reversed.skip(1));
          } else if (o.last == ring.first) {
            ring.insertAll(0, o.take(o.length - 1));
          } else if (o.first == ring.first) {
            ring.insertAll(0, o.reversed.take(o.length - 1));
          } else {
            continue;
          }
          open.removeAt(i);
          grew = true;
          break;
        }
      }
      if (ring.first == ring.last) done.add(ring);
    }
    return [
      for (final r in done)
        if (r.every(nodes.containsKey))
          [for (final id in r) (lat: nodes[id]!.lat, lon: nodes[id]!.lon)],
    ];
  }

  /// Centre of a node, way or relation (mean of its outer points).
  GeoPoint? centerOf(String type, int id) {
    final pts = switch (type) {
      'node' => [if (nodes[id] case final n?) (lat: n.lat, lon: n.lon)],
      'way' => switch (ways[id]) {
        final w? => geometry(w).take(w.closed ? w.nodeIds.length - 1 : 1 << 30),
        null => const <GeoPoint>[],
      },
      _ => [
        if (relations[id] case final r?)
          for (final ring in rings(r, 'outer')) ...ring.skip(1),
      ],
    }.toList();
    if (pts.isEmpty) return null;
    return (
      lat: pts.map((p) => p.lat).reduce((a, b) => a + b) / pts.length,
      lon: pts.map((p) => p.lon).reduce((a, b) => a + b) / pts.length,
    );
  }
}

/// North-up local projection of a square area onto a square image.
class MapProjection {
  MapProjection({
    required GeoPoint center,
    required this.extentMeters,
    required this.sizePx,
  }) : _enu = LocalEnu(center.lat, center.lon);

  final double extentMeters;
  final int sizePx;
  final LocalEnu _enu;

  double get metersPerPixel => extentMeters / sizePx;

  Px toPx(double lat, double lon) {
    final e = _enu.toEnu(lat, lon);
    return (
      x: (e.east + extentMeters / 2) / metersPerPixel,
      y: (extentMeters / 2 - e.north) / metersPerPixel,
    );
  }

  GeoPoint toGeo(double x, double y) => _enu.toLatLon(
    x * metersPerPixel - extentMeters / 2,
    extentMeters / 2 - y * metersPerPixel,
  );
}

/// Even-odd point in polygon (pixels).
bool pointInRing(Px p, List<Px> ring) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i];
    final b = ring[j];
    if ((a.y > p.y) != (b.y > p.y) &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

/// Convex hull (monotone chain), counter-clockwise.
List<Px> convexHull(List<Px> points) {
  final p = [...points]
    ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  if (p.length < 3) return p;
  double cross(Px o, Px a, Px b) =>
      (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
  final lower = <Px>[];
  for (final q in p) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  final upper = <Px>[];
  for (final q in p.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  return [...lower..removeLast(), ...upper..removeLast()];
}

/// Moves every vertex of a convex [ring] [by] pixels away from its centroid.
List<Px> inflate(List<Px> ring, double by) {
  final cx = ring.map((p) => p.x).reduce((a, b) => a + b) / ring.length;
  final cy = ring.map((p) => p.y).reduce((a, b) => a + b) / ring.length;
  return [
    for (final p in ring)
      () {
        final d = math.sqrt(math.pow(p.x - cx, 2) + math.pow(p.y - cy, 2));
        return d == 0
            ? p
            : (x: p.x + (p.x - cx) / d * by, y: p.y + (p.y - cy) / d * by);
      }(),
  ];
}

/// Walking graph of OSM highways: shortest routes between points.
class WayGraph {
  WayGraph(OsmData osm, bool Function(OsmWay) include) : _osm = osm {
    for (final w in osm.ways.values) {
      if (!include(w)) continue;
      for (var i = 0; i + 1 < w.nodeIds.length; i++) {
        final a = w.nodeIds[i];
        final b = w.nodeIds[i + 1];
        if (!osm.nodes.containsKey(a) || !osm.nodes.containsKey(b)) continue;
        final d = _dist(a, b);
        (_edges[a] ??= {})[b] = d;
        (_edges[b] ??= {})[a] = d;
      }
    }
  }

  final OsmData _osm;
  final _edges = <int, Map<int, double>>{};

  double _dist(int a, int b) {
    final na = _osm.nodes[a]!;
    final nb = _osm.nodes[b]!;
    final e = LocalEnu(na.lat, na.lon).toEnu(nb.lat, nb.lon);
    return math.sqrt(e.east * e.east + e.north * e.north);
  }

  int nearest(GeoPoint p) {
    final enu = LocalEnu(p.lat, p.lon);
    var best = -1;
    var bestD = double.infinity;
    for (final id in _edges.keys) {
      final n = _osm.nodes[id]!;
      final e = enu.toEnu(n.lat, n.lon);
      final d = e.east * e.east + e.north * e.north;
      if (d < bestD) {
        bestD = d;
        best = id;
      }
    }
    return best;
  }

  /// Dijkstra; throws when the points are not connected.
  List<GeoPoint> route(GeoPoint from, GeoPoint to) {
    final s = nearest(from);
    final t = nearest(to);
    final dist = <int, double>{s: 0};
    final prev = <int, int>{};
    final queue = SplayTreeSet<(double, int)>(
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    )..add((0, s));
    while (queue.isNotEmpty) {
      final (d, u) = queue.first;
      queue.remove(queue.first);
      if (u == t) break;
      if (d > (dist[u] ?? double.infinity)) continue;
      for (final MapEntry(key: v, value: w) in _edges[u]!.entries) {
        final nd = d + w;
        if (nd < (dist[v] ?? double.infinity)) {
          dist[v] = nd;
          prev[v] = u;
          queue.add((nd, v));
        }
      }
    }
    if (!dist.containsKey(t)) {
      throw StateError('No path between $from and $to');
    }
    final ids = [t];
    while (ids.last != s) {
      ids.add(prev[ids.last]!);
    }
    return [
      for (final id in ids.reversed)
        (lat: _osm.nodes[id]!.lat, lon: _osm.nodes[id]!.lon),
    ];
  }
}
