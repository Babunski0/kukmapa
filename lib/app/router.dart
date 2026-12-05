import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/map/map_screen.dart';
import '../features/poi/poi_list_screen.dart';
import 'routes.dart';

/// App routes. Onboarding and "About" screens come in phase 5.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: Routes.map,
        builder: (context, state) => const MapScreen(),
        routes: [
          GoRoute(
            path: Routes.poiList.substring(1),
            builder: (context, state) => const PoiListScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
