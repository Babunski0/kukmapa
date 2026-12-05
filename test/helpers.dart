import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/app.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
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
   "pos": {"type": "px", "x": 2300, "y": 2100}, "status": "coming_soon"},
  {"id": "playground", "category": "family",
   "name": {"sr": "Dječje igralište", "en": "Children's playground"},
   "pos": {"type": "px", "x": 2100, "y": 2400}},
  {"id": "gps-only", "category": "viewpoint", "name": "GPS",
   "pos": {"type": "gps", "lat": 42.4, "lon": 18.8}}
]
''');

Future<void> pumpApp(
  WidgetTester tester, {
  Locale? locale,
  Future<MapMeta> Function()? loadMeta,
  Future<List<Poi>> Function()? loadPois,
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
      ],
      child: KukMapApp(locale: locale),
    ),
  );
  await tester.pump();
  await tester.pump();
}
