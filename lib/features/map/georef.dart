import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/affine_geo_transform.dart';
import '../../core/geo/area_zone.dart';
import '../../core/geo/control_point.dart';
import '../../core/geo/geo_transform.dart';
import '../../core/geo/geojson.dart';
import '../../core/geo/path_snapper.dart';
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

const pathsAsset = 'assets/data/paths.geojson';
const areaAsset = 'assets/data/area.geojson';

/// Trails (WGS84) for snapping and the debug overlay.
final trailsProvider = FutureProvider<List<GeoLine>>(
  (ref) async => parseGeoJsonLines(await rootBundle.loadString(pathsAsset)),
  retry: noRetry,
);

final pathSnapperProvider = FutureProvider<PathSnapper>(
  (ref) async => PathSnapper(await ref.watch(trailsProvider.future)),
  retry: noRetry,
);

/// The plateau outline ("is the user at the upper station?").
final areaZoneProvider = FutureProvider<AreaZone>(
  (ref) async =>
      AreaZone(parseGeoJsonPolygons(await rootBundle.loadString(areaAsset))),
  retry: noRetry,
);
