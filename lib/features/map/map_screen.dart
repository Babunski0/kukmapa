import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../debug/debug_panel.dart';
import '../poi/model/poi.dart';
import '../poi/poi_detail_sheet.dart';
import '../poi/poi_filter.dart';
import '../poi/poi_filter_bar.dart';
import '../poi/poi_repository.dart';
import 'georef.dart';
import 'map_meta.dart';
import 'poi_marker_layer.dart';

/// Main screen: illustrated map with POI markers, filters and a list button.
///
/// TODO(phase4): avatar layer, "center on me" button.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with SingleTickerProviderStateMixin {
  final _mapController = MapController();
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _flight.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final meta = ref.watch(mapMetaProvider);
    final pois = ref.watch(poisProvider);

    return Scaffold(
      // No text input here; without this the map would shrink while the
      // keyboard is open on the list screen above it, skewing the camera.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (debugPanelEnabled)
            IconButton(
              icon: const Icon(Icons.bug_report_outlined),
              tooltip: l10n.debugPanelTitle,
              onPressed: () => showDebugPanel(context),
            ),
          IconButton(
            icon: const Icon(Icons.format_list_bulleted_rounded),
            tooltip: l10n.poiListTooltip,
            onPressed: pois.hasValue ? _openList : null,
          ),
        ],
      ),
      body: switch ((meta, pois)) {
        (AsyncError(), _) => _Message(l10n.mapLoadError),
        (_, AsyncError()) => _Message(l10n.poisLoadError),
        (AsyncData(value: final meta), AsyncData()) => Stack(
          children: [
            IllustratedMap(
              meta: meta,
              controller: _mapController,
              layers: [
                PoiMarkerLayer(
                  pois: ref.watch(visiblePoisProvider),
                  coords: meta.rasterCoords,
                  // GPS-positioned POIs appear once the fit is ready.
                  transform: ref.watch(geoTransformProvider).value,
                  labelZoom: labelZoomFor(meta),
                  onTap: (poi) => showPoiDetailSheet(context, poi),
                ),
              ],
            ),
            const Positioned(top: 4, left: 0, right: 0, child: PoiFilterBar()),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  /// Names are shown one zoom level below native resolution and closer.
  static double labelZoomFor(MapMeta meta) => meta.maxZoom - 1.0;

  Future<void> _openList() async {
    final id = await context.push<String>(Routes.poiList);
    if (id == null || !mounted) return;
    final poi = ref
        .read(poisProvider)
        .value
        ?.where((p) => p.id == id)
        .firstOrNull;
    if (poi != null) await _focus(poi);
  }

  /// How far below the map center a focused POI's target center is, as a
  /// fraction of the map height (0.25 puts the POI at 25 % from the top).
  static const _focusOffsetFraction = 0.25;

  /// Flies to [poi] (clearing a filter that would hide it) and opens its card.
  Future<void> _focus(Poi poi) async {
    final meta = ref.read(mapMetaProvider).value;
    final point = meta == null
        ? null
        : poiLatLng(
            poi,
            meta.rasterCoords,
            ref.read(geoTransformProvider).value,
          );
    final filter = ref.read(poiFilterProvider);
    if (filter != null && !filter.matches(poi)) {
      ref.read(poiFilterProvider.notifier).select(null);
    }
    if (meta != null && point != null) {
      final camera = _mapController.camera;
      final zoom = math.max(camera.zoom, labelZoomFor(meta));
      // Aim so the POI ends up in the upper quarter of the map, above the
      // detail sheet that is about to open over the lower part.
      final center = camera.unprojectAtZoom(
        camera.projectAtZoom(point, zoom) +
            Offset(0, camera.size.height * _focusOffsetFraction),
        zoom,
      );
      await _flyTo(center, zoom);
    }
    if (mounted) await showPoiDetailSheet(context, poi);
  }

  Future<void> _flyTo(LatLng target, double zoom) async {
    final camera = _mapController.camera;
    final lat = Tween(begin: camera.center.latitude, end: target.latitude);
    final lng = Tween(begin: camera.center.longitude, end: target.longitude);
    final z = Tween(begin: camera.zoom, end: zoom);
    final curve = CurvedAnimation(
      parent: _flight,
      curve: Curves.easeInOutCubic,
    );
    void step() => _mapController.move(
      LatLng(lat.evaluate(curve), lng.evaluate(curve)),
      z.evaluate(curve),
    );
    _flight.addListener(step);
    try {
      await _flight.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Screen disposed mid-flight.
    } finally {
      _flight.removeListener(step);
      curve.dispose();
    }
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Text(text)),
  );
}

/// Tiled illustration in [CrsSimple], panning limited to the image edges.
class IllustratedMap extends StatelessWidget {
  const IllustratedMap({
    super.key,
    required this.meta,
    this.controller,
    this.layers = const [],
  });

  final MapMeta meta;
  final MapController? controller;

  /// Extra layers drawn above the tiles (markers, later the avatar).
  final List<Widget> layers;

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
          mapController: controller,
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
            ...layers,
          ],
        );
      },
    );
  }
}
