import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/app.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/features/map/map_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpApp(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(ProviderScope(child: KukMapApp(locale: locale)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows MapScreen with English title', (tester) async {
    await pumpApp(tester, english);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Kuk Map'), findsOneWidget);
  });

  testWidgets('shows Serbian Latin title', (tester) async {
    await pumpApp(tester, serbianLatin);
    expect(find.text('Kuk Mapa'), findsOneWidget);
    expect(find.text('Ovdje će biti mapa.'), findsOneWidget);
  });
}
