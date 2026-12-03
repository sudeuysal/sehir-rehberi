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

  test('öneren güveni oylarla artar, yeni önerici etiketiyle başlar', () {
    final places = [
      _p('a', 'duzce', 'tatli', []).copyWithAuthor('Sude'),
      _p('b', 'duzce', 'yemek', []).copyWithAuthor('Sude'),
      _p('c', 'duzce', 'yemek', []).copyWithAuthor('Ali'),
    ];
    expect(AuthorTrust.of('Sude', places, const {}).label, 'Yeni Önerici');

    final votes = {
      'a': const PlaceVotes(up: 6, down: 0),
      'b': const PlaceVotes(up: 4, down: 1),
      'c': const PlaceVotes(up: 0, down: 4),
    };
    final sude = AuthorTrust.of('Sude', places, votes);
    final ali = AuthorTrust.of('Ali', places, votes);
    expect(sude.total, 11);
    expect(sude.label, 'Çok Güvenilir');
    expect(ali.label, 'Az Güvenilir');
    expect(sude.score, greaterThan(ali.score));
  });
}

extension on PlaceModel {
  PlaceModel copyWithAuthor(String a) => PlaceModel(
        id: id,
        cityId: cityId,
        name: name,
        categoryId: categoryId,
        subCategoryIds: subCategoryIds,
        whyHere: whyHere,
        address: address,
        location: location,
        source: source,
        authorName: a,
      );
}
