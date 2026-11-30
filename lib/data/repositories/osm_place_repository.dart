import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../../models/category_model.dart';
import '../../models/city_model.dart';
import '../../models/geo_point.dart';
import '../../models/place_model.dart';
import '../mock_database.dart';
import '../turkey_cities.dart';
import 'place_repository.dart';

/// Tek bir OSM etiket koşulu: `key` var mı / değeri `regex`'e uyuyor mu.
class OsmCond {
  final String key;
  final String? regex; // null: sadece etiketin varlığı yeter
  const OsmCond(this.key, [this.regex]);

  String toQl() => regex == null ? '["$key"]' : '["$key"~"$regex",i]';

  bool matches(Map<String, String> tags) {
    final v = tags[key];
    if (v == null) return false;
    return regex == null || RegExp(regex!, caseSensitive: false).hasMatch(v);
  }
}

/// Koşulların hepsinin (VE) sağlanması gereken filtre.
class OsmFilter {
  final List<OsmCond> conds;
  const OsmFilter(this.conds);
  bool matches(Map<String, String> tags) => conds.every((c) => c.matches(tags));
}

const _n = 'name';

/// Alt kategori -> OpenStreetMap filtreleri (VEYA). Etiketler OSM wiki'deki
/// standart etiketlerdir; tarz ayrımı için bilinen marka/ad kalıpları eklendi.
const Map<String, List<OsmFilter>> osmFilters = {
  // ---------------------------- Giyim ----------------------------
  'old_money': [
    OsmFilter([OsmCond('shop', r'^(clothes|boutique)$'), OsmCond(_n, 'vakko|beymen|massimo dutti|ralph lauren|polo|lacoste|brooks brothers|gant|hackett|tommy hilfiger|network|abdi ipekçi|silk and cashmere|ipekyol')]),
  ],
  'vintage': [
    OsmFilter([OsmCond('shop', r'^second_hand$')]),
    OsmFilter([OsmCond('shop', r'^(clothes|boutique)$'), OsmCond('second_hand', r'^(yes|only)$')]),
    OsmFilter([OsmCond('shop', r'^(clothes|boutique)$'), OsmCond(_n, 'vintage|retro|ikinci el|second')]),
  ],
  'streetwear': [
    OsmFilter([OsmCond('shop', r'^(clothes|shoes|sports)$'), OsmCond(_n, 'nike|adidas|puma|new balance|converse|vans|snipes|sneak|street|jd sports|skechers|reebok')]),
  ],
  'damatlik': [
    OsmFilter([OsmCond('shop', r'^tailor$')]),
    OsmFilter([OsmCond('shop', r'^clothes$'), OsmCond('clothes', 'suits|wedding')]),
    OsmFilter([OsmCond('shop', r'^clothes$'), OsmCond(_n, 'damat|kiğılı|kigili|altınyıldız|altinyildiz|ramsey|pierre cardin|süvari|suvari|sarar|tween|cacharel|kip|hatemoğlu|hatemoglu')]),
  ],
  'casual': [
    OsmFilter([OsmCond('shop', r'^clothes$'), OsmCond(_n, 'lc waikiki|koton|defacto|mavi|zara|h&m|bershka|pull|colin|mango|stradivarius|lufian|jack')]),
  ],
  'spor': [
    OsmFilter([OsmCond('shop', r'^(sports|outdoor)$')]),
  ],
  'luks': [
    OsmFilter([OsmCond('shop', r'^boutique$')]),
    OsmFilter([OsmCond('shop', r'^(clothes|boutique|bag|shoes)$'), OsmCond(_n, 'louis vuitton|gucci|prada|burberry|hugo boss|armani|michael kors|beymen|vakko|max mara|dior|chanel|hermes')]),
  ],
  // ---------------------------- Yemek ----------------------------
  'yoresel': [
    OsmFilter([OsmCond('amenity', r'^restaurant$'), OsmCond('cuisine', 'turkish|regional|local|ottoman|anatolian|kurdish|laz')]),
  ],
  'kebap': [
    OsmFilter([OsmCond('amenity', r'^(restaurant|fast_food)$'), OsmCond('cuisine', 'kebab|grill|steak|meat|doner|lahmacun')]),
    OsmFilter([OsmCond('amenity', r'^(restaurant|fast_food)$'), OsmCond(_n, 'kebap|kebab|ocakbaşı|ocakbasi|köfte|kofte|lahmacun|ciğer|ciger')]),
  ],
  'fastfood': [
    OsmFilter([OsmCond('amenity', r'^fast_food$'), OsmCond('cuisine', 'burger|chicken|pizza|sandwich')]),
    OsmFilter([OsmCond('amenity', r'^(fast_food|restaurant)$'), OsmCond(_n, 'burger')]),
  ],
  'finedining': [
    OsmFilter([OsmCond('amenity', r'^restaurant$'), OsmCond('cuisine', 'fine_dining|seafood|french|italian|japanese|sushi|international|mediterranean|steak_house')]),
  ],
  'esnaf': [
    OsmFilter([OsmCond('amenity', r'^restaurant$'), OsmCond(_n, 'lokanta|esnaf|ev yemek|sulu yemek')]),
    OsmFilter([OsmCond('amenity', r'^restaurant$'), OsmCond('cuisine', 'home_cooking|homestyle')]),
  ],
  // ------------------------- Tatlı & Kafe -------------------------
  'geleneksel': [
    OsmFilter([OsmCond('shop', r'^(confectionery|pastry)$'), OsmCond(_n, 'baklava|künefe|kunefe|tatlı|tatli|muhallebi|güllüoğlu|gulluoglu|hafız|hafiz')]),
    OsmFilter([OsmCond('amenity', r'^(cafe|restaurant)$'), OsmCond('cuisine', 'dessert|baklava|kunefe|turkish_delight')]),
    OsmFilter([OsmCond('amenity', r'^(cafe|restaurant)$'), OsmCond(_n, 'baklava|künefe|kunefe|tatlıcı|tatlici|muhallebi')]),
  ],
  'kahve3': [
    OsmFilter([OsmCond('amenity', r'^cafe$'), OsmCond('cuisine', 'coffee_shop|coffee')]),
    OsmFilter([OsmCond('amenity', r'^cafe$'), OsmCond(_n, 'coffee|kahve|roast|espresso|brew|barista')]),
  ],
  'pastane': [
    OsmFilter([OsmCond('shop', r'^(pastry|bakery)$'), OsmCond(_n, 'pasta|patisserie|pastane|cheesecake|cake|fırın|firin')]),
    OsmFilter([OsmCond('shop', r'^pastry$')]),
  ],
  'manzara': [
    OsmFilter([OsmCond('amenity', r'^(cafe|restaurant)$'), OsmCond(_n, 'teras|terrace|seyir|manzara|view|tepe|panorama')]),
  ],
  // ------------------------ Oyun & Eğlence ------------------------
  'kutuoyunu': [
    OsmFilter([OsmCond('amenity', r'^cafe$'), OsmCond(_n, 'oyun|board|kutu|game|zar')]),
    OsmFilter([OsmCond('shop', r'^games$')]),
  ],
  'ps5': [
    OsmFilter([OsmCond('leisure', r'^(amusement_arcade|adult_gaming_centre)$')]),
    OsmFilter([OsmCond(_n, 'playstation|ps5|ps4|e-?spor|esport|gaming|internet cafe|internet kafe')]),
  ],
  'bowling': [
    OsmFilter([OsmCond('leisure', r'^bowling_alley$')]),
    OsmFilter([OsmCond('sport', 'billiards|10pin|9pin|bowling')]),
    OsmFilter([OsmCond(_n, 'bilardo|bowling|billiard')]),
  ],
  'kacis': [
    OsmFilter([OsmCond('leisure', r'^escape_game$')]),
    OsmFilter([OsmCond(_n, 'kaçış|kacis|escape')]),
  ],
  // ---------------------- Alkol & Gece Hayatı ----------------------
  'pub': [
    OsmFilter([OsmCond('amenity', r'^(pub|biergarten)$')]),
  ],
  'kokteyl': [
    OsmFilter([OsmCond('amenity', r'^bar$')]),
  ],
  'meyhane': [
    OsmFilter([OsmCond('amenity', r'^(restaurant|bar|pub)$'), OsmCond(_n, 'meyhane|meze|rakı|raki')]),
    OsmFilter([OsmCond('amenity', r'^restaurant$'), OsmCond('cuisine', 'meyhane|meze')]),
  ],
  'canli': [
    OsmFilter([OsmCond('amenity', r'^nightclub$')]),
    OsmFilter([OsmCond('amenity', r'^(bar|pub|restaurant|cafe)$'), OsmCond('live_music', r'^yes$')]),
  ],
  // ----------------------- Otel & Konaklama -----------------------
  'butik': [
    OsmFilter([OsmCond('tourism', r'^guest_house$')]),
    OsmFilter([OsmCond('tourism', r'^hotel$'), OsmCond(_n, 'butik|boutique|konak|konağı|konagi|han')]),
  ],
  'is': [
    OsmFilter([OsmCond('tourism', r'^hotel$')]),
  ],
  'luks_spa': [
    OsmFilter([OsmCond('tourism', r'^hotel$'), OsmCond('stars', r'^[45]')]),
    OsmFilter([OsmCond('tourism', r'^hotel$'), OsmCond(_n, 'spa|resort|hilton|sheraton|marriott|swiss|radisson|hyatt|ritz|four seasons|kempinski|wyndham|divan|rixos|dedeman|anemon')]),
  ],
  'butce': [
    OsmFilter([OsmCond('tourism', r'^(hostel|motel)$')]),
    OsmFilter([OsmCond('tourism', r'^guest_house$')]),
  ],
};

/// OpenStreetMap (Overpass API) üzerinden gerçek mekanlar.
/// Anahtarsız ve ücretsizdir; puan, yorum ve fiyat bilgisi içermez.
class OsmPlaceRepository implements PlaceRepository {
  OsmPlaceRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final _cache = <String, List<PlaceModel>>{};

  // Ana sunucu yoğunken sık sık 429/502 veriyor; hızlı ve CORS'a açık
  // yansı önce denenir.
  static const _endpoints = [
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  /// İl merkezinin etrafında aranacak kutunun yarı yüksekliği (derece,
  /// ≈ 11 km). Kutu (bbox) sorgusu çembere göre çok daha hızlı.
  static const halfSpanDeg = 0.1;
  static const _maxPerCategory = 30;

  @override
  Future<List<CityModel>> getCities() async => TurkeyCities.all;

  @override
  Future<List<CategoryModel>> getCategories() async => MockDatabase.categories;

  @override
  Future<List<PlaceModel>> searchPlaces({
    required CityModel city,
    required List<CategorySelection> selections,
  }) async {
    final key = '${city.id}|${selections.map((s) => '${s.categoryId}:${(s.subCategoryIds.toList()..sort()).join(',')}').join(';')}';
    final cached = _cache[key];
    if (cached != null) return cached;

    // Şehrin tüm mekanları bir kez alınır; tarz ayrımı cihazda yapılır.
    final json = await _cityData(city);
    final result = parse(json, city, selections);
    _cache[key] = result;
    return result;
  }

  /// Şehrin verisini arka planda hazırlamaya başlar (ör. "Şehre Giriş Yap"
  /// basılınca); kullanıcı sonuç ekranına geldiğinde veri hazır olur.
  void prefetch(CityModel city) {
    _cityData(city).ignore();
  }

  final _cityFutures = <String, Future<Map<String, dynamic>>>{};

  /// Aynı şehir için eşzamanlı istekler tek bir isteği paylaşır.
  /// Önce uygulamaya gömülü veri (assets/osm), yoksa canlı sorgu.
  Future<Map<String, dynamic>> _cityData(CityModel city) {
    return _cityFutures.putIfAbsent(city.id, () async {
      try {
        final bundled = await _loadAsset('assets/osm/${city.id}.json');
        if (bundled != null) {
          return jsonDecode(bundled) as Map<String, dynamic>;
        }
        return await _post(buildCityQuery(city.center));
      } catch (e) {
        // Hata kalıcı olarak önbelleğe girmesin; sonraki deneme yeniden sorsun.
        _cityFutures.remove(city.id);
        rethrow;
      }
    });
  }

  static Future<String?> _loadAsset(String path) async {
    try {
      return await rootBundle.loadString(path);
    } catch (_) {
      return null;
    }
  }

  /// Seçilen kategoriler için kullanılacak alt kategori listesi
  /// (alt tarz seçilmediyse kategorinin hepsi).
  static List<String> _subsOf(CategorySelection s) => s.subCategoryIds.isEmpty
      ? MockDatabase.categoryById(s.categoryId)
          .subCategories
          .map((e) => e.id)
          .toList()
      : s.subCategoryIds.toList();

  /// Şehirdeki ilgili tüm mekan türlerini çeken hafif sorgu: ad üzerinde
  /// arama yok, sadece temel etiketler. Tarz ayrımı [parse] içinde yapılır.
  /// (tool/fetch_osm_snapshot.dart ile aynı sorgu.)
  static String buildCityQuery(GeoPoint c) {
    const d = halfSpanDeg;
    final bbox =
        '[bbox:${c.lat - d},${c.lng - d * 1.3},${c.lat + d},${c.lng + d * 1.3}]';
    return '[out:json][timeout:90]$bbox;('
        'nwr["name"]["amenity"~"^(restaurant|fast_food|cafe|bar|pub|biergarten|nightclub)\$"];'
        'nwr["name"]["shop"~"^(clothes|boutique|shoes|sports|outdoor|second_hand|tailor|pastry|bakery|confectionery|games|bag)\$"];'
        'nwr["name"]["tourism"~"^(hotel|hostel|motel|guest_house)\$"];'
        'nwr["name"]["leisure"~"^(bowling_alley|amusement_arcade|adult_gaming_centre|escape_game)\$"];'
        'nwr["name"]["sport"~"billiards|bowling"];'
        ');out center tags;';
  }

  Future<Map<String, dynamic>> _post(String query) async {
    Object? lastError;
    for (final url in _endpoints) {
      try {
        final res = await _client
            .post(Uri.parse(url),
                headers: kIsWeb
                    ? null
                    // Tarayıcı kendi kimliğini gönderir; mobilde biz ekleriz.
                    : const {'User-Agent': 'SehirRehberi/1.0 (Flutter app)'},
                body: {'data': query})
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 200) {
          return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        }
        lastError = 'HTTP ${res.statusCode}';
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('OpenStreetMap verisi alınamadı ($lastError). '
        'İnternet bağlantını kontrol edip tekrar dene.');
  }

  /// Overpass yanıtını, seçimlere göre kategori/tarz atanmış mekanlara çevirir.
  static List<PlaceModel> parse(Map<String, dynamic> json, CityModel city,
      List<CategorySelection> selections) {
    final elements = (json['elements'] as List<dynamic>? ?? const []);
    final perCategory = <String, List<PlaceModel>>{};

    for (final raw in elements) {
      final e = raw as Map<String, dynamic>;
      final tags = {
        for (final t in (e['tags'] as Map<String, dynamic>? ?? const {}).entries)
          t.key: t.value.toString()
      };
      final name = tags['name'];
      if (name == null || name.trim().isEmpty) continue;
      final loc = _location(e);
      if (loc == null) continue;

      for (final sel in selections) {
        final matched = [
          for (final sub in _subsOf(sel))
            if ((osmFilters[sub] ?? const <OsmFilter>[])
                .any((f) => f.matches(tags)))
              sub
        ];
        if (matched.isEmpty) continue;
        perCategory.putIfAbsent(sel.categoryId, () => []).add(PlaceModel(
              id: 'osm_${e['type']}_${e['id']}_${sel.categoryId}',
              cityId: city.id,
              name: name.trim(),
              categoryId: sel.categoryId,
              subCategoryIds: matched,
              whyHere: _whyHere(tags),
              address: _address(tags, city),
              location: loc,
              infoScore: infoScore(tags),
              openingHours: tags['opening_hours'],
              source: PlaceSource.openStreetMap,
            ));
      }
    }

    // Aynı adlı şubeler (ör. zincir mağazalar) tekrar etmesin; her
    // kategoriden en bilgi-zengin [_maxPerCategory] mekan alınsın.
    final result = <PlaceModel>[];
    for (final list in perCategory.values) {
      list.sort((a, b) => b.infoScore.compareTo(a.infoScore));
      final seen = <String>{};
      for (final p in list) {
        if (seen.add(p.name.toLowerCase()) && seen.length <= _maxPerCategory) {
          result.add(p);
        }
      }
    }
    return result;
  }

  static GeoPoint? _location(Map<String, dynamic> e) {
    final lat = (e['lat'] ?? (e['center'] as Map?)?['lat']) as num?;
    final lon = (e['lon'] ?? (e['center'] as Map?)?['lon']) as num?;
    if (lat == null || lon == null) return null;
    return GeoPoint(lat.toDouble(), lon.toDouble());
  }

  /// OSM kaydının ne kadar dolu olduğu (0-100). Puan olmadığı için
  /// sıralamada "bilinirlik" yerine kullanılır.
  static int infoScore(Map<String, String> t) {
    var s = 30;
    if (t.containsKey('website') || t.containsKey('contact:website')) s += 12;
    if (t.containsKey('phone') || t.containsKey('contact:phone')) s += 8;
    if (t.containsKey('opening_hours')) s += 10;
    if (t.containsKey('wikidata') || t.containsKey('wikipedia')) s += 15;
    if (t.containsKey('brand')) s += 8;
    if (t.containsKey('contact:instagram') ||
        t.containsKey('contact:facebook')) {
      s += 7;
    }
    if (t.containsKey('addr:street')) s += 5;
    if (t.containsKey('cuisine') || t.containsKey('stars')) s += 5;
    return s.clamp(0, 100);
  }

  static String _address(Map<String, String> t, CityModel city) {
    final street = [t['addr:street'], t['addr:housenumber']]
        .whereType<String>()
        .join(' ');
    final area = t['addr:neighbourhood'] ??
        t['addr:suburb'] ??
        t['addr:district'] ??
        t['addr:city'];
    final parts = [street, area].where((s) => s != null && s.isNotEmpty);
    return parts.isEmpty ? city.name : parts.join(', ');
  }

  static const _cuisineTr = {
    'turkish': 'Türk mutfağı', 'regional': 'yöresel', 'kebab': 'kebap',
    'burger': 'burger', 'pizza': 'pizza', 'coffee_shop': 'kahve',
    'seafood': 'deniz ürünleri', 'italian': 'İtalyan', 'japanese': 'Japon',
    'sushi': 'suşi', 'steak_house': 'et', 'dessert': 'tatlı',
    'chicken': 'tavuk', 'international': 'dünya mutfağı',
  };

  static String _whyHere(Map<String, String> t) {
    final bits = <String>[];
    final cuisine = t['cuisine'];
    if (cuisine != null) {
      final tr = cuisine
          .split(';')
          .map((c) => _cuisineTr[c.trim()] ?? c.trim().replaceAll('_', ' '))
          .take(3)
          .join(', ');
      bits.add('Mutfak: $tr');
    }
    if (t['stars'] != null) bits.add('${t['stars']} yıldızlı');
    if (t['brand'] != null) bits.add('Marka: ${t['brand']}');
    if (t['second_hand'] != null || t['shop'] == 'second_hand') {
      bits.add('İkinci el / vintage');
    }
    if (t['live_music'] == 'yes') bits.add('Canlı müzik');
    if (t['outdoor_seating'] == 'yes') bits.add('Açık oturma alanı');
    if (t['website'] != null || t['contact:website'] != null) {
      bits.add('Web sitesi var');
    }
    return bits.isEmpty
        ? 'OpenStreetMap topluluğunun haritaya eklediği bir mekan.'
        : '${bits.join(' • ')}.';
  }
}
