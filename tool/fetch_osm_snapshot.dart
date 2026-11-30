// 81 ilin OpenStreetMap mekanlarını indirip assets/osm/<şehir>.json olarak
// kaydeder. Uygulama bu dosyaları kullanınca mekanlar anında açılır.
//
// Kullanım:  dart run tool/fetch_osm_snapshot.dart            (eksikleri indir)
//            dart run tool/fetch_osm_snapshot.dart --force    (hepsini yenile)
//            dart run tool/fetch_osm_snapshot.dart adana van  (sadece bunlar)
import 'dart:convert';
import 'dart:io';

/// lib/data/turkey_cities.dart ile aynı liste: (id, enlem, boylam).
const cities = <(String, double, double)>[
  ('adana', 36.9862, 35.3253), ('adiyaman', 37.76, 38.28),
  ('afyonkarahisar', 38.76, 30.54), ('agri', 39.72, 43.05),
  ('amasya', 40.65, 35.83), ('ankara', 39.9208, 32.8541),
  ('antalya', 36.89, 30.71), ('artvin', 41.18, 41.82), ('aydin', 37.84, 27.84),
  ('balikesir', 39.65, 27.88), ('bilecik', 40.14, 29.98),
  ('bingol', 38.88, 40.50), ('bitlis', 38.40, 42.11), ('bolu', 40.74, 31.61),
  ('burdur', 37.72, 30.29), ('bursa', 40.19, 29.06),
  ('canakkale', 40.15, 26.41), ('cankiri', 40.60, 33.62),
  ('corum', 40.55, 34.95), ('denizli', 37.78, 29.09),
  ('diyarbakir', 37.91, 40.24), ('edirne', 41.68, 26.56),
  ('elazig', 38.68, 39.22), ('erzincan', 39.75, 39.49),
  ('erzurum', 39.90, 41.27), ('eskisehir', 39.78, 30.52),
  ('gaziantep', 37.07, 37.38), ('giresun', 40.91, 38.39),
  ('gumushane', 40.46, 39.48), ('hakkari', 37.58, 43.74),
  ('hatay', 36.20, 36.16), ('isparta', 37.76, 30.55), ('mersin', 36.81, 34.64),
  ('istanbul', 41.0370, 28.9850), ('izmir', 38.4189, 27.1287),
  ('kars', 40.60, 43.10), ('kastamonu', 41.38, 33.78),
  ('kayseri', 38.73, 35.48), ('kirklareli', 41.74, 27.22),
  ('kirsehir', 39.15, 34.17), ('kocaeli', 40.77, 29.92),
  ('konya', 37.87, 32.48), ('kutahya', 39.42, 29.98),
  ('malatya', 38.35, 38.31), ('manisa', 38.61, 27.43),
  ('kahramanmaras', 37.58, 36.94), ('mardin', 37.31, 40.74),
  ('mugla', 37.22, 28.36), ('mus', 38.74, 41.49), ('nevsehir', 38.62, 34.71),
  ('nigde', 37.97, 34.68), ('ordu', 40.98, 37.88), ('rize', 41.02, 40.52),
  ('sakarya', 40.78, 30.40), ('samsun', 41.29, 36.33), ('siirt', 37.93, 41.94),
  ('sinop', 42.03, 35.15), ('sivas', 39.75, 37.02), ('tekirdag', 40.98, 27.51),
  ('tokat', 40.31, 36.55), ('trabzon', 41.00, 39.72),
  ('tunceli', 39.11, 39.55), ('sanliurfa', 37.16, 38.80),
  ('usak', 38.68, 29.41), ('van', 38.50, 43.38), ('yozgat', 39.82, 34.81),
  ('zonguldak', 41.45, 31.79), ('aksaray', 38.37, 34.03),
  ('bayburt', 40.26, 40.23), ('karaman', 37.18, 33.22),
  ('kirikkale', 39.85, 33.51), ('batman', 37.89, 41.13),
  ('sirnak', 37.52, 42.46), ('bartin', 41.63, 32.34),
  ('ardahan', 41.11, 42.70), ('igdir', 39.92, 44.04),
  ('yalova', 40.66, 29.27), ('karabuk', 41.20, 32.62),
  ('kilis', 36.72, 37.12), ('osmaniye', 37.07, 36.25),
  ('duzce', 40.8438, 31.1565),
];

const endpoints = [
  'https://overpass-api.de/api/interpreter',
  'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
];

/// Uygulamanın filtrelerinin ihtiyaç duyduğu etiketler (gerisi atılır).
const keepTags = {
  'name', 'amenity', 'shop', 'tourism', 'leisure', 'sport', 'cuisine',
  'brand', 'website', 'contact:website', 'phone', 'contact:phone',
  'opening_hours', 'wikidata', 'wikipedia', 'contact:instagram',
  'contact:facebook', 'addr:street', 'addr:housenumber', 'addr:neighbourhood',
  'addr:suburb', 'addr:district', 'addr:city', 'stars', 'second_hand',
  'clothes', 'live_music', 'outdoor_seating',
};

String query(double lat, double lng) {
  const d = 0.1;
  final bbox = '[bbox:${lat - d},${lng - d * 1.3},${lat + d},${lng + d * 1.3}]';
  return '[out:json][timeout:90]$bbox;('
      'nwr["name"]["amenity"~"^(restaurant|fast_food|cafe|bar|pub|biergarten|nightclub)\$"];'
      'nwr["name"]["shop"~"^(clothes|boutique|shoes|sports|outdoor|second_hand|tailor|pastry|bakery|confectionery|games|bag)\$"];'
      'nwr["name"]["tourism"~"^(hotel|hostel|motel|guest_house)\$"];'
      'nwr["name"]["leisure"~"^(bowling_alley|amusement_arcade|adult_gaming_centre|escape_game)\$"];'
      'nwr["name"]["sport"~"billiards|bowling"];'
      ');out center tags;';
}

Future<String?> fetch(HttpClient client, String q) async {
  for (var attempt = 0; attempt < 2; attempt++) {
    for (final url in endpoints) {
      try {
        final req = await client.postUrl(Uri.parse(url));
        req.headers.set('User-Agent', 'SehirRehberi/1.0 (Flutter app snapshot)');
        req.headers.contentType =
            ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
        req.write('data=${Uri.encodeQueryComponent(q)}');
        // Cevabın tamamı için üst sınır: sunucu yarıda susarsa takılmasın.
        final res = await req.close().timeout(const Duration(seconds: 120));
        final body = await res
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 120));
        if (res.statusCode == 200 && body.trimLeft().startsWith('{')) return body;
        stdout.write(' [$url ${res.statusCode}]');
      } catch (e) {
        stdout.write(' [$url hata]');
      }
    }
    await Future<void>.delayed(Duration(seconds: 10 * (attempt + 1)));
  }
  return null;
}

Future<void> main(List<String> args) async {
  final force = args.contains('--force');
  final only = args.where((a) => !a.startsWith('--')).toSet();
  final outDir = Directory('assets/osm')..createSync(recursive: true);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  var ok = 0, fail = <String>[];

  for (final (id, lat, lng) in cities) {
    if (only.isNotEmpty && !only.contains(id)) continue;
    final file = File('${outDir.path}/$id.json');
    if (!force && file.existsSync()) {
      ok++;
      continue;
    }
    final sw = Stopwatch()..start();
    stdout.write('$id ...');
    final body = await fetch(client, query(lat, lng));
    if (body == null) {
      fail.add(id);
      stdout.writeln(' BAŞARISIZ');
      continue;
    }
    final data = jsonDecode(body) as Map<String, dynamic>;
    final elements = <Map<String, dynamic>>[];
    for (final e in (data['elements'] as List<dynamic>)) {
      final m = e as Map<String, dynamic>;
      final tags = (m['tags'] as Map<String, dynamic>? ?? const {});
      final lat = m['lat'] ?? (m['center'] as Map?)?['lat'];
      final lon = m['lon'] ?? (m['center'] as Map?)?['lon'];
      if (lat == null || lon == null || tags['name'] == null) continue;
      elements.add({
        'type': m['type'],
        'id': m['id'],
        'lat': lat,
        'lon': lon,
        'tags': {
          for (final t in tags.entries)
            if (keepTags.contains(t.key)) t.key: t.value
        },
      });
    }
    file.writeAsStringSync(jsonEncode({
      'fetchedAt': DateTime.now().toUtc().toIso8601String(),
      'elements': elements,
    }));
    ok++;
    stdout.writeln(' ${elements.length} mekan (${sw.elapsed.inSeconds} sn)');
    // Ücretsiz sunucuyu yormamak için kısa ara.
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  client.close();
  stdout.writeln('\nTamam: $ok şehir. Başarısız: ${fail.isEmpty ? '-' : fail.join(', ')}');
}
