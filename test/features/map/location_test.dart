import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';
import 'package:lovcen_mapa/core/location/location_source.dart';
import 'package:lovcen_mapa/core/location/user_fix.dart';
import 'package:lovcen_mapa/features/map/location_controls.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// Scriptable source: availability before and after the system dialog,
/// and fixes pushed by the test.
class FakeSource implements LocationSource {
  FakeSource({
    this.availability = LocationAvailability.ready,
    this.afterRequest = LocationAvailability.ready,
  });

  LocationAvailability availability;
  final LocationAvailability afterRequest;
  int requests = 0;
  final _fixes = StreamController<UserFix>.broadcast();

  @override
  Future<LocationAvailability> check() async => availability;

  @override
  Future<LocationAvailability> request() async {
    requests++;
    return availability = afterRequest;
  }

  @override
  Stream<UserFix> watch() => _fixes.stream;

  void emit(double lat, double lon, {double accuracy = 5, double? heading}) =>
      _fixes.add(
        UserFix(
          lat: lat,
          lon: lon,
          accuracy: accuracy,
          heading: heading,
          timestamp: DateTime.utc(2027),
        ),
      );
}

final avatar = find.byKey(const ValueKey('user-avatar'));
final locationButton = find.byType(LocationButton);

/// Pixel (native illustration resolution) where the avatar is drawn.
Offset avatarPixel(WidgetTester tester) {
  final marker = tester
      .widgetList<MarkerLayer>(find.byType(MarkerLayer))
      .expand((l) => l.markers)
      .singleWhere((m) => m.key == const ValueKey('user-avatar'));
  return const CrsSimple().latLngToOffset(marker.point, 4);
}

/// Lets fixes arrive and animations finish (a ticker's first frame only
/// sets its start time, hence the extra short pump).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('location stays off until the user asks', (tester) async {
    final source = FakeSource();
    await pumpApp(tester, locale: english, locationSource: source);
    source.emit(42.40, 18.80);
    await settle(tester);
    expect(avatar, findsNothing);
    expect(find.byTooltip('Show my location'), findsOneWidget);
  });

  testWidgets('avatar appears, snapped to the trail and glides', (
    tester,
  ) async {
    final source = FakeSource();
    await pumpApp(tester, locale: english, locationSource: source);
    await tester.tap(locationButton);
    await settle(tester);
    expect(find.text('Looking for your position…'), findsOneWidget);

    // ~5.5 m north of the trail at pixel row 2000: pulled onto it.
    source.emit(42.40005, 18.80, heading: 90);
    await settle(tester);
    expect(avatar, findsOneWidget);
    expect(find.text('Looking for your position…'), findsNothing);
    expect(avatarPixel(tester).dx, closeTo(2000, 0.5));
    expect(avatarPixel(tester).dy, closeTo(2000, 0.5));

    // The next fix is approached smoothly, not jumped to.
    source.emit(42.40, 18.801);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16)); // ticker start
    await tester.pump(const Duration(milliseconds: 250));
    final halfway = avatarPixel(tester).dx;
    expect(halfway, greaterThan(2000));
    expect(halfway, lessThan(2100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(avatarPixel(tester).dx, closeTo(2100, 0.5));
    expect(find.byTooltip('Center on me'), findsOneWidget);
  });

  testWidgets('far from trails the raw position is shown', (tester) async {
    final source = FakeSource();
    await pumpApp(tester, locale: english, locationSource: source);
    await tester.tap(locationButton);
    source.emit(42.405, 18.80); // ~550 m north of the trail
    await settle(tester);
    expect(avatarPixel(tester).dy, closeTo(1500, 0.5));
  });

  testWidgets('off the plateau: no avatar, a banner instead', (tester) async {
    final source = FakeSource();
    await pumpApp(tester, locale: serbianLatin, locationSource: source);
    await tester.tap(locationButton);
    source.emit(42.45, 18.80);
    await settle(tester);
    expect(avatar, findsNothing);
    expect(find.textContaining('Nisi na gornjoj stanici'), findsOneWidget);
  });

  testWidgets('weak signal is reported', (tester) async {
    final source = FakeSource();
    await pumpApp(tester, locale: english, locationSource: source);
    await tester.tap(locationButton);
    source.emit(42.40, 18.80, accuracy: 45);
    await settle(tester);
    expect(avatar, findsOneWidget);
    expect(find.text('Weak GPS signal (±45 m).'), findsOneWidget);
  });

  testWidgets('our explanation comes before the system dialog', (tester) async {
    final source = FakeSource(availability: LocationAvailability.denied);
    await pumpApp(tester, locale: english, locationSource: source);

    await tester.tap(locationButton);
    await tester.pumpAndSettle();
    expect(find.text('Show where you are?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(source.requests, 0);
    expect(find.byKey(const ValueKey('location-banner')), findsNothing);

    await tester.tap(locationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(source.requests, 1);
    source.emit(42.40, 18.80);
    await settle(tester);
    expect(avatar, findsOneWidget);
  });

  testWidgets('declined permission and switched-off GPS get a banner', (
    tester,
  ) async {
    final denied = FakeSource(
      availability: LocationAvailability.denied,
      afterRequest: LocationAvailability.deniedForever,
    );
    await pumpApp(tester, locale: english, locationSource: denied);
    await tester.tap(locationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(
      find.text('The app has no access to your location.'),
      findsOneWidget,
    );
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('switched-off GPS', (tester) async {
    final off = FakeSource(availability: LocationAvailability.serviceDisabled);
    await pumpApp(tester, locale: serbianLatin, locationSource: off);
    await tester.tap(locationButton);
    await settle(tester);
    expect(find.text('Lokacija je isključena na telefonu.'), findsOneWidget);
    expect(find.text('Uključi'), findsOneWidget);
  });

  testWidgets('camera follows until the user drags the map', (tester) async {
    final source = FakeSource();
    await pumpApp(tester, locale: english, locationSource: source);
    final map = find.byType(FlutterMap);
    final centerX = tester.getCenter(map).dx;
    // At the initial zoom the (square) image is wider than the portrait
    // screen, so the camera can move sideways: compare x only.
    double avatarX() => tester.getCenter(avatar).dx;

    await tester.tap(locationButton);
    source.emit(42.40, 18.795); // pixel x 1500
    await settle(tester);
    expect(avatarX(), moreOrLessEquals(centerX, epsilon: 1));

    await tester.drag(map, const Offset(-120, 0));
    await tester.pumpAndSettle();
    source.emit(42.40, 18.797);
    await settle(tester);
    expect(
      (avatarX() - centerX).abs(),
      greaterThan(50),
      reason: 'no longer following',
    );
    expect(find.byTooltip('Center on me'), findsOneWidget);

    await tester.tap(locationButton);
    await settle(tester);
    expect(avatarX(), moreOrLessEquals(centerX, epsilon: 1));
  });
}
