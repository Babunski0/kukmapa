import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/text_search.dart';
import '../../l10n/gen/app_localizations.dart';
import 'model/poi.dart';
import 'poi_repository.dart';
import 'poi_style.dart';

/// Searchable list of all places. Tapping one pops with its id so the map
/// can fly there and open the detail card.
class PoiListScreen extends ConsumerStatefulWidget {
  const PoiListScreen({super.key});

  @override
  ConsumerState<PoiListScreen> createState() => _PoiListScreenState();
}

class _PoiListScreenState extends ConsumerState<PoiListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final pois = ref.watch(poisProvider).value ?? const <Poi>[];

    final results =
        pois.where((p) => matchesSearch(_query, p.name.all)).toList()..sort(
          (a, b) =>
              normalizeForSearch(a.name.resolve(lang))
                  .compareTo(normalizeForSearch(b.name.resolve(lang))),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.poiListTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              autofocus: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.poiSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(child: Text(l10n.poiSearchEmpty))
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final poi = results[index];
                      return ListTile(
                        leading: PoiBadge(poi: poi, size: 36),
                        title: Text(poi.name.resolve(lang)),
                        subtitle: Text(
                          poi.status == PoiStatus.open
                              ? poi.category.label(l10n)
                              : '${poi.category.label(l10n)} · '
                                    '${poi.status.label(l10n)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.pop(poi.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
