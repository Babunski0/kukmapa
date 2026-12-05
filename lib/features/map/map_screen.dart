import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// Main screen with the illustrated map of the plateau.
///
/// TODO(phase1): FlutterMap with CrsSimple + AssetTileProvider.
/// TODO(phase2): POI markers, filter bar, detail sheet.
/// TODO(phase4): avatar layer, "center on me" button.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.terrain_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(height: 12),
                Text(l10n.mapPlaceholder),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
