import 'dart:math' as math;

import 'control_point.dart';
import 'geo_transform.dart';
import 'local_enu.dart';

/// Pure Dart (no Flutter), so tools/ can use it with `dart run`.

/// Affine map from local ENU metres to pixels:
///
///     x = a·e + b·n + c
///     y = d·e + f·n + g
///
/// Fitted by least squares (each pixel axis is an independent linear
/// regression on [e, n, 1]). Coordinates are centred on the control point
/// centroid, so the normal equations decouple and stay well-conditioned.
class AffineGeoTransform implements GeoTransform {
  AffineGeoTransform._(
    this._enu,
    this._a,
    this._b,
    this._c,
    this._d,
    this._f,
    this._g,
    List<ControlPoint> points,
  ) {
    residuals = List.unmodifiable([
      for (final p in points)
        () {
          final predicted = toPixel(p.lat, p.lon);
          return Residual(p, predicted.x - p.px, predicted.y - p.py);
        }(),
    ]);
    rmsePx = points.isEmpty
        ? 0
        : math.sqrt(
            residuals.fold<double>(0, (s, r) => s + r.dx * r.dx + r.dy * r.dy) /
                residuals.length,
          );
  }

  /// Fits the transform; throws [GeoFitException] when the points cannot
  /// define one (fewer than [minPoints], all on one line, or all pixels equal).
  factory AffineGeoTransform.fit(List<ControlPoint> points) {
    if (points.length < minPoints) {
      throw GeoFitException(
        'Need at least $minPoints control points, got ${points.length}.',
      );
    }
    final enu = LocalEnu.centroidOf(
      points.map((p) => (lat: p.lat, lon: p.lon)),
    );
    final e = [for (final p in points) enu.toEnu(p.lat, p.lon).east];
    final n = [for (final p in points) enu.toEnu(p.lat, p.lon).north];
    final m = points.length;

    // Centre everything; the intercepts are then just the pixel means.
    final eMean = e.reduce((s, v) => s + v) / m;
    final nMean = n.reduce((s, v) => s + v) / m;
    final xMean = points.fold<double>(0, (s, p) => s + p.px) / m;
    final yMean = points.fold<double>(0, (s, p) => s + p.py) / m;

    var see = 0.0, snn = 0.0, sen = 0.0;
    var sex = 0.0, snx = 0.0, sey = 0.0, sny = 0.0;
    for (var i = 0; i < m; i++) {
      final de = e[i] - eMean;
      final dn = n[i] - nMean;
      final dx = points[i].px - xMean;
      final dy = points[i].py - yMean;
      see += de * de;
      snn += dn * dn;
      sen += de * dn;
      sex += de * dx;
      snx += dn * dx;
      sey += de * dy;
      sny += dn * dy;
    }

    // Collinear ground points make the 2x2 system singular.
    final det = see * snn - sen * sen;
    final scale = see + snn;
    if (scale == 0 || det <= 1e-9 * scale * scale) {
      throw const GeoFitException(
        'Control points lie on one line (or one spot); spread them out.',
      );
    }

    final a = (sex * snn - snx * sen) / det;
    final b = (snx * see - sex * sen) / det;
    final d = (sey * snn - sny * sen) / det;
    final f = (sny * see - sey * sen) / det;
    final c = xMean - a * eMean - b * nMean;
    final g = yMean - d * eMean - f * nMean;

    if ((a * f - b * d).abs() < 1e-12) {
      throw const GeoFitException(
        'Pixel positions are degenerate (all on one line or one spot).',
      );
    }
    return AffineGeoTransform._(enu, a, b, c, d, f, g, points);
  }

  /// Minimum number of control points (6 unknowns, 2 equations per point).
  static const minPoints = 3;

  final LocalEnu _enu;
  final double _a, _b, _c, _d, _f, _g;

  @override
  late final List<Residual> residuals;

  @override
  late final double rmsePx;

  @override
  PixelXY toPixel(double lat, double lon) {
    final p = _enu.toEnu(lat, lon);
    return (
      x: _a * p.east + _b * p.north + _c,
      y: _d * p.east + _f * p.north + _g,
    );
  }

  @override
  GeoPoint toLatLon(double x, double y) {
    final det = _a * _f - _b * _d;
    final rx = x - _c;
    final ry = y - _g;
    final east = (_f * rx - _b * ry) / det;
    final north = (_a * ry - _d * rx) / det;
    return _enu.toLatLon(east, north);
  }

  @override
  double get metersPerPixel => 1 / math.sqrt((_a * _f - _b * _d).abs());
}
