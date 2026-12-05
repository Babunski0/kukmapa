import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/features/debug/debug_panel.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

Marker marker(WidgetTester tester, String id) => tester
    .widget<MarkerLayer>(find.byType(MarkerLayer))
    .markers
    .singleWhere((m) => m.key == ValueKey(id));

void main() {
  testWidgets('a GPS POI is placed through the control-point fit', (
    tester,
  ) async {
    await pumpApp(tester, locale: english);
    // (42.41, 18.81) is pixel (3000, 1000) in the test control points.
    const crs = CrsSimple();
    final gps = crs.latLngToOffset(marker(tester, 'gps-only').point, 4);
    expect(gps.dx, moreOrLessEquals(3000, epsilon: 1e-6));
    expect(gps.dy, moreOrLessEquals(1000, epsilon: 1e-6));
    // A pixel POI next to it keeps its own pixel.
    final px = crs.latLngToOffset(marker(tester, 'coaster').point, 4);
    expect(px.dx, moreOrLessEquals(1900, epsilon: 1e-6));
  });

  testWidgets('broken control points hide only the GPS POIs', (tester) async {
    await pumpApp(
      tester,
      locale: english,
      loadControlPoints: () async => parseControlPoints('[]'),
    );
    final ids = tester
        .widget<MarkerLayer>(find.byType(MarkerLayer))
        .markers
        .map((m) => m.key);
    expect(ids, hasLength(3));
    expect(ids, isNot(contains(const ValueKey('gps-only'))));

    await tester.tap(find.byIcon(Icons.bug_report_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('Georeferencing unavailable'), findsOneWidget);
  });

  testWidgets('debug panel shows the fit quality', (tester) async {
    expect(debugPanelEnabled, isTrue, reason: 'tests run in debug mode');
    await pumpApp(tester, locale: serbianLatin);
    await tester.tap(find.byIcon(Icons.bug_report_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Georeferenciranje'), findsOneWidget);
    expect(find.text('Kontrolne tačke: 3'), findsOneWidget);
    expect(find.text('RMSE: 0.00 px (≈ 0.00 m)'), findsOneWidget);
    expect(find.textContaining('a  0.00 px'), findsOneWidget);
  });
}
