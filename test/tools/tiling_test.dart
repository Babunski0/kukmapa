import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../tools/src/tiling.dart';

void main() {
  group('maxZoomFor', () {
    test('matches ceil(log2(max(w, h) / 256))', () {
      expect(maxZoomFor(1, 1), 0);
      expect(maxZoomFor(256, 256), 0);
      expect(maxZoomFor(257, 10), 1);
      expect(maxZoomFor(4096, 4096), 4);
      expect(maxZoomFor(4000, 6000), 5);
      expect(maxZoomFor(8192, 100), 5);
      expect(maxZoomFor(8193, 100), 6);
    });
  });

  test('tilesAcross rounds partial tiles up', () {
    expect(tilesAcross(6000, 5, 5), 24);
    expect(tilesAcross(6000, 4, 5), 12);
    expect(tilesAcross(6000, 0, 5), 1);
    expect(tilesAcross(4096, 4, 4), 16);
  });

  group('writeTiles', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('tiles_test'));
    tearDown(() => tmp.deleteSync(recursive: true));

    img.Image readTile(int z, int x, int y) =>
        img.decodePng(File('${tmp.path}/$z/$x/$y.png').readAsBytesSync())!;

    test('XYZ layout, transparent padding and metadata', () {
      final red = img.ColorRgb8(255, 0, 0);
      final source = img.Image(width: 300, height: 200)..clear(red);

      final meta = writeTiles(source, tmp);

      expect(meta.toJson(), {
        'width': 300,
        'height': 200,
        'maxZoom': 1,
        'tileSize': 256,
      });
      final files =
          tmp
              .listSync(recursive: true)
              .whereType<File>()
              .map(
                (f) =>
                    f.path.substring(tmp.path.length + 1).replaceAll(r'\', '/'),
              )
              .toList()
            ..sort();
      expect(files, ['0/0/0.png', '1/0/0.png', '1/1/0.png']);

      // Native zoom: second column holds image x 256..299.
      final edge = readTile(1, 1, 0);
      expect(edge.width, 256);
      expect(edge.height, 256);
      expect(edge.getPixel(43, 199).a, 255);
      expect(edge.getPixel(43, 199).r, 255);
      expect(edge.getPixel(44, 0).a, 0, reason: 'right of the image');
      expect(edge.getPixel(0, 200).a, 0, reason: 'below the image');

      // Zoom 0: image halved to 150x100, rest transparent.
      final overview = readTile(0, 0, 0);
      expect(overview.getPixel(149, 99).a, 255);
      expect(overview.getPixel(150, 50).a, 0);
      expect(overview.getPixel(50, 100).a, 0);
    });

    test('removes stale tiles from a previous run', () {
      File('${tmp.path}/9/9/9.png').createSync(recursive: true);
      writeTiles(img.Image(width: 10, height: 10), tmp);
      expect(File('${tmp.path}/9/9/9.png').existsSync(), isFalse);
      expect(File('${tmp.path}/0/0/0.png').existsSync(), isTrue);
    });
  });

  test('replaceTileAssetBlock lists every {z}/{x}/ folder', () {
    const pubspec =
        '''
flutter:
  assets:
    - assets/map/map_meta.json
$pubspecBlockStart
    - assets/map/tiles/old/
$pubspecBlockEnd
    - other/
''';
    const meta = MapMetaData(
      width: 300,
      height: 200,
      maxZoom: 1,
      tileSize: 256,
    );
    final updated = replaceTileAssetBlock(pubspec, 'assets/map/tiles', meta);
    expect(updated, '''
flutter:
  assets:
    - assets/map/map_meta.json
$pubspecBlockStart
    - assets/map/tiles/0/0/
    - assets/map/tiles/1/0/
    - assets/map/tiles/1/1/
$pubspecBlockEnd
    - other/
''');
    expect(
      () => replaceTileAssetBlock('flutter:\n', 'x', meta),
      throwsFormatException,
    );
  });
}
