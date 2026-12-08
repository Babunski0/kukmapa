import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/geo/geo_transform.dart';
import '../../l10n/gen/app_localizations.dart';
import '../map/georef.dart';
import '../map/user_location.dart';

/// Developer tools; shown in debug builds, and in a release build made
/// with `--dart-define=DEBUG_PANEL=true` (the web demo, see README).
const debugPanelEnabled = kDebugMode || bool.fromEnvironment('DEBUG_PANEL');

Future<void> showDebugPanel(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.55,
    maxChildSize: 0.92,
    builder: (context, controller) => DebugPanel(scrollController: controller),
  ),
);

class DebugPanel extends StatelessWidget {
  const DebugPanel({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(
          l10n.debugPanelTitle,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        const LocationDebugSection(),
        const Divider(height: 32),
        const GeorefDebugSection(),
      ],
    );
  }
}

/// Control point count, fit RMSE, scale and per-point residuals.
class GeorefDebugSection extends ConsumerWidget {
  const GeorefDebugSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final transform = ref.watch(geoTransformProvider);
    final points = ref.watch(controlPointsProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.debugGeorefTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (points != null) Text(l10n.debugControlPoints(points.length)),
        switch (transform) {
          AsyncData(:final value) => _FitDetails(transform: value),
          AsyncError(:final error) => Text(
            l10n.debugGeorefError(
              error is GeoFitException ? error.message : '$error',
            ),
            style: TextStyle(color: theme.colorScheme.error),
          ),
          _ => const LinearProgressIndicator(),
        },
      ],
    );
  }
}

class _FitDetails extends StatelessWidget {
  const _FitDetails({required this.transform});

  final GeoTransform transform;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mpp = transform.metersPerPixel;
    final worst = transform.rmsePx * 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.debugRmse(
            transform.rmsePx.toStringAsFixed(2),
            (transform.rmsePx * mpp).toStringAsFixed(2),
          ),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(l10n.debugScale(mpp.toStringAsFixed(3))),
        const SizedBox(height: 8),
        for (final r in transform.residuals)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              r.distancePx > worst && transform.rmsePx > 0
                  ? Icons.warning_amber_rounded
                  : Icons.place_outlined,
            ),
            title: Text(
              '${r.point.id}  ${r.distancePx.toStringAsFixed(2)} px  '
              '(${(r.distancePx * mpp).toStringAsFixed(2)} m)',
            ),
            subtitle: r.point.note.isEmpty ? null : Text(r.point.note),
          ),
      ],
    );
  }
}

/// Location source picker (GPS / GPX replay / tap), replay options, snap
/// switch and a live readout of the latest fix.
class LocationDebugSection extends ConsumerWidget {
  const LocationDebugSection({super.key});

  static const speeds = [1.0, 5.0, 20.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(locationSettingsProvider);
    final routes = ref.watch(simRoutesProvider).value ?? const <String>[];
    final state = ref.watch(userLocationProvider);
    final position = ref.watch(userPositionProvider);
    void update(LocationSettings s) =>
        ref.read(locationSettingsProvider.notifier).update(s);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.debugLocationTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<LocationSourceKind>(
          segments: [
            ButtonSegment(
              value: LocationSourceKind.gps,
              label: Text(l10n.debugSourceGps),
              icon: const Icon(Icons.gps_fixed),
            ),
            ButtonSegment(
              value: LocationSourceKind.gpxReplay,
              label: Text(l10n.debugSourceGpx),
              icon: const Icon(Icons.route_outlined),
            ),
            ButtonSegment(
              value: LocationSourceKind.manualTap,
              label: Text(l10n.debugSourceTap),
              icon: const Icon(Icons.touch_app_outlined),
            ),
          ],
          selected: {settings.kind},
          onSelectionChanged: (s) {
            update(settings.copyWith(kind: s.first));
            // Simulated sources need no permission: start right away.
            if (s.first != LocationSourceKind.gps) {
              ref.read(locationEnabledProvider.notifier).set(true);
            }
          },
        ),
        if (settings.kind == LocationSourceKind.gpxReplay &&
            routes.isNotEmpty) ...[
          const SizedBox(height: 8),
          DropdownButton<String>(
            key: const ValueKey('debug-route'),
            isExpanded: true,
            value: settings.route ?? routes.first,
            items: [
              for (final r in routes)
                DropdownMenuItem(
                  value: r,
                  child: Text(
                    l10n.debugRoute(
                      r.substring(simRoutesDir.length).replaceAll('.gpx', ''),
                    ),
                  ),
                ),
            ],
            onChanged: (r) => update(settings.copyWith(route: r)),
          ),
          Text(l10n.debugSpeed, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SegmentedButton<double>(
            segments: [
              for (final v in speeds)
                ButtonSegment(value: v, label: Text('${v.round()}×')),
            ],
            selected: {settings.speed},
            onSelectionChanged: (s) =>
                update(settings.copyWith(speed: s.first)),
          ),
        ],
        if (settings.kind == LocationSourceKind.manualTap) ...[
          const SizedBox(height: 8),
          Text(l10n.debugTapHint),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.debugSnap),
          value: settings.snapToTrails,
          onChanged: (v) => update(settings.copyWith(snapToTrails: v)),
        ),
        Text(
          l10n.debugStatus(
            !state.enabled ? 'off' : state.availability?.name ?? '…',
          ),
        ),
        if (position == null)
          Text(l10n.debugNoFix)
        else ...[
          Text(
            l10n.debugFixLatLon(
              '${position.fix.lat.toStringAsFixed(6)}, '
              '${position.fix.lon.toStringAsFixed(6)}',
            ),
          ),
          Text(
            l10n.debugFixAccuracy(
              position.fix.accuracy.toStringAsFixed(1),
              position.fix.speed?.toStringAsFixed(1) ?? '–',
              position.fix.heading == null
                  ? '–'
                  : '${position.fix.heading!.round()}°',
            ),
          ),
          if (position.pixel case final px?)
            Text(
              l10n.debugFixPixel(
                '${px.x.toStringAsFixed(0)}, ${px.y.toStringAsFixed(0)}',
              ),
            ),
          if (position.trailDistance case final d?)
            Text(
              '${l10n.debugTrailDistance(d.toStringAsFixed(1))}'
              '${position.snapped ? ' ✓' : ''}',
            ),
          Text(position.onKuk ? l10n.debugOnKukYes : l10n.debugOnKukNo),
        ],
      ],
    );
  }
}
