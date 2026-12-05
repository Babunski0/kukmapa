import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/features/poi/model/localized_text.dart';
import 'package:lovcen_mapa/features/poi/model/poi.dart';
import 'package:lovcen_mapa/features/poi/poi_repository.dart';

void main() {
  group('LocalizedText', () {
    test('map: picks the language, then en, sr, any', () {
      final text = LocalizedText.fromJson({'sr': 'Bazar', 'en': 'Bazaar'});
      expect(text.resolve('sr'), 'Bazar');
      expect(text.resolve('en'), 'Bazaar');
      expect(text.resolve('de'), 'Bazaar');
      expect(
        LocalizedText.fromJson({'sr': 'Samo sr'}).resolve('de'),
        'Samo sr',
      );
      expect(LocalizedText.fromJson({'fr': 'Seul'}).resolve('de'), 'Seul');
      expect(LocalizedText.fromJson(<String, dynamic>{}).resolve('sr'), '');
    });

    test('plain string is the same in every language', () {
      final text = LocalizedText.fromJson('09:00–17:00');
      expect(text.resolve('sr'), '09:00–17:00');
      expect(text.resolve('en'), '09:00–17:00');
      expect(text.all, ['09:00–17:00']);
    });

    test('rejects other JSON types', () {
      expect(() => LocalizedText.fromJson(42), throwsFormatException);
    });
  });

  group('FieldText', () {
    test('classifies missing, placeholder and real values', () {
      expect(FieldText.of(null, 'sr'), isA<FieldMissing>());
      expect(
        FieldText.of(const LocalizedText.all('  '), 'sr'),
        isA<FieldMissing>(),
      );
      expect(
        FieldText.of(const LocalizedText.all('TODO(data) uzrast'), 'sr'),
        isA<FieldPending>(),
      );
      final value = FieldText.of(const LocalizedText.all('5 €'), 'sr');
      expect(value, isA<FieldValue>());
      expect((value as FieldValue).text, '5 €');
    });
  });

  group('Poi.fromJson', () {
    test('full entry with pixel position', () {
      final poi = Poi.fromJson({
        'id': 'falcon-fly',
        'category': 'activity',
        'name': {'sr': 'Falcon Fly', 'en': 'Falcon Fly'},
        'description': {'sr': 'TODO(data)', 'en': 'TODO(data)'},
        'pos': {'type': 'px', 'x': 2100, 'y': 1450.5},
        'hours': 'TODO(data)',
        'price': '10 €',
        'notes': {'sr': '', 'en': ''},
        'status': 'coming_soon',
        'image': 'assets/images/poi/falcon.png',
      });
      expect(poi.id, 'falcon-fly');
      expect(poi.category, PoiCategory.activity);
      expect(poi.status, PoiStatus.comingSoon);
      expect(poi.price!.resolve('sr'), '10 €');
      expect(poi.image, 'assets/images/poi/falcon.png');
      final pos = poi.pos as PixelPosition;
      expect((pos.x, pos.y), (2100.0, 1450.5));
    });

    test('minimal entry uses defaults; GPS position', () {
      final poi = Poi.fromJson({
        'id': 'wc',
        'category': 'service',
        'name': 'WC',
        'pos': {'type': 'gps', 'lat': 42.4, 'lon': 18.8},
      });
      expect(poi.status, PoiStatus.open);
      expect(poi.image, placeholderPoiImage);
      expect(poi.description, isNull);
      final pos = poi.pos as GpsPosition;
      expect((pos.lat, pos.lon), (42.4, 18.8));
    });

    test('unknown position type or category fails loudly', () {
      Map<String, dynamic> entry(Map<String, dynamic> overrides) => {
        'id': 'x',
        'category': 'service',
        'name': 'X',
        'pos': {'type': 'px', 'x': 0, 'y': 0},
        ...overrides,
      };
      expect(
        () => Poi.fromJson(
          entry({
            'pos': {'type': 'utm'},
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => Poi.fromJson(entry({'category': 'casino'})),
        throwsArgumentError,
      );
    });
  });

  group('parsePois', () {
    test('rejects duplicate ids and non-arrays', () {
      const one =
          '{"id":"a","category":"food","name":"A","pos":{"type":"px","x":1,"y":1}}';
      expect(parsePois('[$one]'), hasLength(1));
      expect(() => parsePois('[$one,$one]'), throwsFormatException);
      expect(() => parsePois('{}'), throwsFormatException);
    });
  });
}
