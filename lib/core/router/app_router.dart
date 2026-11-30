import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_providers.dart';
import '../../screens/add_place_screen.dart';
import '../../screens/map_selection_screen.dart';
import '../../screens/mode_selection_screen.dart';
import '../../screens/results_and_plan_screen.dart';
import '../../screens/single_target_screen.dart';
import '../../screens/trip_planner_screen.dart';

class AppRoutes {
  AppRoutes._();
  static const map = '/';
  static const mode = '/mode';
  static const single = '/single';
  static const planner = '/planner';
  static const results = '/results';
  static const addPlace = '/add-place';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.map,
    // Şehir seçilmeden alt ekranlara (ör. web'de doğrudan URL) girilmesin.
    redirect: (context, state) {
      final hasCity = ref.read(selectedCityProvider) != null;
      if (!hasCity && state.matchedLocation != AppRoutes.map) {
        return AppRoutes.map;
      }
      return null;
    },
    routes: [
      GoRoute(
          path: AppRoutes.map,
          builder: (_, __) => const MapSelectionScreen()),
      GoRoute(
          path: AppRoutes.mode,
          builder: (_, __) => const ModeSelectionScreen()),
      GoRoute(
          path: AppRoutes.single,
          builder: (_, __) => const SingleTargetScreen()),
      GoRoute(
          path: AppRoutes.planner,
          builder: (_, __) => const TripPlannerScreen()),
      GoRoute(
          path: AppRoutes.results,
          builder: (_, __) => const ResultsAndPlanScreen()),
      GoRoute(
          path: AppRoutes.addPlace,
          builder: (_, __) => const AddPlaceScreen()),
    ],
  );
});
