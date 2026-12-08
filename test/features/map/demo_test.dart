import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/features/map/demo_controls.dart';
import 'package:lovcen_mapa/features/map/map_screen.dart';
import 'package:lovcen_mapa/features/map/user_location.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  testWidgets('demo walk replays the route, then hands back to GPS', (
    tester,
  ) async {
    await pumpApp(tester, locale: serbianLatin);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MapScreen)),
    );

    await tester.tap(find.text('Demo šetnja'));
    // Real asset loading (the GPX route) happens outside the fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));

    expect(container.read(demoRunningProvider), isTrue);
    expect(container.read(locationSettingsProvider).route, demoRoute);
    expect(container.read(locationSettingsProvider).speed, demoSpeed);
    expect(find.byKey(const ValueKey('user-avatar')), findsOneWidget);

    await tester.tap(find.text('Zaustavi demo'));
    await tester.pump();
    expect(container.read(demoRunningProvider), isFalse);
    expect(container.read(locationEnabledProvider), isFalse);
    expect(
      container.read(locationSettingsProvider).kind,
      LocationSourceKind.gps,
    );
    expect(find.text('Demo šetnja'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('SR/EN button switches the language', (tester) async {
    // No forced locale: the test device is English.
    await pumpApp(tester);
    expect(find.text('All'), findsOneWidget);

    await tester.tap(find.text('SR'));
    await tester.pumpAndSettle();
    expect(find.text('Sve'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsOneWidget);
  });
}
