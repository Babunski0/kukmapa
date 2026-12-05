// Cuts a large map illustration into XYZ tiles for flutter_map.
//
// Usage (from the project root):
//   dart run tools/make_tiles.dart <image.png> [--attribution "text"]
//
// --attribution: credit the app shows on the map, required when the image
// is derived from licensed data (OpenStreetMap: "© OpenStreetMap
// contributors").
//
// Writes assets/map/tiles/{z}/{x}/{y}.png, assets/map/map_meta.json and the
// list of tile folders in pubspec.yaml. Same layout as
// `gdal2tiles.py --xyz -p raster -w none`, without Python or GDAL.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:image/image.dart' as img;

import 'src/tiling.dart';

const _tilesDir = 'assets/map/tiles';
const _metaFile = 'assets/map/map_meta.json';
const _pubspec = 'pubspec.yaml';

void main(List<String> args) {
  final attrAt = args.indexOf('--attribution');
  final attribution = attrAt >= 0 && attrAt + 1 < args.length
      ? args[attrAt + 1]
      : null;
  final rest = [
    for (var i = 0; i < args.length; i++)
      if (attrAt < 0 || (i != attrAt && i != attrAt + 1)) args[i],
  ];
  if (rest.length != 1 || rest.first == '-h' || rest.first == '--help') {
    print(
      'Usage: dart run tools/make_tiles.dart <image.png> '
      '[--attribution "text"]',
    );
    exit(rest.length == 1 ? 0 : 64);
  }
  final input = File(rest.first);
  if (!input.existsSync()) {
    stderr.writeln('File not found: ${input.path}');
    exit(66);
  }
  if (!File(_pubspec).existsSync()) {
    stderr.writeln('Run this from the project root (no $_pubspec here).');
    exit(64);
  }

  print('Reading ${input.path} ...');
  final source = img.decodeImage(input.readAsBytesSync());
  if (source == null) {
    stderr.writeln('Not a supported image: ${input.path}');
    exit(65);
  }

  final watch = Stopwatch()..start();
  final meta = writeTiles(
    source,
    Directory(_tilesDir),
    log: print,
  ).withAttribution(attribution);
  writeMeta(meta, File(_metaFile));

  final pubspec = File(_pubspec);
  pubspec.writeAsStringSync(
    replaceTileAssetBlock(pubspec.readAsStringSync(), _tilesDir, meta),
  );

  print(
    'Done in ${watch.elapsed.inSeconds} s: ${meta.width}x${meta.height} px, '
    'maxZoom ${meta.maxZoom}. Updated $_metaFile and $_pubspec.',
  );
}
