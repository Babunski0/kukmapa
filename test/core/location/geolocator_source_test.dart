import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lovcen_mapa/core/location/geolocator_source.dart';
import 'package:lovcen_mapa/core/location/location_source.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements GeolocatorApi {}

Position position({double heading = 0, double headingAccuracy = 0}) => Position(
  latitude: 42.4,
  longitude: 18.8,
  timestamp: DateTime.utc(2027),
  accuracy: 8,
  altitude: 1348,
  altitudeAccuracy: 3,
  heading: heading,
  headingAccuracy: headingAccuracy,
  speed: 1.2,
  speedAccuracy: 0.5,
);

void main() {
  late MockApi api;
  late GeolocatorSource source;

  setUp(() {
    api = MockApi();
    source = GeolocatorSource(api: api);
    when(() => api.isLocationServiceEnabled()).thenAnswer((_) async => true);
  });

  test('location switched off', () async {
    when(() => api.isLocationServiceEnabled()).thenAnswer((_) async => false);
    expect(await source.request(), LocationAvailability.serviceDisabled);
    verifyNever(() => api.requestPermission());
  });

  test('check never shows the system dialog', () async {
    when(() => api.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    expect(await source.check(), LocationAvailability.denied);
    verifyNever(() => api.requestPermission());
  });

  test('request asks once and maps the answer', () async {
    when(() => api.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    when(() => api.requestPermission())
        .thenAnswer((_) async => LocationPermission.whileInUse);
    expect(await source.request(), LocationAvailability.ready);
  });

  test('permanently denied is not asked again', () async {
    when(() => api.checkPermission())
        .thenAnswer((_) async => LocationPermission.deniedForever);
    expect(await source.request(), LocationAvailability.deniedForever);
    verifyNever(() => api.requestPermission());
  });

  test('positions become fixes; unknown heading is null', () {
    final still = GeolocatorSource.fixFromPosition(position());
    expect(still.lat, 42.4);
    expect(still.accuracy, 8);
    expect(still.speed, 1.2);
    expect(still.heading, isNull);
    final moving = GeolocatorSource.fixFromPosition(
      position(heading: 270, headingAccuracy: 10),
    );
    expect(moving.heading, 270);
    expect(
      GeolocatorSource.fixFromPosition(position(heading: -1)).heading,
      isNull,
    );
  });
}
