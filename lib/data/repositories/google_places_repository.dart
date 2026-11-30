import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/category_model.dart';
import '../../models/city_model.dart';
import '../../models/geo_point.dart';
import '../../models/place_model.dart';
import '../mock_database.dart';
import '../turkey_cities.dart';
import 'place_repository.dart';

/// Google Places API (New) – Text Search ile canlı veri.
/// `flutter run --dart-define=PLACES_API_KEY=xxx` ile anahtar verildiğinde
/// otomatik olarak devreye girer (bkz. app_providers.dart).
class GooglePlacesRepository implements PlaceRepository {
  final String apiKey;
  final http.Client _client;

  GooglePlacesRepository(this.apiKey, {http.Client? client})
      : _client = client ?? http.Client();

  static const _endpoint = 'https://places.googleapis.com/v1/places:searchText';

  @override
  Future<List<CityModel>> getCities() async => TurkeyCities.all;

  @override
  Future<List<CategoryModel>> getCategories() async =>
      MockDatabase.categories;

  @override
  Future<List<PlaceModel>> searchPlaces({
    required CityModel city,
    required List<CategorySelection> selections,
  }) async {
    final results = <PlaceModel>[];
    for (final sel in selections) {
      final category = MockDatabase.categoryById(sel.categoryId);
      final subs = sel.subCategoryIds.isEmpty
          ? [null]
          : sel.subCategoryIds.map(MockDatabase.subCategoryById).toList();
      for (final sub in subs) {
        final query = '${sub?.name ?? category.name} ${city.name}';
        results.addAll(await _search(query, city, category.id, sub?.id));
      }
    }
    return {for (final p in results) p.id: p}.values.toList();
  }

  Future<List<PlaceModel>> _search(
      String query, CityModel city, String categoryId, String? subId) async {
    final res = await _client.post(
      Uri.parse(_endpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask': 'places.id,places.displayName,places.rating,'
            'places.userRatingCount,places.priceLevel,places.formattedAddress,'
            'places.location,places.editorialSummary,places.photos',
      },
      body: jsonEncode({
        'textQuery': query,
        'languageCode': 'tr',
        'maxResultCount': 10,
        'locationBias': {
          'circle': {
            'center': {
              'latitude': city.center.lat,
              'longitude': city.center.lng,
            },
            'radius': 20000.0,
          }
        },
      }),
    );
    if (res.statusCode != 200) {
      throw Exception('Places API hatası (${res.statusCode}): ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['places'] as List<dynamic>? ?? const []);
    return list.map((raw) {
      final m = raw as Map<String, dynamic>;
      final loc = m['location'] as Map<String, dynamic>;
      final photos = m['photos'] as List<dynamic>?;
      final photoName = photos != null && photos.isNotEmpty
          ? (photos.first as Map<String, dynamic>)['name'] as String
          : null;
      return PlaceModel(
        id: m['id'] as String,
        cityId: city.id,
        name: (m['displayName'] as Map<String, dynamic>)['text'] as String,
        categoryId: categoryId,
        subCategoryIds: subId == null ? const [] : [subId],
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (m['userRatingCount'] as num?)?.toInt() ?? 0,
        priceLevel: _priceLevel(m['priceLevel'] as String?),
        whyHere: ((m['editorialSummary'] as Map<String, dynamic>?)?['text']
                as String?) ??
            'Google kullanıcıları tarafından yüksek puanlanan mekan.',
        address: m['formattedAddress'] as String? ?? '',
        location: GeoPoint((loc['latitude'] as num).toDouble(),
            (loc['longitude'] as num).toDouble()),
        source: PlaceSource.google,
        imageUrl: photoName == null
            ? null
            : 'https://places.googleapis.com/v1/$photoName/media'
                '?maxWidthPx=800&key=$apiKey',
      );
    }).toList();
  }

  int _priceLevel(String? level) => switch (level) {
        'PRICE_LEVEL_INEXPENSIVE' => 1,
        'PRICE_LEVEL_MODERATE' => 2,
        'PRICE_LEVEL_EXPENSIVE' => 3,
        'PRICE_LEVEL_VERY_EXPENSIVE' => 4,
        _ => 2,
      };
}
