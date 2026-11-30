import '../../models/category_model.dart';
import '../../models/city_model.dart';
import '../../models/place_model.dart';
import '../mock_database.dart';
import '../turkey_cities.dart';
import 'place_repository.dart';

class MockPlaceRepository implements PlaceRepository {
  const MockPlaceRepository();

  static const _latency = Duration(milliseconds: 450);

  @override
  Future<List<CityModel>> getCities() async {
    await Future<void>.delayed(_latency);
    return TurkeyCities.all;
  }

  @override
  Future<List<CategoryModel>> getCategories() async =>
      MockDatabase.categories;

  @override
  Future<List<PlaceModel>> searchPlaces({
    required CityModel city,
    required List<CategorySelection> selections,
  }) async {
    await Future<void>.delayed(_latency);
    final cityPlaces =
        MockDatabase.places.where((p) => p.cityId == city.id).toList();
    final result = <PlaceModel>[];
    for (final sel in selections) {
      final inCategory =
          cityPlaces.where((p) => p.categoryId == sel.categoryId).toList();
      final matched = sel.subCategoryIds.isEmpty
          ? inCategory
          : inCategory
              .where((p) => p.subCategoryIds.any(sel.subCategoryIds.contains))
              .toList();
      // Alt kategoride sonuç yoksa kategorinin geneline düş.
      result.addAll(matched.isEmpty ? inCategory : matched);
    }
    return {for (final p in result) p.id: p}.values.toList();
  }
}
