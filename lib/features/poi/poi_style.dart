import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'model/poi.dart';
import 'poi_filter.dart';

/// Icons, colors and labels for POI categories, statuses and filters.
/// Material icons are placeholders until custom pins arrive (phase 5).
extension PoiCategoryStyle on PoiCategory {
  IconData get icon => switch (this) {
    PoiCategory.activity => Icons.attractions_rounded,
    PoiCategory.food => Icons.restaurant_rounded,
    PoiCategory.shop => Icons.storefront_rounded,
    PoiCategory.family => Icons.child_care_rounded,
    PoiCategory.trail => Icons.hiking_rounded,
    PoiCategory.viewpoint => Icons.landscape_rounded,
    PoiCategory.service => Icons.info_rounded,
    PoiCategory.transport => Icons.directions_bus_rounded,
  };

  Color get color => switch (this) {
    PoiCategory.activity => const Color(0xFFE8833A),
    PoiCategory.food => const Color(0xFFC8553D),
    PoiCategory.shop => const Color(0xFF8E6BBF),
    PoiCategory.family => const Color(0xFFD9668F),
    PoiCategory.trail => const Color(0xFF3F7D58),
    PoiCategory.viewpoint => const Color(0xFF4A90C2),
    PoiCategory.service => const Color(0xFF7A6A5A),
    PoiCategory.transport => const Color(0xFF2F6F9F),
  };

  String label(AppLocalizations l10n) => switch (this) {
    PoiCategory.activity => l10n.categoryActivity,
    PoiCategory.food => l10n.categoryFood,
    PoiCategory.shop => l10n.categoryShop,
    PoiCategory.family => l10n.categoryFamily,
    PoiCategory.trail => l10n.categoryTrail,
    PoiCategory.viewpoint => l10n.categoryViewpoint,
    PoiCategory.service => l10n.categoryService,
    PoiCategory.transport => l10n.categoryTransport,
  };
}

extension PoiStatusStyle on PoiStatus {
  String label(AppLocalizations l10n) => switch (this) {
    PoiStatus.open => l10n.statusOpen,
    PoiStatus.closed => l10n.statusClosed,
    PoiStatus.comingSoon => l10n.statusComingSoon,
  };

  Color get color => switch (this) {
    PoiStatus.open => const Color(0xFF3F7D58),
    PoiStatus.closed => const Color(0xFF9E3B2E),
    PoiStatus.comingSoon => const Color(0xFFB7791F),
  };
}

extension PoiFilterGroupStyle on PoiFilterGroup? {
  String label(AppLocalizations l10n) => switch (this) {
    null => l10n.filterAll,
    PoiFilterGroup.activities => l10n.filterActivities,
    PoiFilterGroup.foodAndDrink => l10n.filterFoodAndDrink,
    PoiFilterGroup.family => l10n.filterFamily,
    PoiFilterGroup.trailsAndViewpoints => l10n.filterTrailsAndViewpoints,
    PoiFilterGroup.services => l10n.filterServices,
  };
}

/// Round category badge used on the map and in the list.
class PoiBadge extends StatelessWidget {
  const PoiBadge({super.key, required this.poi, this.size = 40});

  final Poi poi;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dimmed = poi.status != PoiStatus.open;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dimmed
            ? Color.lerp(poi.category.color, Colors.white, 0.45)
            : poi.category.color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(poi.category.icon, color: Colors.white, size: size * 0.55),
    );
  }
}
