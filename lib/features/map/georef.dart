import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/affine_geo_transform.dart';
import '../../core/geo/control_point.dart';
import '../../core/geo/geo_transform.dart';
import '../../core/utils/no_retry.dart';

const controlPointsAsset = 'assets/data/control_points.json';

final controlPointsProvider = FutureProvider<List<ControlPoint>>(
  (ref) async =>
      parseControlPoints(await rootBundle.loadString(controlPointsAsset)),
  retry: noRetry,
);

/// GPS -> illustration pixel transform fitted from the control points.
///
/// Fails with [GeoFitException] when the points cannot define one; the map
/// then still works, only GPS-positioned content is not shown.
final geoTransformProvider = FutureProvider<GeoTransform>(
  (ref) async =>
      AffineGeoTransform.fit(await ref.watch(controlPointsProvider.future)),
  retry: noRetry,
);
