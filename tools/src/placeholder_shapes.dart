/// Shapes drawn on the placeholder illustration, in its pixels (origin
/// top-left), drawn by make_placeholder_map.dart. Made up.
library;

import 'dart:math' as math;

typedef Px = ({double x, double y});

/// Irregular blob roughly in the middle of a [size]-px square image.
List<Px> plateauOutline(int size) {
  final c = size / 2;
  const radii = [0.36, 0.40, 0.33, 0.38, 0.30, 0.35, 0.39, 0.31, 0.37, 0.34];
  return [
    for (var i = 0; i < radii.length; i++)
      (
        x: c + radii[i] * size * math.cos(2 * math.pi * i / radii.length),
        y: c + radii[i] * size * 0.8 * math.sin(2 * math.pi * i / radii.length),
      ),
  ];
}
