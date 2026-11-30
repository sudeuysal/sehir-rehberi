import 'package:flutter_test/flutter_test.dart';
import 'package:sehir_rehberi/data/mock_database.dart';
import 'package:sehir_rehberi/data/repositories/mock_place_repository.dart';
import 'package:sehir_rehberi/data/repositories/place_repository.dart';
import 'package:sehir_rehberi/services/location_service.dart';
import 'package:sehir_rehberi/services/route_planner.dart';

void main() {
  const repo = MockPlaceRepository();
  const loc = LocationService();

  for (final city in MockDatabase.cities) {
    test('${city.displayName}: her alt kategoride gerçek eşleşme var', () {
      final missing = <String>[];
      for (final cat in MockDatabase.categories) {
        for (final sub in cat.subCategories) {
          final exact = MockDatabase.places.any((p) =>
              p.cityId == city.id &&
              p.categoryId == cat.id &&
              p.subCategoryIds.contains(sub.id));
          if (!exact) missing.add('${cat.name} > ${sub.name}');
        }
      }
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    test('${city.displayName}: tüm kategorilerle rota oluşuyor', () async {
      final places = await repo.searchPlaces(
        city: city,
        selections: [
          for (final c in MockDatabase.categories) CategorySelection(c.id, {})
        ],
      );
      final ranked = loc.rank(places, city.center);
      final steps = const RoutePlanner(LocationService())
          .buildTripPlan(candidates: ranked, start: city.center);
      expect(steps.length, MockDatabase.categories.length);
      // Bütün mekanlar şehir merkezine makul uzaklıkta mı (koordinat hatası)?
      for (final r in ranked) {
        expect(r.distanceKm, lessThan(60),
            reason: '${r.place.name} çok uzak: ${r.distanceKm} km');
      }
    });
  }
}
