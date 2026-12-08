import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/build_flags.dart';
import '../../l10n/gen/app_localizations.dart';
import 'user_location.dart';

/// Demo walk button; shown in debug and presentation builds.
const demoModeEnabled = kDebugMode || demoBuild;

/// Route and speed of the demo walk (a recorded loop over the plateau).
const demoRoute = '${simRoutesDir}walk_plateau.gpx';
const demoSpeed = 5.0;

/// Whether the demo walk is what currently drives the avatar.
final demoRunningProvider = Provider<bool>(
  (ref) =>
      ref.watch(locationEnabledProvider) &&
      ref.watch(locationSettingsProvider).kind == LocationSourceKind.gpxReplay,
);

/// Starts the demo walk: the recorded route replaces GPS and location is
/// switched on.
void startDemo(WidgetRef ref) {
  ref
      .read(locationSettingsProvider.notifier)
      .update(
        const LocationSettings(
          kind: LocationSourceKind.gpxReplay,
          route: demoRoute,
          speed: demoSpeed,
        ),
      );
  ref.read(locationEnabledProvider.notifier).set(true);
}

/// Back to the normal app: real GPS, location off.
void stopDemo(WidgetRef ref) {
  ref.read(locationEnabledProvider.notifier).set(false);
  ref.read(locationSettingsProvider.notifier).update(const LocationSettings());
}

class DemoButton extends ConsumerWidget {
  const DemoButton({super.key, required this.onStarted});

  /// Called after the demo starts (the map then follows the avatar).
  final VoidCallback onStarted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final running = ref.watch(demoRunningProvider);
    return FloatingActionButton.extended(
      heroTag: 'demo',
      onPressed: () {
        if (running) {
          stopDemo(ref);
        } else {
          startDemo(ref);
          onStarted();
        }
      },
      icon: Icon(running ? Icons.stop_rounded : Icons.directions_walk_rounded),
      label: Text(running ? l10n.demoStop : l10n.demoStart),
    );
  }
}
