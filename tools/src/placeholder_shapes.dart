/// Shapes drawn on the placeholder illustration, in its pixels (origin
/// top-left). Shared by make_placeholder_map.dart (draws them) and
/// make_placeholder_geodata.dart (turns them into GPS data), so both agree.
/// Made up; TODO(data) until real artwork and surveys exist.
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

/// Made-up trails on the 4096-px placeholder, linking the placeholder POIs.
const placeholderTrails = <String, List<Px>>{
  'promenade': [
    (x: 2048, y: 2720), // upper station
    (x: 2080, y: 2500),
    (x: 2100, y: 2360), // bazaar
    (x: 2120, y: 2100),
    (x: 2100, y: 1880), // amphitheatre
    (x: 2350, y: 1640), // museum
    (x: 2100, y: 1500),
    (x: 1900, y: 1420), // hiking trails
  ],
  'west-loop': [
    (x: 1800, y: 2620), // info desk
    (x: 1750, y: 2380),
    (x: 1700, y: 2120), // Montebar
    (x: 1400, y: 1950), // playground
    (x: 1500, y: 1650), // bike rental
    (x: 1200, y: 1680), // viewpoint 1
  ],
  'east': [
    (x: 2100, y: 2360), // bazaar
    (x: 2450, y: 2150), // Forza Kuk
    (x: 2800, y: 1900), // Aero bar
    (x: 2750, y: 1560), // coaster
    (x: 2950, y: 1400), // viewpoint 2
  ],
  'falcon': [
    (x: 2450, y: 2150),
    (x: 2700, y: 2300), // Eagle Stone
    (x: 3050, y: 2200), // Falcon Fly
  ],
  'tracks': [
    (x: 1800, y: 2620),
    (x: 1450, y: 2500), // transfer stop
    (x: 1250, y: 2300), // pump track
    (x: 1100, y: 2100), // skate track
  ],
};
