// Generates the neutral placeholder photo for POI detail cards
// (stylised mountains, no real place or brand).
//
// Usage (from the project root):
//   dart run tools/make_placeholder_poi_image.dart
// Writes assets/images/poi/placeholder.png (800x450).
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:image/image.dart' as img;

void main() {
  const w = 800;
  const h = 450;
  final image = img.Image(width: w, height: h);

  // Sky gradient.
  for (var y = 0; y < h; y++) {
    final t = y / h;
    final c = img.ColorRgb8(
      (0x9C + (0xF3 - 0x9C) * t).round(),
      (0xC9 + (0xE6 - 0xC9) * t).round(),
      (0xE8 + (0xC8 - 0xE8) * t).round(),
    );
    img.drawLine(image, x1: 0, y1: y, x2: w - 1, y2: y, color: c);
  }

  img.fillCircle(
    image,
    x: 640,
    y: 110,
    radius: 46,
    color: img.ColorRgb8(0xFF, 0xD2, 0x7A),
  );

  void mountain(int left, int peakX, int peakY, int right, img.Color color) {
    img.fillPolygon(
      image,
      vertices: [
        img.Point(left, h),
        img.Point(peakX, peakY),
        img.Point(right, h),
      ],
      color: color,
    );
  }

  mountain(-120, 230, 150, 560, img.ColorRgb8(0x6E, 0x9C, 0x7C));
  mountain(260, 560, 190, 900, img.ColorRgb8(0x4F, 0x86, 0x66));
  mountain(-60, 120, 300, 380, img.ColorRgb8(0x3F, 0x7D, 0x58));
  img.fillRect(
    image,
    x1: 0,
    y1: 380,
    x2: w - 1,
    y2: h - 1,
    color: img.ColorRgb8(0x8F, 0xB8, 0x6E),
  );

  img.drawString(
    image,
    'PLACEHOLDER',
    font: img.arial24,
    x: 24,
    y: h - 44,
    color: img.ColorRgb8(0xFF, 0xF6, 0xE8),
  );

  final out = File('assets/images/poi/placeholder.png')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
  print('Wrote ${out.path} (${w}x$h px).');
}
