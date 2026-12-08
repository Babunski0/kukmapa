// Cuts a large map illustration into XYZ tiles for flutter_map.
//
// Usage (from the project root):
//   dart run tools/make_tiles.dart <image.png> [--attribution "text"]
//       [--start x,y,size]
//
// --attribution: credit the app shows on the map, required when the image
// is derived from licensed data (OpenStreetMap: "© OpenStreetMap
// contributors").
// --start: what the map shows when it opens, a centre pixel and the side of
// a square in image pixels that fits the screen (e.g. 1300,2650,900).
// Without it the whole image is shown.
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
const _options = {'--attribution', '--start'};

void main(List<String> args) {
  final options = <String, String>{};
  final rest = <String>[];
  for (var i = 0; i < args.length; i++) {
    if (_options.contains(args[i]) && i + 1 < args.length) {
      options[args[i]] = args[++i];
    } else {
      rest.add(args[i]);
    }
  }
  final startText = options['--start'];
  final start = startText == null ? null : StartView.parse(startText);
  if (rest.length != 1 ||
      rest.first == '-h' ||
      rest.first == '--help' ||
      (startText != null && start == null)) {
    print(
      'Usage: dart run tools/make_tiles.dart <image.png> '
      '[--attribution "text"] [--start x,y,size]',
    );
    exit(rest.length == 1 && startText == null ? 0 : 64);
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
  ).withOptions(attribution: options['--attribution'], start: start);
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
