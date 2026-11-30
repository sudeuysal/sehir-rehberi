import '../../models/category_model.dart';
import '../../models/city_model.dart';
import '../../models/place_model.dart';

/// Kategori + seçilen alt kategoriler. Boş [subCategoryIds] = kategorinin tamamı.
class CategorySelection {
  final String categoryId;
  final Set<String> subCategoryIds;
  const CategorySelection(this.categoryId, this.subCategoryIds);
}

/// Veri kaynağından bağımsız soyutlama. Mock, Google Places veya Overpass
/// implementasyonları bu arayüzü uygular.
abstract class PlaceRepository {
  Future<List<CityModel>> getCities();
  Future<List<CategoryModel>> getCategories();
  Future<List<PlaceModel>> searchPlaces({
    required CityModel city,
    required List<CategorySelection> selections,
  });
}
