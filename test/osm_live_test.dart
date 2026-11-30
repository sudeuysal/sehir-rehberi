// Gerçek OpenStreetMap API'sine bağlanan duman testi.
// İnternet gerektirdiği için varsayılan olarak atlanır:
//   flutter test test/osm_live_test.dart --dart-define=LIVE=true
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sehir_rehberi/data/mock_database.dart';
import 'package:sehir_rehberi/data/repositories/osm_place_repository.dart';
import 'package:sehir_rehberi/data/repositories/place_repository.dart';
import 'package:sehir_rehberi/data/turkey_cities.dart';

const _live = bool.fromEnvironment('LIVE');

void main() {
  setUpAll(() => HttpOverrides.global = null);

  for (final id in ['adana', 'istanbul', 'trabzon', 'van']) {
    test('$id: tüm kategorilerde gerçek mekan geliyor', () async {
      final city = TurkeyCities.all.firstWhere((c) => c.id == id);
      final repo = OsmPlaceRepository();
      final places = await repo.searchPlaces(
        city: city,
        selections: [
          for (final c in MockDatabase.categories) CategorySelection(c.id, {})
        ],
      );
      final byCat = <String, int>{};
      for (final p in places) {
        byCat[p.categoryId] = (byCat[p.categoryId] ?? 0) + 1;
      }
      // ignore: avoid_print
      print('${city.displayName}: ${places.length} mekan $byCat');
      // ignore: avoid_print
      print('  örnekler: ${places.take(5).map((p) => '${p.name} [${p.subCategoryIds.join(',')}]').join(' | ')}');
      expect(places, isNotEmpty);
      expect(byCat.length, greaterThanOrEqualTo(4));
    }, skip: !_live, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('81 il geçerli: plaka 01-81 benzersiz, koordinatlar Türkiye içinde', () {
    final all = TurkeyCities.all;
    expect(all.length, 81);
    expect(all.map((c) => c.plateCode).toSet().length, 81);
    expect(all.map((c) => c.id).toSet().length, 81);
    for (final c in all) {
      expect(c.center.lat, inInclusiveRange(35.8, 42.2), reason: c.name);
      expect(c.center.lng, inInclusiveRange(25.9, 44.9), reason: c.name);
    }
  });

  test('OSM yanıtı doğru tarza ayrılıyor', () {
    final city = TurkeyCities.all.firstWhere((c) => c.id == 'adana');
    final json = {
      'elements': [
        {'type': 'node', 'id': 1, 'lat': 37.0, 'lon': 35.3,
         'tags': {'name': 'Vakko', 'shop': 'clothes', 'website': 'x'}},
        {'type': 'node', 'id': 2, 'lat': 37.0, 'lon': 35.3,
         'tags': {'name': 'Kilit Kaçış', 'leisure': 'escape_game'}},
        {'type': 'way', 'id': 3, 'center': {'lat': 37.0, 'lon': 35.3},
         'tags': {'name': 'Mesut Kebap', 'amenity': 'restaurant', 'cuisine': 'kebab'}},
        {'type': 'node', 'id': 4, 'lat': 37.0, 'lon': 35.3,
         'tags': {'shop': 'clothes'}}, // adsız: atlanmalı
      ],
    };
    final places = OsmPlaceRepository.parse(json, city, [
      const CategorySelection('giyim', {'old_money'}),
      const CategorySelection('oyun', {}),
      const CategorySelection('yemek', {'kebap'}),
    ]);
    final names = {for (final p in places) p.name: p.subCategoryIds};
    expect(names['Vakko'], ['old_money']);
    expect(names['Kilit Kaçış'], contains('kacis'));
    expect(names['Mesut Kebap'], ['kebap']);
    expect(places.length, 3);
  });
}
