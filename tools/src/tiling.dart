/// Pure-Dart tiling, equivalent to `gdal2tiles.py --xyz -p raster -w none`.
///
/// Layout: the source image is the native resolution at [maxZoom]; each lower
/// zoom halves it. Tile (z, x, y) has its origin at the top-left (XYZ), is
/// [tileSize] px square and edge tiles are padded with transparent pixels.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const defaultTileSize = 256;

/// Smallest zoom at which the longer image side fits in the tile grid:
/// `ceil(log2(max(w, h) / tileSize))`, never below 0.
int maxZoomFor(int width, int height, {int tileSize = defaultTileSize}) {
  final longest = math.max(width, height);
  var zoom = 0;
  while (tileSize * (1 << zoom) < longest) {
    zoom++;
  }
  return zoom;
}

/// Number of tiles needed along a side of [pixels] native px at [zoom].
int tilesAcross(
  int pixels,
  int zoom,
  int maxZoom, {
  int tileSize = defaultTileSize,
}) {
  final nativePerTile = tileSize * (1 << (maxZoom - zoom));
  return (pixels + nativePerTile - 1) ~/ nativePerTile;
}

/// Size of the whole image (in px) when rendered at [zoom].
int scaledSize(int pixels, int zoom, int maxZoom) {
  final divisor = 1 << (maxZoom - zoom);
  return math.max(1, (pixels + divisor - 1) ~/ divisor);
}

class MapMetaData {
  const MapMetaData({
    required this.width,
    required this.height,
    required this.maxZoom,
    required this.tileSize,
    this.attribution,
    this.start,
  });

  final int width;
  final int height;
  final int maxZoom;
  final int tileSize;

  /// Credit the app must show for the map image (e.g. OpenStreetMap).
  final String? attribution;

  /// What the map shows when it opens; `null` shows the whole image.
  final StartView? start;

  MapMetaData withOptions({String? attribution, StartView? start}) =>
      MapMetaData(
        width: width,
        height: height,
        maxZoom: maxZoom,
        tileSize: tileSize,
        attribution: attribution,
        start: start,
      );

  Map<String, Object> toJson() => {
    'width': width,
    'height': height,
    'maxZoom': maxZoom,
    'tileSize': tileSize,
    'attribution': ?attribution,
    'start': ?start?.toJson(),
  };
}

/// Opening view: centre pixel ([x], [y]) and the side of the square (image
/// pixels) that fits on the screen.
class StartView {
  const StartView(this.x, this.y, this.size);

  /// Parses `x,y,size`; `null` when malformed.
  static StartView? parse(String text) {
    final v = text.split(',').map((s) => num.tryParse(s.trim())).toList();
    if (v.length != 3 || v.any((n) => n == null) || v[2]! <= 0) return null;
    return StartView(v[0]!, v[1]!, v[2]!);
  }

  final num x;
  final num y;
  final num size;

  Map<String, Object> toJson() => {'x': x, 'y': y, 'size': size};
}

/// Cuts [source] into `{outDir}/{z}/{x}/{y}.png` for zoom 0..maxZoom.
///
/// Deletes [outDir] first so stale tiles from a bigger image never linger.
/// Reports progress through [log].
MapMetaData writeTiles(
  img.Image source,
  Directory outDir, {
  int tileSize = defaultTileSize,
  void Function(String message)? log,
}) {
  final rgba = source.numChannels == 4
      ? source
      : source.convert(numChannels: 4, alpha: 255);
  final width = rgba.width;
  final height = rgba.height;
  final maxZoom = maxZoomFor(width, height, tileSize: tileSize);

  if (outDir.existsSync()) outDir.deleteSync(recursive: true);

  for (var z = maxZoom; z >= 0; z--) {
    final level = z == maxZoom
        ? rgba
        : img.copyResize(
            rgba,
            width: scaledSize(width, z, maxZoom),
            height: scaledSize(height, z, maxZoom),
            interpolation: img.Interpolation.average,
          );
    final cols = tilesAcross(width, z, maxZoom, tileSize: tileSize);
    final rows = tilesAcross(height, z, maxZoom, tileSize: tileSize);
    log?.call(
      'zoom $z: ${level.width}x${level.height} px, $cols x $rows tiles',
    );

    for (var x = 0; x < cols; x++) {
      final column = Directory('${outDir.path}/$z/$x')
        ..createSync(recursive: true);
      for (var y = 0; y < rows; y++) {
        final tile = img.Image(
          width: tileSize,
          height: tileSize,
          numChannels: 4,
        );
        final w = math.min(tileSize, level.width - x * tileSize);
        final h = math.min(tileSize, level.height - y * tileSize);
        // dstW/dstH must equal srcW/srcH, otherwise the edge is stretched
        // over the whole tile instead of being padded.
        img.compositeImage(
          tile,
          level,
          srcX: x * tileSize,
          srcY: y * tileSize,
          srcW: w,
          srcH: h,
          dstW: w,
          dstH: h,
          blend: img.BlendMode.direct,
        );
        File('${column.path}/$y.png').writeAsBytesSync(img.encodePng(tile));
      }
    }
  }

  return MapMetaData(
    width: width,
    height: height,
    maxZoom: maxZoom,
    tileSize: tileSize,
  );
}

void writeMeta(MapMetaData meta, File file) {
  file
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(meta.toJson())}\n',
    );
}

const pubspecBlockStart =
    '    # BEGIN generated map tiles (tools/make_tiles.dart)';
const pubspecBlockEnd = '    # END generated map tiles';

/// Flutter needs every asset directory listed explicitly, so the tile
/// folders `{z}/{x}/` are written between two marker comments in pubspec.yaml.
String replaceTileAssetBlock(
  String pubspec,
  String tilesAssetDir,
  MapMetaData meta,
) {
  final start = pubspec.indexOf(pubspecBlockStart);
  final end = pubspec.indexOf(pubspecBlockEnd);
  if (start < 0 || end < start) {
    throw const FormatException(
      'pubspec.yaml has no generated map tiles block (BEGIN/END markers).',
    );
  }
  final lines = <String>[pubspecBlockStart];
  for (var z = 0; z <= meta.maxZoom; z++) {
    final cols = tilesAcross(
      meta.width,
      z,
      meta.maxZoom,
      tileSize: meta.tileSize,
    );
    for (var x = 0; x < cols; x++) {
      lines.add('    - $tilesAssetDir/$z/$x/');
    }
  }
  return pubspec.replaceRange(start, end, '${lines.join('\n')}\n');
}
