import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/app.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/map/map_screen.dart';
import 'package:material_ui/material_ui.dart';

const _meta = MapMeta(width: 4096, height: 4096, maxZoom: 4, tileSize: 256);

Future<void> pumpApp(
  WidgetTester tester,
  Locale locale, {
  Future<MapMeta> Function()? loadMeta,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mapMetaProvider.overrideWith(
          (ref) => loadMeta?.call() ?? Future.value(_meta),
        ),
      ],
      child: KukMapApp(locale: locale),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('shows MapScreen with the tiled map and English title', (
    tester,
  ) async {
    await pumpApp(tester, english);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Kuk Map'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(TileLayer), findsOneWidget);
  });

  testWidgets('shows Serbian Latin title', (tester) async {
    await pumpApp(tester, serbianLatin);
    expect(find.text('Kuk Mapa'), findsOneWidget);
  });

  testWidgets('shows a localized error when map data cannot load', (
    tester,
  ) async {
    await pumpApp(
      tester,
      serbianLatin,
      loadMeta: () => Future.error(StateError('missing')),
    );
    expect(find.text('Mapa nije mogla da se učita.'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
  });

  test('bundled map_meta.json matches the generated tiles', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final meta = await container.read(mapMetaProvider.future);
    expect(meta.tileSize, 256);
    expect(meta.maxZoom, greaterThanOrEqualTo(0));
    expect(meta.width, greaterThan(0));
    expect(meta.height, greaterThan(0));
  });
}
