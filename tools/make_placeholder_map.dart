// Generates a placeholder map illustration so the app can be built before
// the real artwork exists: tile grid with pixel labels, a made-up plateau
// outline and a big "PLACEHOLDER" stamp. Not real geography.
//
// Usage (from the project root):
//   dart run tools/make_placeholder_map.dart [out.png] [size]
// Defaults: build/placeholder_map.png, 4096.
// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

final _paper = img.ColorRgb8(0xF3, 0xE6, 0xC8);
final _gridMinor = img.ColorRgb8(0xE2, 0xD2, 0xAE);
final _gridMajor = img.ColorRgb8(0xC9, 0xB3, 0x86);
final _label = img.ColorRgb8(0x8A, 0x72, 0x4E);
final _plateau = img.ColorRgb8(0xB9, 0xD3, 0x9A);
final _plateauEdge = img.ColorRgb8(0x3F, 0x7D, 0x58);
final _border = img.ColorRgb8(0x4A, 0x34, 0x26);
final _stamp = img.ColorRgb8(0xE8, 0x83, 0x3A);

void main(List<String> args) {
  final out = File(args.isNotEmpty ? args[0] : 'build/placeholder_map.png');
  final size = args.length > 1 ? int.parse(args[1]) : 4096;

  final image = img.Image(width: size, height: size)..clear(_paper);
  _drawPlateau(image);
  _drawGrid(image);
  _drawStamp(image, 'PLACEHOLDER');
  img.drawRect(
    image,
    x1: 0,
    y1: 0,
    x2: size - 1,
    y2: size - 1,
    color: _border,
    thickness: math.max(4, size ~/ 256),
  );

  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(img.encodePng(image));
  print('Wrote ${out.path} (${size}x$size px).');
}

/// Irregular blob roughly in the middle: the "plateau" outline.
void _drawPlateau(img.Image image) {
  final s = image.width;
  final c = s / 2;
  const radii = [0.36, 0.40, 0.33, 0.38, 0.30, 0.35, 0.39, 0.31, 0.37, 0.34];
  final vertices = <img.Point>[
    for (var i = 0; i < radii.length; i++)
      img.Point(
        c + radii[i] * s * math.cos(2 * math.pi * i / radii.length),
        c + radii[i] * s * 0.8 * math.sin(2 * math.pi * i / radii.length),
      ),
  ];
  img.fillPolygon(image, vertices: vertices, color: _plateau);
  final edge = math.max(3, s ~/ 512);
  for (var i = 0; i < vertices.length; i++) {
    final a = vertices[i];
    final b = vertices[(i + 1) % vertices.length];
    img.drawLine(
      image,
      x1: a.xi,
      y1: a.yi,
      x2: b.xi,
      y2: b.yi,
      color: _plateauEdge,
      thickness: edge,
      antialias: true,
    );
  }
}

/// Thin lines on every 256 px tile edge, thicker every 1024 px, labelled
/// with native pixel coordinates (handy when placing POIs by hand).
void _drawGrid(img.Image image) {
  final s = image.width;
  for (var p = 0; p < s; p += 256) {
    final major = p % 1024 == 0;
    final color = major ? _gridMajor : _gridMinor;
    final t = major ? 4 : 2;
    img.fillRect(image, x1: p, y1: 0, x2: p + t - 1, y2: s - 1, color: color);
    img.fillRect(image, x1: 0, y1: p, x2: s - 1, y2: p + t - 1, color: color);
  }
  for (var y = 0; y < s; y += 512) {
    for (var x = 0; x < s; x += 512) {
      img.drawString(
        image,
        '$x,$y',
        font: img.arial24,
        x: x + 24,
        y: y + 24,
        color: _label,
      );
    }
  }
}

/// Bitmap font is small, so render the text once and scale it up.
void _drawStamp(img.Image image, String text) {
  final font = img.arial48;
  final textWidth = text.codeUnits.fold<int>(
    0,
    (sum, c) => sum + (font.characters[c]?.xAdvance ?? font.base),
  );
  final small = img.Image(
    width: textWidth + 8,
    height: font.lineHeight + 4,
    numChannels: 4,
  );
  img.drawString(small, text, font: font, x: 4, y: 2, color: _stamp);
  final scale = image.width * 0.6 / small.width;
  final big = img.copyResize(
    small,
    width: (small.width * scale).round(),
    height: (small.height * scale).round(),
    interpolation: img.Interpolation.nearest,
  );
  img.compositeImage(
    image,
    big,
    dstX: (image.width - big.width) ~/ 2,
    dstY: (image.height - big.height) ~/ 2,
  );
}
