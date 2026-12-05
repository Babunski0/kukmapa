import 'dart:math' as math;

import 'control_point.dart';

/// Pure Dart (no Flutter), so tools/ can use it with `dart run`.

/// Pixel on the original illustration (origin top-left, y down).
typedef PixelXY = ({double x, double y});

/// WGS84 degrees.
typedef GeoPoint = ({double lat, double lon});

/// Maps GPS positions to illustration pixels and back.
///
/// [AffineGeoTransform] is the first implementation; a homography can be
/// added later behind the same interface if the artwork's perspective needs it.
abstract interface class GeoTransform {
  PixelXY toPixel(double lat, double lon);

  GeoPoint toLatLon(double x, double y);

  /// Fit quality: root mean square of the control point residuals, in px.
  double get rmsePx;

  /// Per-point error of the fit (predicted minus measured pixel).
  List<Residual> get residuals;

  /// Approximate ground size of one illustration pixel, in metres.
  double get metersPerPixel;
}

class Residual {
  const Residual(this.point, this.dx, this.dy);

  final ControlPoint point;
  final double dx;
  final double dy;

  double get distancePx => math.sqrt(dx * dx + dy * dy);
}

/// The control points cannot define a transform (too few or collinear).
class GeoFitException implements Exception {
  const GeoFitException(this.message);
  final String message;

  @override
  String toString() => 'GeoFitException: $message';
}
