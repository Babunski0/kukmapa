import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/map/map_screen.dart';

/// App routes. Onboarding and "About" screens come in phase 5.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const MapScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
