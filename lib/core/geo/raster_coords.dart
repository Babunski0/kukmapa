import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Converts between illustration pixels and flutter_map [CrsSimple] LatLng,
/// like Leaflet's `RasterCoords`: a pixel of the source image is a point of
/// the CRS at [maxZoom] (where the tiles are at native resolution).
///
/// With flutter_map's CrsSimple (scale 256·2^z) the whole image maps into
/// lat ∈ [-height/2^maxZoom/256, 0] and lng ∈ [0, width/2^maxZoom/256],
/// which always stays within valid LatLng ranges.
class RasterCoords {
  const RasterCoords({
    required this.width,
    required this.height,
    required this.maxZoom,
    this.crs = const CrsSimple(),
  });

  /// Image size in native pixels.
  final int width;
  final int height;

  /// Zoom level at which one tile pixel is one image pixel.
  final int maxZoom;

  final Crs crs;

  LatLng pixelToLatLng(Offset pixel) =>
      crs.offsetToLatLng(pixel, maxZoom.toDouble());

  Offset latLngToPixel(LatLng latLng) =>
      crs.latLngToOffset(latLng, maxZoom.toDouble());

  /// Whole image: south-west is the bottom-left pixel, north-east the top-right.
  LatLngBounds get bounds => LatLngBounds(
    pixelToLatLng(Offset(0, height.toDouble())),
    pixelToLatLng(Offset(width.toDouble(), 0)),
  );

  LatLng get center => pixelToLatLng(Offset(width / 2, height / 2));

  /// Lowest zoom at which the image still covers a [viewport] of this size
  /// (in logical px), so no area outside the map is ever visible.
  double coverZoom(Size viewport) {
    if (viewport.isEmpty) return 0;
    final ratio = math.max(viewport.width / width, viewport.height / height);
    return maxZoom + math.log(ratio) / math.ln2;
  }
}
