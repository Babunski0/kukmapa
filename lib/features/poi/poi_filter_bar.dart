import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'poi_filter.dart';
import 'poi_style.dart';

/// Horizontal row of filter chips: All, Activities, Food & drink, ...
class PoiFilterBar extends ConsumerWidget {
  const PoiFilterBar({super.key});

  static const _groups = <PoiFilterGroup?>[null, ...PoiFilterGroup.values];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(poiFilterProvider);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: _groups.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final group = _groups[index];
          return ChoiceChip(
            label: Text(group.label(l10n)),
            selected: group == selected,
            showCheckmark: false,
            elevation: 2,
            onSelected: (_) =>
                ref.read(poiFilterProvider.notifier).select(group),
          );
        },
      ),
    );
  }
}
