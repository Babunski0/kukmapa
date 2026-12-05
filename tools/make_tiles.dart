// Cuts a large map illustration into XYZ tiles for flutter_map.
//
// Usage (from the project root):
//   dart run tools/make_tiles.dart <image.png>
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
  if (args.length != 1 || args.first == '-h' || args.first == '--help') {
    print('Usage: dart run tools/make_tiles.dart <image.png>');
    exit(args.length == 1 ? 0 : 64);
  }
  final input = File(args.first);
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
  final meta = writeTiles(source, Directory(_tilesDir), log: print);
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
