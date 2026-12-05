import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'model/poi.dart';
import 'poi_repository.dart';

/// Filter chips above the map. `null` in [poiFilterProvider] means "All".
enum PoiFilterGroup {
  activities({PoiCategory.activity}),
  foodAndDrink({PoiCategory.food}),
  family({PoiCategory.family}),
  trailsAndViewpoints({PoiCategory.trail, PoiCategory.viewpoint}),
  services({PoiCategory.service, PoiCategory.transport, PoiCategory.shop});

  const PoiFilterGroup(this.categories);

  final Set<PoiCategory> categories;

  bool matches(Poi poi) => categories.contains(poi.category);
}

class PoiFilterNotifier extends Notifier<PoiFilterGroup?> {
  @override
  PoiFilterGroup? build() => null;

  void select(PoiFilterGroup? group) => state = group;
}

final poiFilterProvider = NotifierProvider<PoiFilterNotifier, PoiFilterGroup?>(
  PoiFilterNotifier.new,
);

/// POIs that pass the current filter (empty while loading).
final visiblePoisProvider = Provider<List<Poi>>((ref) {
  final pois = ref.watch(poisProvider).value ?? const [];
  final filter = ref.watch(poiFilterProvider);
  return filter == null ? pois : pois.where(filter.matches).toList();
});
