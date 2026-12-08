import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';

import '../../helpers.dart';

MapCamera cameraOf(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

void main() {
  testWidgets('without a start view the whole image is shown', (tester) async {
    await pumpApp(tester);
    final camera = cameraOf(tester);
    final coords = testMeta.rasterCoords;
    expect(camera.zoom, closeTo(coords.coverZoom(camera.nonRotatedSize), 0.01));
  });

  testWidgets('the map opens on the start view', (tester) async {
    const meta = MapMeta(
      width: 4096,
      height: 4096,
      maxZoom: 4,
      tileSize: 256,
      start: MapStartView(x: 1000, y: 1500, size: 800),
    );
    await pumpApp(tester, loadMeta: () async => meta);
    final camera = cameraOf(tester);
    // The phone is 400 logical px wide: 800 image px fit at zoom 4 - 1.
    expect(camera.nonRotatedSize.width, 400);
    expect(camera.zoom, closeTo(3, 1e-9));
    final center = meta.rasterCoords.latLngToPixel(camera.center);
    expect(center.dx, closeTo(1000, 0.5));
    expect(center.dy, closeTo(1500, 0.5));
  });

  test('the start square fits the shorter side of the screen', () {
    const start = MapStartView(x: 0, y: 0, size: 800);
    expect(start.zoomFor(const Size(400, 866), 4), closeTo(3, 1e-9));
    expect(start.zoomFor(const Size(1600, 800), 4), closeTo(4, 1e-9));
  });

  test('start view is read from map_meta.json', () {
    final meta = MapMeta.fromJson({
      'width': 10,
      'height': 10,
      'maxZoom': 0,
      'tileSize': 256,
      'start': {'x': 1, 'y': 2, 'size': 3},
    });
    expect(meta.start?.x, 1);
    expect(meta.start?.y, 2);
    expect(meta.start?.size, 3);
  });
}
