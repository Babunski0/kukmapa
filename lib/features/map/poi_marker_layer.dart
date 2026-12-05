import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/geo/geo_transform.dart';
import '../../core/geo/raster_coords.dart';
import '../poi/model/poi.dart';
import '../poi/poi_style.dart';

/// Illustration pixel of a POI. GPS positions go through [transform];
/// without one (georeferencing failed) they cannot be placed: `null`.
PixelXY? poiPixel(Poi poi, GeoTransform? transform) => switch (poi.pos) {
  PixelPosition(:final x, :final y) => (x: x, y: y),
  GpsPosition(:final lat, :final lon) => transform?.toPixel(lat, lon),
};

/// Map (CrsSimple) position of a POI, or `null` when it cannot be placed.
LatLng? poiLatLng(Poi poi, RasterCoords coords, GeoTransform? transform) {
  final px = poiPixel(poi, transform);
  return px == null ? null : coords.pixelToLatLng(Offset(px.x, px.y));
}

/// Category badges for [pois]; names appear from [labelZoom] upwards.
class PoiMarkerLayer extends StatelessWidget {
  const PoiMarkerLayer({
    super.key,
    required this.pois,
    required this.coords,
    required this.transform,
    required this.labelZoom,
    required this.onTap,
  });

  final List<Poi> pois;
  final RasterCoords coords;
  final GeoTransform? transform;
  final double labelZoom;
  final ValueChanged<Poi> onTap;

  static const badgeSize = 40.0;
  static const _labelWidth = 150.0;
  static const _height = 2 * (badgeSize / 2 + 30);

  @override
  Widget build(BuildContext context) {
    final showLabels = MapCamera.of(context).zoom >= labelZoom;
    final lang = Localizations.localeOf(context).languageCode;
    return MarkerLayer(
      markers: [
        for (final poi in pois)
          if (poiLatLng(poi, coords, transform) case final point?)
            Marker(
              key: ValueKey(poi.id),
              point: point,
              width: _labelWidth,
              height: _height,
              child: _PoiMarker(
                poi: poi,
                label: showLabels ? poi.name.resolve(lang) : null,
                onTap: () => onTap(poi),
              ),
            ),
      ],
    );
  }
}

class _PoiMarker extends StatelessWidget {
  const _PoiMarker({
    required this.poi,
    required this.label,
    required this.onTap,
  });

  final Poi poi;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The badge sits on the exact point (marker center); the label hangs below.
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Semantics(
          button: true,
          label: poi.name.resolve(Localizations.localeOf(context).languageCode),
          child: GestureDetector(
            onTap: onTap,
            child: PoiBadge(poi: poi, size: PoiMarkerLayer.badgeSize),
          ),
        ),
        if (label case final text?)
          Positioned(
            top: PoiMarkerLayer._height / 2 + PoiMarkerLayer.badgeSize / 2 + 2,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: PoiMarkerLayer._labelWidth,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.parchment.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.bark,
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
