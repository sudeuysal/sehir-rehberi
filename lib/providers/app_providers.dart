import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/google_places_repository.dart';
import '../data/repositories/mock_place_repository.dart';
import '../data/repositories/osm_place_repository.dart';
import '../data/repositories/place_repository.dart';
import '../models/category_model.dart';
import '../models/city_model.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';
import '../models/route_step_model.dart';
import '../services/location_service.dart';
import '../services/route_planner.dart';
import 'user_places_provider.dart';

// -----------------------------------------------------------------------------
// Altyapı
// -----------------------------------------------------------------------------
const _placesApiKey = String.fromEnvironment('PLACES_API_KEY');
const _useSampleData = bool.fromEnvironment('USE_SAMPLE_DATA');

final placeRepositoryProvider = Provider<PlaceRepository>((ref) {
  // Öncelik: Google (anahtar varsa) > OpenStreetMap (gerçek, anahtarsız).
  // Çevrimdışı/demo için: --dart-define=USE_SAMPLE_DATA=true
  if (_placesApiKey.isNotEmpty) return GooglePlacesRepository(_placesApiKey);
  if (_useSampleData) return const MockPlaceRepository();
  return OsmPlaceRepository();
});

final locationServiceProvider =
    Provider<LocationService>((ref) => const LocationService());

final routePlannerProvider =
    Provider<RoutePlanner>((ref) => RoutePlanner(ref.watch(locationServiceProvider)));

// -----------------------------------------------------------------------------
// Tema (açık / koyu / sistem)
// -----------------------------------------------------------------------------
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

// -----------------------------------------------------------------------------
// Şehir & kategori verisi
// -----------------------------------------------------------------------------
final citiesProvider = FutureProvider<List<CityModel>>(
    (ref) => ref.watch(placeRepositoryProvider).getCities());

final categoriesProvider = FutureProvider<List<CategoryModel>>(
    (ref) => ref.watch(placeRepositoryProvider).getCategories());

final citySearchQueryProvider = StateProvider<String>((ref) => '');

final filteredCitiesProvider = Provider<AsyncValue<List<CityModel>>>((ref) {
  final q = ref.watch(citySearchQueryProvider).trim().toLowerCase();
  return ref.watch(citiesProvider).whenData((cities) {
    if (q.isEmpty) return cities;
    return cities
        .where((c) =>
            c.name.toLowerCase().contains(q) ||
            c.plateCode.contains(q) ||
            c.displayName.toLowerCase().contains(q))
        .toList();
  });
});

final selectedCityProvider = StateProvider<CityModel?>((ref) => null);

// -----------------------------------------------------------------------------
// Mod
// -----------------------------------------------------------------------------
enum AppMode { singleTarget, tripPlanner }

final appModeProvider = StateProvider<AppMode>((ref) => AppMode.singleTarget);

// -----------------------------------------------------------------------------
// Konum referansı
// -----------------------------------------------------------------------------
enum ReferenceType { gps, cityPoint }

class LocationReference {
  final ReferenceType type;
  final String label;
  final GeoPoint? point;
  final bool isLoading;
  final String? error;

  const LocationReference({
    required this.type,
    required this.label,
    this.point,
    this.isLoading = false,
    this.error,
  });
}

class LocationReferenceNotifier extends StateNotifier<LocationReference> {
  LocationReferenceNotifier(this._ref, CityModel? city)
      : super(_defaultFor(city));

  final Ref _ref;

  static LocationReference _defaultFor(CityModel? city) {
    if (city == null) {
      return const LocationReference(
          type: ReferenceType.cityPoint, label: 'Şehir seçilmedi');
    }
    final p = city.referencePoints.first;
    return LocationReference(
        type: ReferenceType.cityPoint, label: p.name, point: p.location);
  }

  void selectPoint(ReferencePoint point) {
    state = LocationReference(
        type: ReferenceType.cityPoint, label: point.name, point: point.location);
  }

  Future<void> useGps() async {
    final previous = state;
    state = LocationReference(
        type: ReferenceType.gps,
        label: 'Konum alınıyor…',
        point: previous.point,
        isLoading: true);
    try {
      final pos = await _ref.read(locationServiceProvider).currentPosition();
      state = LocationReference(
          type: ReferenceType.gps, label: 'Mevcut GPS Konumum', point: pos);
    } catch (e) {
      state = LocationReference(
        type: previous.type,
        label: previous.label,
        point: previous.point,
        error: e.toString(),
      );
    }
  }
}

/// Şehir değiştiğinde konum referansı otomatik olarak şehir merkezine döner.
final locationReferenceProvider =
    StateNotifierProvider<LocationReferenceNotifier, LocationReference>(
        (ref) => LocationReferenceNotifier(ref, ref.watch(selectedCityProvider)));

// -----------------------------------------------------------------------------
// Tek hedef seçimi
// -----------------------------------------------------------------------------
final singleCategoryProvider = StateProvider<String?>((ref) => null);
final singleSubCategoryProvider = StateProvider<String?>((ref) => null);

// -----------------------------------------------------------------------------
// Çoklu plan seçimi: kategoriId -> alt kategori id kümesi
// -----------------------------------------------------------------------------
class TripSelectionNotifier extends StateNotifier<Map<String, Set<String>>> {
  TripSelectionNotifier() : super(const {});

  void toggleCategory(String categoryId) {
    final next = {...state};
    if (next.containsKey(categoryId)) {
      next.remove(categoryId);
    } else {
      next[categoryId] = <String>{};
    }
    state = next;
  }

  void toggleSub(String categoryId, String subId) {
    final next = {...state};
    final subs = {...(next[categoryId] ?? <String>{})};
    subs.contains(subId) ? subs.remove(subId) : subs.add(subId);
    next[categoryId] = subs;
    state = next;
  }

  void clear() => state = const {};
}

final tripSelectionProvider =
    StateNotifierProvider<TripSelectionNotifier, Map<String, Set<String>>>(
        (ref) => TripSelectionNotifier());

/// "Planımı Oluştur (X Seçim)" butonundaki X.
final tripSelectionCountProvider = Provider<int>((ref) {
  final sel = ref.watch(tripSelectionProvider);
  return sel.values.fold<int>(0, (sum, s) => sum + (s.isEmpty ? 1 : s.length));
});

// -----------------------------------------------------------------------------
// Sonuçlar
// -----------------------------------------------------------------------------
/// Sonuç ekranına gidilirken "dondurulan" sorgu.
class ResultsQuery {
  final AppMode mode;
  final List<CategorySelection> selections;
  const ResultsQuery(this.mode, this.selections);
}

final resultsQueryProvider = StateProvider<ResultsQuery?>((ref) => null);

/// Kullanıcının seçtiği tüm alt kategoriler (kart etiketlerinde öncelik için).
final selectedSubCategoryIdsProvider = Provider<Set<String>>((ref) {
  final query = ref.watch(resultsQueryProvider);
  return {for (final s in query?.selections ?? const []) ...s.subCategoryIds};
});

final sortOptionProvider = StateProvider<SortOption>((ref) => SortOption.popular);

enum ResultsView { list, route }

final resultsViewProvider = StateProvider<ResultsView>((ref) => ResultsView.list);

/// Referans konuma göre mesafesi hesaplanmış (sıralanmamış) mekanlar.
final rankedPlacesProvider = FutureProvider<List<RankedPlace>>((ref) async {
  final city = ref.watch(selectedCityProvider);
  final query = ref.watch(resultsQueryProvider);
  final refPoint = ref.watch(locationReferenceProvider.select((s) => s.point));
  if (city == null || query == null) return const [];
  // OSM mekanları ve backend'deki kullanıcı önerileri birlikte yüklenir.
  final osmFuture = ref
      .watch(placeRepositoryProvider)
      .searchPlaces(city: city, selections: query.selections);
  await ref.read(communityProvider.notifier).loadCity(city.id);
  // Kullanıcı önerileri, önerenin güven skoruna göre sıralanır.
  final community = ref.watch(communityProvider);
  final userPlaces = CommunityNotifier.matching(
          community.places, city.id, query.selections)
      .map((p) => p.copyWith(
          infoScore: (community.trust[p.authorName] ??
                  AuthorTrust.of(p.authorName, community.places,
                      community.votes))
              .score))
      .toList();
  final places = await osmFuture;
  return ref
      .watch(locationServiceProvider)
      .rank([...userPlaces, ...places], refPoint ?? city.center);
});

final sortedPlacesProvider = Provider<AsyncValue<List<RankedPlace>>>((ref) {
  final sort = ref.watch(sortOptionProvider);
  final service = ref.watch(locationServiceProvider);
  return ref.watch(rankedPlacesProvider).whenData((l) => service.sort(l, sort));
});

final routePlanProvider = Provider<AsyncValue<List<RouteStepModel>>>((ref) {
  final city = ref.watch(selectedCityProvider);
  final query = ref.watch(resultsQueryProvider);
  final start = ref.watch(locationReferenceProvider.select((s) => s.point)) ??
      city?.center;
  final planner = ref.watch(routePlannerProvider);
  return ref.watch(rankedPlacesProvider).whenData((places) {
    if (places.isEmpty || start == null || query == null) return const [];
    return query.mode == AppMode.tripPlanner
        ? planner.buildTripPlan(candidates: places, start: start)
        : planner.buildNearestTour(candidates: places, start: start);
  });
});
