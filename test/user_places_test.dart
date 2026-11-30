import 'package:flutter_test/flutter_test.dart';
import 'package:sehir_rehberi/data/repositories/place_repository.dart';
import 'package:sehir_rehberi/models/geo_point.dart';
import 'package:sehir_rehberi/models/place_model.dart';
import 'package:sehir_rehberi/providers/user_places_provider.dart';

PlaceModel _p(String id, String city, String cat, List<String> subs) =>
    PlaceModel(
      id: id,
      cityId: city,
      name: id,
      categoryId: cat,
      subCategoryIds: subs,
      whyHere: '',
      address: '',
      location: const GeoPoint(0, 0),
      source: PlaceSource.user,
    );

void main() {
  final all = [
    _p('kahve', 'duzce', 'tatli', ['kahve3']),
    _p('genel_tatli', 'duzce', 'tatli', []),
    _p('kebap', 'duzce', 'yemek', ['kebap']),
    _p('baska_sehir', 'adana', 'tatli', ['kahve3']),
  ];

  test('kullanıcı mekanı şehir ve kategoriye göre öneriye girer', () {
    final ids = UserPlacesNotifier.matching(all, 'duzce', const [
      CategorySelection('tatli', {'kahve3'}),
    ]).map((p) => p.id);
    expect(ids, containsAll(['kahve', 'genel_tatli']));
    expect(ids, isNot(contains('kebap')));
    expect(ids, isNot(contains('baska_sehir')));
  });

  test('farklı alt tarz seçilirse o tarzdaki mekan çıkmaz', () {
    final ids = UserPlacesNotifier.matching(all, 'duzce', const [
      CategorySelection('tatli', {'pastane'}),
    ]).map((p) => p.id);
    expect(ids, ['genel_tatli']);
  });
}
