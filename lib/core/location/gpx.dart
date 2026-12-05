/// Minimal GPX reader (track and route points only). Pure Dart; no XML
/// package needed for the simple files we record and generate.
library;

class GpxPoint {
  const GpxPoint(this.lat, this.lon, [this.time]);

  final double lat;
  final double lon;
  final DateTime? time;
}

final _pointRe = RegExp(r'<(trkpt|rtept)\b([^>]*?)(?:/>|>([\s\S]*?)</\1\s*>)');
final _timeRe = RegExp(r'<time>\s*([^<]+?)\s*</time>');

double? _attr(String attrs, String name) {
  final m = RegExp('\\b$name\\s*=\\s*["\']([^"\']+)["\']').firstMatch(attrs);
  return m == null ? null : double.tryParse(m.group(1)!);
}

/// Track points (`trkpt`) and route points (`rtept`) in file order.
///
/// Throws [FormatException] when a point lacks `lat`/`lon` or the file has
/// fewer than two points (nothing to replay).
List<GpxPoint> parseGpx(String xml) {
  final points = <GpxPoint>[];
  for (final m in _pointRe.allMatches(xml)) {
    final lat = _attr(m.group(2)!, 'lat');
    final lon = _attr(m.group(2)!, 'lon');
    if (lat == null || lon == null) {
      throw FormatException('GPX point without lat/lon', m.group(0));
    }
    final time = switch (_timeRe.firstMatch(m.group(3) ?? '')) {
      final t? => DateTime.tryParse(t.group(1)!),
      null => null,
    };
    points.add(GpxPoint(lat, lon, time));
  }
  if (points.length < 2) {
    throw const FormatException('GPX needs at least two track points');
  }
  return points;
}
