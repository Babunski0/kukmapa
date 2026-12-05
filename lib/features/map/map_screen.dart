import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'map_meta.dart';

/// Main screen with the illustrated map of the plateau.
///
/// TODO(phase2): POI markers, filter bar, detail sheet.
/// TODO(phase4): avatar layer, "center on me" button.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final meta = ref.watch(mapMetaProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: switch (meta) {
        AsyncData(:final value) => IllustratedMap(meta: value),
        AsyncError() => Center(child: Text(l10n.mapLoadError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Tiled illustration in [CrsSimple], panning limited to the image edges.
class IllustratedMap extends StatelessWidget {
  const IllustratedMap({super.key, required this.meta});

  final MapMeta meta;

  /// How far past native resolution the user may zoom in (1 = 2× pixels).
  static const overZoom = 1;

  /// Keeps the minimum zoom a hair above the exact "cover" zoom so rounding
  /// never lets the viewport become larger than the image.
  static const _coverEpsilon = 0.001;

  @override
  Widget build(BuildContext context) {
    final coords = meta.rasterCoords;
    return LayoutBuilder(
      builder: (context, constraints) {
        // On Android the first frame can be laid out at zero size; the
        // initial camera would then start at zoom ~0, outside the bounds.
        if (constraints.biggest.isEmpty) return const SizedBox.expand();
        final minZoom = coords.coverZoom(constraints.biggest) + _coverEpsilon;
        return FlutterMap(
          options: MapOptions(
            crs: coords.crs,
            initialCenter: coords.center,
            initialZoom: minZoom,
            minZoom: minZoom,
            maxZoom: (meta.maxZoom + overZoom).toDouble(),
            backgroundColor: AppColors.parchment,
            backgroundGridOptions: null,
            cameraConstraint: CameraConstraint.contain(bounds: coords.bounds),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: tileUrlTemplate,
              tileProvider: AssetTileProvider(),
              tileDimension: meta.tileSize,
              minNativeZoom: 0,
              maxNativeZoom: meta.maxZoom,
              tileBounds: coords.bounds,
            ),
          ],
        );
      },
    );
  }
}
