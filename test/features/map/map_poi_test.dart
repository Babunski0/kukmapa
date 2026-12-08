import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/features/poi/poi_detail_sheet.dart';
import 'package:lovcen_mapa/features/poi/poi_filter_bar.dart';
import 'package:lovcen_mapa/features/poi/poi_list_screen.dart';
import 'package:lovcen_mapa/features/poi/poi_style.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

Finder badge(String id) => find.byWidgetPredicate(
  (w) => w is PoiBadge && w.poi.id == id,
  description: 'PoiBadge($id)',
);

Finder get badges => find.descendant(
  of: find.byType(FlutterMap),
  matching: find.byType(PoiBadge),
);

void main() {
  testWidgets('pixel and GPS POIs get a marker', (tester) async {
    await pumpApp(tester, locale: english);
    expect(badges, findsNWidgets(4));
    expect(badge('gps-only'), findsOneWidget);
    // Labels are hidden at the initial (cover) zoom.
    expect(find.text('Coaster'), findsNothing);
  });

  testWidgets('filter chips limit the markers', (tester) async {
    await pumpApp(tester, locale: serbianLatin);

    await tapChip(tester, 'Hrana i piće');
    await tester.pump();
    expect(badges, findsOneWidget);
    expect(badge('cafe'), findsOneWidget);

    await tapChip(tester, 'Porodica');
    await tester.pump();
    expect(badge('playground'), findsOneWidget);
    expect(badges, findsOneWidget);

    await tapChip(tester, 'Sve', delta: -150);
    await tester.pump();
    expect(badges, findsNWidgets(4));
  });

  testWidgets('tapping a marker opens its localized detail card', (
    tester,
  ) async {
    await pumpApp(tester, locale: serbianLatin);
    await tester.tap(badge('coaster'));
    await tester.pumpAndSettle();

    final sheet = find.byType(PoiDetails);
    expect(sheet, findsOneWidget);
    Finder inSheet(String text) =>
        find.descendant(of: sheet, matching: find.text(text));
    expect(inSheet('Bob staza'), findsOneWidget);
    expect(inSheet('Aktivnost'), findsOneWidget);
    expect(inSheet('Otvoreno'), findsOneWidget);
    expect(inSheet('Brza vožnja'), findsOneWidget);
    expect(inSheet('Radno vrijeme'), findsOneWidget);
    expect(inSheet('Informacija uskoro'), findsOneWidget, reason: 'TODO(data)');
    expect(inSheet('10 €'), findsOneWidget);
    await scrollSheetTo(tester, 'Min. visina 120 cm');
    expect(inSheet('Min. visina 120 cm'), findsOneWidget);
  });

  testWidgets('coming-soon POI without optional fields', (tester) async {
    await pumpApp(tester, locale: english);
    await tester.tap(badge('cafe'));
    await tester.pumpAndSettle();
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Opening hours'), findsNothing);
    expect(find.text('Price'), findsNothing);
    // Its description is a TODO(data) placeholder: left out entirely.
    expect(find.text('Information coming soon'), findsNothing);
  });

  testWidgets('list: search, then tap flies to the POI and opens its card', (
    tester,
  ) async {
    await pumpApp(tester, locale: serbianLatin);
    // A filter that hides the target must be cleared when focusing it.
    await tapChip(tester, 'Hrana i piće');
    await tester.pump();

    await tester.tap(find.byTooltip('Lista sadržaja'));
    await tester.pumpAndSettle();
    expect(find.byType(PoiListScreen), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(4));

    await tester.enterText(find.byType(TextField), 'djecje');
    await tester.pump();
    expect(find.byType(ListTile), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('Nema rezultata.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'playground');
    // Keyboard is open while the result is tapped, closes after the pop.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pump();
    await tester.tap(find.byType(ListTile));
    await tester.pump();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();

    expect(find.byType(PoiListScreen), findsNothing);
    expect(find.byType(PoiDetails), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PoiDetails),
        matching: find.text('Dječje igralište'),
      ),
      findsOneWidget,
    );
    expect(badge('playground'), findsOneWidget);
    // The POI lands in the upper quarter of the map, above the sheet.
    final map = tester.getRect(find.byType(FlutterMap));
    final poi = tester.getCenter(badge('playground'));
    expect((poi.dy - map.top) / map.height, closeTo(0.25, 0.01));
    expect(poi.dx, closeTo(map.center.dx, 1));
    // Zoomed in far enough for labels.
    expect(
      find.descendant(
        of: find.byType(FlutterMap),
        matching: find.text('Dječje igralište'),
      ),
      findsOneWidget,
    );
  });
}

/// Scrolls the filter bar until the chip is built, then taps it.
Future<void> tapChip(
  WidgetTester tester,
  String label, {
  double delta = 150,
}) async {
  final chip = find.widgetWithText(ChoiceChip, label);
  await tester.scrollUntilVisible(
    chip,
    delta,
    scrollable: find.descendant(
      of: find.byType(PoiFilterBar),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(chip);
  await tester.pump();
}

Future<void> scrollSheetTo(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find.descendant(
        of: find.byType(PoiDetails),
        matching: find.byType(Scrollable),
      ),
    );
