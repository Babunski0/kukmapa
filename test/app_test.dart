import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/map/map_screen.dart';

import 'helpers.dart';

void main() {
  testWidgets('shows MapScreen with the tiled map and English title', (
    tester,
  ) async {
    await pumpApp(tester, locale: english);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Kuk Map'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(TileLayer), findsOneWidget);
  });

  testWidgets('shows Serbian Latin title', (tester) async {
    await pumpApp(tester, locale: serbianLatin);
    expect(find.text('Kuk Mapa'), findsOneWidget);
  });

  testWidgets('shows a localized error when map data cannot load', (
    tester,
  ) async {
    await pumpApp(
      tester,
      locale: serbianLatin,
      loadMeta: () => Future.error(StateError('missing')),
    );
    expect(find.text('Mapa nije mogla da se učita.'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('shows a localized error when POIs cannot load', (tester) async {
    await pumpApp(
      tester,
      locale: english,
      loadPois: () => Future.error(const FormatException('bad json')),
    );
    expect(find.text('Places could not be loaded.'), findsOneWidget);
  });

  test('bundled map_meta.json loads', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final meta = await container.read(mapMetaProvider.future);
    expect(meta.tileSize, 256);
    expect(meta.width, greaterThan(0));
    expect(meta.height, greaterThan(0));
  });
}
