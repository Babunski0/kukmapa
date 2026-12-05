import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/features/map/map_meta.dart';
import 'package:lovcen_mapa/features/poi/model/localized_text.dart';
import 'package:lovcen_mapa/features/poi/model/poi.dart';
import 'package:lovcen_mapa/features/poi/poi_filter.dart';
import 'package:lovcen_mapa/features/poi/poi_repository.dart';

/// Checks the real bundled data file, so a bad edit fails CI.
void main() {
  final pois = parsePois(File(poisAsset).readAsStringSync());
  final meta = MapMeta.fromJson(
    jsonDecode(File(mapMetaAsset).readAsStringSync()) as Map<String, dynamic>,
  );

  test('contains the whole inventory from the implementation plan', () {
    expect(
      pois.map((p) => p.id),
      containsAll([
        'upper-station',
        'alpine-coaster',
        'falcon-fly',
        'aerobar',
        'forza-kuk',
        'montebar',
        'frozen-banana',
        'hard-rock',
        'eagle-stone',
        'skate-track',
        'bazaar',
        'playground',
        'amphitheatre',
        'hiking-trails',
        'viewpoint-1',
        'bike-rental',
        'pump-track',
        'museum',
        'transfer-stop',
        'wc',
        'info-desk',
        'first-aid',
        'ticket-office',
      ]),
    );
  });

  test('every POI has sr and en names and sits inside the map', () {
    for (final poi in pois) {
      expect(poi.name.resolve('sr'), isNotEmpty, reason: poi.id);
      expect(poi.name.resolve('en'), isNotEmpty, reason: poi.id);
      expect(poi.id, matches(RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$')));
      if (poi.pos case PixelPosition(:final x, :final y)) {
        expect(x, inInclusiveRange(0, meta.width), reason: poi.id);
        expect(y, inInclusiveRange(0, meta.height), reason: poi.id);
      }
    }
  });

  test('TODO(data) only at the start of a text (else users would see it)', () {
    for (final poi in pois) {
      final texts = [
        poi.name,
        poi.description,
        poi.hours,
        poi.price,
        poi.notes,
      ].nonNulls.expand((t) => t.all);
      for (final text in texts) {
        if (text.contains(LocalizedText.placeholderMarker)) {
          expect(
            text.trimLeft().startsWith(LocalizedText.placeholderMarker),
            isTrue,
            reason: '${poi.id}: "$text"',
          );
        }
      }
      expect(
        poi.name.all.any((n) => n.contains(LocalizedText.placeholderMarker)),
        isFalse,
        reason: '${poi.id}: names are always shown as-is',
      );
    }
  });

  test('referenced images exist', () {
    for (final poi in pois) {
      expect(File(poi.image).existsSync(), isTrue, reason: poi.image);
    }
  });

  test('every category belongs to exactly one filter group', () {
    for (final category in PoiCategory.values) {
      final groups = PoiFilterGroup.values.where(
        (g) => g.categories.contains(category),
      );
      expect(groups, hasLength(1), reason: category.name);
    }
  });
}
