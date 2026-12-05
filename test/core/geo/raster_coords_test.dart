import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lovcen_mapa/core/geo/raster_coords.dart';

void main() {
  const coords = RasterCoords(width: 4096, height: 4096, maxZoom: 4);
  // flutter_map CrsSimple scale at zoom 4: 256 * 2^4.
  const scale = 4096.0;

  group('RasterCoords', () {
    test('top-left pixel is the CRS origin', () {
      expect(coords.pixelToLatLng(Offset.zero), const LatLng(0, 0));
    });

    test('pixel maps to (lat = -y/scale, lng = x/scale)', () {
      final p = coords.pixelToLatLng(const Offset(2048, 1024));
      expect(p.longitude, closeTo(2048 / scale, 1e-12));
      expect(p.latitude, closeTo(-1024 / scale, 1e-12));
    });

    test('pixel -> LatLng -> pixel round trip', () {
      const rect = RasterCoords(width: 6000, height: 4000, maxZoom: 5);
      for (final px in const [
        Offset(0, 0),
        Offset(5999.5, 3999.5),
        Offset(1234.25, 87.75),
        Offset(3000, 2000),
      ]) {
        final back = rect.latLngToPixel(rect.pixelToLatLng(px));
        expect(back.dx, closeTo(px.dx, 1e-9));
        expect(back.dy, closeTo(px.dy, 1e-9));
      }
    });

    test('bounds span the whole image', () {
      const rect = RasterCoords(width: 6000, height: 4000, maxZoom: 5);
      final b = rect.bounds;
      expect(b.north, closeTo(0, 1e-12));
      expect(b.west, closeTo(0, 1e-12));
      expect(b.south, closeTo(-4000 / 8192, 1e-12));
      expect(b.east, closeTo(6000 / 8192, 1e-12));
      expect(rect.latLngToPixel(rect.center), const Offset(3000, 2000));
    });

    test('pixel lands in the same tile as the tile layout at every zoom', () {
      // At zoom z the native pixel p is at p / 2^(maxZoom - z) on screen, so
      // tile x = floor(p / (256 * 2^(maxZoom - z))) – the gdal2tiles layout.
      const px = Offset(3000, 1500);
      final latLng = coords.pixelToLatLng(px);
      for (var z = 0; z <= coords.maxZoom; z++) {
        final screen = coords.crs.latLngToOffset(latLng, z.toDouble());
        final divisor = 1 << (coords.maxZoom - z);
        expect(screen.dx, closeTo(px.dx / divisor, 1e-9));
        expect(screen.dy, closeTo(px.dy / divisor, 1e-9));
      }
    });

    test('coverZoom: image exactly covers the viewport', () {
      expect(coords.coverZoom(const Size(4096, 4096)), closeTo(4, 1e-12));
      expect(coords.coverZoom(const Size(2048, 1024)), closeTo(3, 1e-12));
      // Portrait phone: the taller side decides (4 + log2(800 / 4096)).
      expect(coords.coverZoom(const Size(400, 800)), closeTo(1.6439, 1e-4));
      expect(coords.coverZoom(Size.zero), 0);
    });
  });
}
