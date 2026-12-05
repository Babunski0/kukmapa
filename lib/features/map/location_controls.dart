import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/location/geolocator_source.dart';
import '../../core/location/location_source.dart';
import '../../l10n/gen/app_localizations.dart';
import 'user_location.dart';

/// Switches location on after the user asked for it. Shows our own short
/// explanation before the system permission dialog.
Future<void> enableLocation(BuildContext context, WidgetRef ref) async {
  final source = await ref.read(locationSourceProvider.future);
  if (await source.check() == LocationAvailability.denied) {
    if (!context.mounted || !await showLocationRationale(context)) return;
    await source.request();
  }
  ref.read(locationEnabledProvider.notifier).set(true);
  // Picks up a permission granted just now.
  ref.invalidate(userLocationProvider);
}

/// `true` when the user wants to continue to the system dialog.
Future<bool> showLocationRationale(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.my_location_rounded),
      title: Text(l10n.locationRationaleTitle),
      content: Text(l10n.locationRationaleBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.locationRationaleLater),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.locationRationaleContinue),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// One-line status at the bottom of the map: location problems, "not at
/// the upper station", weak signal. Nothing when all is well.
class LocationBanner extends ConsumerWidget {
  const LocationBanner({super.key, this.api = const GeolocatorApi()});

  final GeolocatorApi api;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(userLocationProvider);
    final position = ref.watch(userPositionProvider);
    if (!state.enabled) return const SizedBox.shrink();

    final (icon, text, action) = switch (state.availability) {
      null => (null, null, null),
      LocationAvailability.serviceDisabled => (
        Icons.location_disabled_rounded,
        l10n.locationServiceOff,
        (l10n.locationTurnOn, () => unawaited(api.openLocationSettings())),
      ),
      LocationAvailability.denied => (
        Icons.location_disabled_rounded,
        l10n.locationDenied,
        (l10n.locationAllow, () => unawaited(enableLocation(context, ref))),
      ),
      LocationAvailability.deniedForever => (
        Icons.location_disabled_rounded,
        l10n.locationDenied,
        (l10n.locationOpenSettings, () => unawaited(api.openAppSettings())),
      ),
      LocationAvailability.ready => switch (position) {
        null => (
          Icons.location_searching_rounded,
          l10n.locationSearching,
          null,
        ),
        UserPosition(onKuk: false) => (
          Icons.explore_outlined,
          l10n.locationNotOnKuk,
          null,
        ),
        UserPosition(weakSignal: true, :final fix) => (
          Icons.signal_cellular_connected_no_internet_0_bar_rounded,
          l10n.locationWeakSignal(fix.accuracy.round().toString()),
          null,
        ),
        _ => (null, null, null),
      },
    };
    if (text == null) return const SizedBox.shrink();

    return Material(
      key: const ValueKey('location-banner'),
      color: AppColors.parchment,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            if (icon != null) Icon(icon, color: AppColors.bark),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
            if (action case (final label, final onPressed))
              TextButton(onPressed: onPressed, child: Text(label)),
          ],
        ),
      ),
    );
  }
}

/// "Show my location" until location is on; then "center on me", filled
/// while the camera follows the user.
class LocationButton extends ConsumerWidget {
  const LocationButton({
    super.key,
    required this.following,
    required this.onCenter,
  });

  final bool following;
  final VoidCallback onCenter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enabled = ref.watch(locationEnabledProvider);
    return FloatingActionButton(
      heroTag: 'location',
      tooltip: enabled ? l10n.locationCenter : l10n.locationShowMe,
      onPressed: enabled
          ? onCenter
          : () async {
              await enableLocation(context, ref);
              onCenter();
            },
      child: Icon(
        !enabled
            ? Icons.my_location_outlined
            : following
            ? Icons.my_location_rounded
            : Icons.location_searching_rounded,
      ),
    );
  }
}
