import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/no_retry.dart';
import 'model/poi.dart';

const poisAsset = 'assets/data/pois.json';

/// Reads the bundled POI list (assets/data/pois.json).
class PoiRepository {
  PoiRepository(this._bundle);

  final AssetBundle _bundle;

  Future<List<Poi>> load() async =>
      parsePois(await _bundle.loadString(poisAsset));
}

/// Parses and validates a POI list; throws [FormatException] on bad data.
List<Poi> parsePois(String json) {
  final decoded = jsonDecode(json);
  if (decoded is! List) {
    throw const FormatException('pois.json must be a JSON array');
  }
  final pois = [
    for (final item in decoded) Poi.fromJson(item as Map<String, dynamic>),
  ];
  final seen = <String>{};
  for (final poi in pois) {
    if (!seen.add(poi.id)) {
      throw FormatException('Duplicate POI id: ${poi.id}');
    }
  }
  return List.unmodifiable(pois);
}

final poiRepositoryProvider = Provider((ref) => PoiRepository(rootBundle));

final poisProvider = FutureProvider<List<Poi>>(
  (ref) => ref.watch(poiRepositoryProvider).load(),
  retry: noRetry,
);
