import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/app.dart';
import 'package:lovcen_mapa/core/geo/area_zone.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/core/location/location_source.dart';
import 'package:lovcen_mapa/features/map/georef.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/map/user_location.dart';
import 'package:lovcen_mapa/features/poi/model/poi.dart';
import 'package:lovcen_mapa/features/poi/poi_repository.dart';
import 'package:material_ui/material_ui.dart';

const testMeta = MapMeta(width: 4096, height: 4096, maxZoom: 4, tileSize: 256);

final testPois = parsePois('''
[
  {"id": "coaster", "category": "activity",
   "name": {"sr": "Bob staza", "en": "Coaster"},
   "description": {"sr": "Brza vožnja", "en": "Fast ride"},
   "pos": {"type": "px", "x": 1900, "y": 2000},
   "hours": "TODO(data)", "price": "10 €",
   "notes": {"sr": "Min. visina 120 cm", "en": "Min. height 120 cm"}},
  {"id": "cafe", "category": "food",
   "name": {"sr": "Kafić", "en": "Café"},
   "description": "TODO(data)",
   "pos": {"type": "px", "x": 2300, "y": 2100}, "status": "coming_soon"},
  {"id": "playground", "category": "family",
   "name": {"sr": "Dječje igralište", "en": "Children's playground"},
   "pos": {"type": "px", "x": 2100, "y": 2400}},
  {"id": "gps-only", "category": "viewpoint", "name": "GPS",
   "pos": {"type": "gps", "lat": 42.41, "lon": 18.81}}
]
''');

/// Exact affine set: 0.01° north = 1000 px up, 0.01° east = 1000 px right,
/// so (42.40, 18.80) lands on pixel (2000, 2000).
final testControlPoints = parseControlPoints('''
[
  {"id": "a", "lat": 42.40, "lon": 18.80, "px": 2000, "py": 2000},
  {"id": "b", "lat": 42.41, "lon": 18.80, "px": 2000, "py": 1000},
  {"id": "c", "lat": 42.40, "lon": 18.81, "px": 3000, "py": 2000}
]
''');

/// Test plateau: lat 42.39..42.41, lon 18.79..18.81 = pixels 1000..3000.
final testArea = AreaZone([
  [
    [
      (lat: 42.39, lon: 18.79),
      (lat: 42.39, lon: 18.81),
      (lat: 42.41, lon: 18.81),
      (lat: 42.41, lon: 18.79),
    ],
  ],
]);

/// One east-west trail through the middle (pixel row 2000).
const testTrails = [
  [(lat: 42.40, lon: 18.79), (lat: 42.40, lon: 18.81)],
];

Future<void> pumpApp(
  WidgetTester tester, {
  Locale? locale,
  Future<MapMeta> Function()? loadMeta,
  Future<List<Poi>> Function()? loadPois,
  Future<List<ControlPoint>> Function()? loadControlPoints,
  LocationSource? locationSource,
}) async {
  // Typical phone in portrait (400x866 logical px).
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.7;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mapMetaProvider.overrideWith(
          (ref) => loadMeta?.call() ?? Future.value(testMeta),
        ),
        poisProvider.overrideWith(
          (ref) => loadPois?.call() ?? Future.value(testPois),
        ),
        controlPointsProvider.overrideWith(
          (ref) => loadControlPoints?.call() ?? Future.value(testControlPoints),
        ),
        areaZoneProvider.overrideWith((ref) => Future.value(testArea)),
        trailsProvider.overrideWith((ref) => Future.value(testTrails)),
        if (locationSource != null)
          locationSourceProvider.overrideWith(
            (ref) => Future.value(locationSource),
          ),
      ],
      child: KukMapApp(locale: locale),
    ),
  );
  await tester.pump();
  await tester.pump();
}
