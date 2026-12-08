import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/build_flags.dart';
import '../../app/language.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/geo/geo_transform.dart';
import '../../core/geo/raster_coords.dart';
import '../../core/location/simulated_sources.dart';
import '../../l10n/gen/app_localizations.dart';
import '../debug/debug_panel.dart';
import '../poi/model/poi.dart';
import '../poi/poi_detail_sheet.dart';
import '../poi/poi_filter.dart';
import '../poi/poi_filter_bar.dart';
import '../poi/poi_repository.dart';
import 'avatar_layer.dart';
import 'demo_controls.dart';
import 'georef.dart';
import 'location_controls.dart';
import 'map_meta.dart';
import 'poi_marker_layer.dart';
import 'user_location.dart';

/// Main screen: illustrated map with POI markers, filters, a list button
/// and, once the user switches location on, their avatar.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with TickerProviderStateMixin {
  final _mapController = MapController();
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final _followMove = AnimationController(
    vsync: this,
    duration: UserAvatarLayer.glide,
  )..addListener(_followStep);

  /// Camera keeps the avatar in the middle until the user moves the map.
  bool _following = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from the system settings: permission or GPS may be on now.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        final state = ref.read(userLocationProvider);
        if (state.enabled && !state.active) {
          ref.invalidate(userLocationProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _flight.dispose();
    _followMove.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final meta = ref.watch(mapMetaProvider);
    final pois = ref.watch(poisProvider);
    final position = ref.watch(userPositionProvider);
    ref.listen(userPositionProvider, (_, next) {
      if (_following && next != null) _centerOn(next);
    });

    return Scaffold(
      // No text input here; without this the map would shrink while the
      // keyboard is open on the list screen above it, skewing the camera.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (demoModeEnabled) const LanguageButton(),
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
              onTap: (point) => _placeManually(meta, point),
              onUserMove: () {
                _followMove.stop();
                if (_following) setState(() => _following = false);
              },
              layers: [
                // Development aid only; not in presentation builds.
                if (debugPanelEnabled && !demoBuild)
                  TrailsDebugLayer(coords: meta.rasterCoords),
                PoiMarkerLayer(
                  pois: ref.watch(visiblePoisProvider),
                  coords: meta.rasterCoords,
                  // GPS-positioned POIs appear once the fit is ready.
                  transform: ref.watch(geoTransformProvider).value,
                  labelZoom: labelZoomFor(meta),
                  onTap: (poi) => showPoiDetailSheet(context, poi),
                ),
                if (_avatarPoint(meta, position) case final point?)
                  UserAvatarLayer(
                    point: point,
                    heading: position!.fix.heading,
                    accuracyPx: position.fix.accuracy / _metersPerPixel,
                    maxZoom: meta.maxZoom,
                  ),
              ],
            ),
            const Positioned(top: 4, left: 0, right: 0, child: PoiFilterBar()),
            const Positioned(
              left: 12,
              right: 88,
              bottom: 20,
              child: LocationBanner(),
            ),
            if (demoModeEnabled)
              Positioned(
                right: 16,
                bottom: 88,
                child: DemoButton(
                  onStarted: () => setState(() => _following = true),
                ),
              ),
            Positioned(
              right: 16,
              bottom: 16,
              child: LocationButton(
                following: _following,
                onCenter: () {
                  setState(() => _following = true);
                  if (ref.read(userPositionProvider) case final p?) {
                    _centerOn(p);
                  }
                },
              ),
            ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  double get _metersPerPixel =>
      ref.read(geoTransformProvider).value?.metersPerPixel ?? 1;

  /// Where to draw the avatar; `null` hides it (off the plateau, or no
  /// georeferencing to place it with).
  static LatLng? _avatarPoint(MapMeta meta, UserPosition? position) {
    final px = position?.pixel;
    if (position == null || px == null || !position.onKuk) return null;
    return meta.rasterCoords.pixelToLatLng(Offset(px.x, px.y));
  }

  /// Glides the camera to the avatar. Fixes can arrive while the previous
  /// glide is still running: it then simply continues towards the new
  /// target from wherever the camera is.
  void _centerOn(UserPosition position) {
    final meta = ref.read(mapMetaProvider).value;
    final point = meta == null ? null : _avatarPoint(meta, position);
    if (point == null) return;
    _followFrom = _mapController.camera.center;
    _followTo = point;
    unawaited(_followMove.forward(from: 0));
  }

  LatLng? _followFrom;
  LatLng? _followTo;

  void _followStep() {
    final (from, to) = (_followFrom, _followTo);
    if (from == null || to == null) return;
    final t = Curves.easeInOut.transform(_followMove.value);
    _mapController.move(
      LatLng(
        from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t,
      ),
      _mapController.camera.zoom,
    );
  }

  /// Debug "Tap" source: a tap on the map becomes the user's position.
  void _placeManually(MapMeta meta, LatLng point) {
    if (ref.read(locationSettingsProvider).kind !=
        LocationSourceKind.manualTap) {
      return;
    }
    final source = ref.read(locationSourceProvider).value;
    final transform = ref.read(geoTransformProvider).value;
    if (source is! ManualTapSource || transform == null) return;
    final px = meta.rasterCoords.latLngToPixel(point);
    final gps = transform.toLatLon(px.dx, px.dy);
    ref.read(locationEnabledProvider.notifier).set(true);
    source.place(gps.lat, gps.lon);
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

  Future<void> _flyTo(LatLng target, double zoom) =>
      _animateCamera(_flight, target, zoom, Curves.easeInOutCubic);

  Future<void> _animateCamera(
    AnimationController controller,
    LatLng target,
    double zoom,
    Curve curveType,
  ) async {
    final camera = _mapController.camera;
    final lat = Tween(begin: camera.center.latitude, end: target.latitude);
    final lng = Tween(begin: camera.center.longitude, end: target.longitude);
    final z = Tween(begin: camera.zoom, end: zoom);
    final curve = CurvedAnimation(parent: controller, curve: curveType);
    void step() => _mapController.move(
      LatLng(lat.evaluate(curve), lng.evaluate(curve)),
      z.evaluate(curve),
    );
    controller.addListener(step);
    try {
      await controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Screen disposed mid-flight.
    } finally {
      controller.removeListener(step);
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
    this.onTap,
    this.onUserMove,
  });

  final MapMeta meta;
  final MapController? controller;

  /// Tap on the map (not on a marker).
  final ValueChanged<LatLng>? onTap;

  /// The user panned or zoomed the map by hand.
  final VoidCallback? onUserMove;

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
        final maxZoom = (meta.maxZoom + overZoom).toDouble();
        final start = meta.start;
        return FlutterMap(
          mapController: controller,
          options: MapOptions(
            crs: coords.crs,
            initialCenter: start == null
                ? coords.center
                : coords.pixelToLatLng(Offset(start.x, start.y)),
            initialZoom: start == null
                ? minZoom
                : start
                      .zoomFor(constraints.biggest, meta.maxZoom)
                      .clamp(minZoom, maxZoom),
            minZoom: minZoom,
            maxZoom: maxZoom,
            backgroundColor: AppColors.parchment,
            backgroundGridOptions: null,
            cameraConstraint: CameraConstraint.contain(bounds: coords.bounds),
            onTap: onTap == null ? null : (_, point) => onTap!(point),
            onPositionChanged: onUserMove == null
                ? null
                : (_, hasGesture) {
                    if (hasGesture) onUserMove!();
                  },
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
            if (meta.attribution case final credit?) MapCredit(text: credit),
          ],
        );
      },
    );
  }
}

/// Debug builds: trails from paths.geojson, to see what snapping uses.
class TrailsDebugLayer extends ConsumerWidget {
  const TrailsDebugLayer({super.key, required this.coords});

  final RasterCoords coords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trails = ref.watch(trailsProvider).value;
    final transform = ref.watch(geoTransformProvider).value;
    if (trails == null || transform == null) return const SizedBox.shrink();
    LatLng toMap(GeoPoint p) {
      final px = transform.toPixel(p.lat, p.lon);
      return coords.pixelToLatLng(Offset(px.x, px.y));
    }

    return PolylineLayer(
      polylines: [
        for (final trail in trails)
          Polyline(
            points: [for (final p in trail) toMap(p)],
            color: AppColors.pine.withValues(alpha: 0.75),
            strokeWidth: 3,
            pattern: StrokePattern.dashed(segments: const [10, 6]),
          ),
      ],
    );
  }
}

/// Licence credit for the map image (bottom left, below the banners).
class MapCredit extends StatelessWidget {
  const MapCredit({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomLeft,
    child: Container(
      margin: const EdgeInsets.all(2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.parchment.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10, color: AppColors.bark),
      ),
    ),
  );
}
