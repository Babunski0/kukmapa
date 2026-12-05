import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/geo/geo_transform.dart';
import '../../l10n/gen/app_localizations.dart';
import '../map/georef.dart';

/// Developer tools; shown only in debug builds.
///
/// TODO(phase4): location source picker, raw lat/lon, accuracy, pixel,
/// snap on/off.
const debugPanelEnabled = kDebugMode;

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
