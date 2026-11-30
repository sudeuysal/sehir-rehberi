import '../models/city_model.dart';
import '../models/geo_point.dart';
import 'mock_database.dart';

/// Türkiye'nin 81 ili: plaka kodu, il merkezinin yaklaşık koordinatı, bölgesi
/// ve fotoğraf için Vikipedi sayfa adı.
///
/// Elle hazırlanmış zengin kayıtlar (fotoğraf, semtler) [MockDatabase.cities]
/// içinde durur ve buradaki kaydın yerine geçer.
class TurkeyCities {
  TurkeyCities._();

  // (plaka, ad, enlem, boylam, bölge, vikipedi sayfası)
  static const _raw = <(String, String, double, double, String, String?)>[
    ('01', 'Adana', 37.00, 35.32, 'Akdeniz', null),
    ('02', 'Adıyaman', 37.76, 38.28, 'Güneydoğu Anadolu', null),
    ('03', 'Afyonkarahisar', 38.76, 30.54, 'Ege', null),
    ('04', 'Ağrı', 39.72, 43.05, 'Doğu Anadolu', null),
    ('05', 'Amasya', 40.65, 35.83, 'Karadeniz', null),
    ('06', 'Ankara', 39.93, 32.86, 'İç Anadolu', null),
    ('07', 'Antalya', 36.89, 30.71, 'Akdeniz', null),
    ('08', 'Artvin', 41.18, 41.82, 'Karadeniz', null),
    ('09', 'Aydın', 37.84, 27.84, 'Ege', null),
    ('10', 'Balıkesir', 39.65, 27.88, 'Marmara', null),
    ('11', 'Bilecik', 40.14, 29.98, 'Marmara', null),
    ('12', 'Bingöl', 38.88, 40.50, 'Doğu Anadolu', null),
    ('13', 'Bitlis', 38.40, 42.11, 'Doğu Anadolu', null),
    ('14', 'Bolu', 40.74, 31.61, 'Karadeniz', null),
    ('15', 'Burdur', 37.72, 30.29, 'Akdeniz', null),
    ('16', 'Bursa', 40.19, 29.06, 'Marmara', null),
    ('17', 'Çanakkale', 40.15, 26.41, 'Marmara', null),
    ('18', 'Çankırı', 40.60, 33.62, 'İç Anadolu', null),
    ('19', 'Çorum', 40.55, 34.95, 'Karadeniz', null),
    ('20', 'Denizli', 37.78, 29.09, 'Ege', null),
    ('21', 'Diyarbakır', 37.91, 40.24, 'Güneydoğu Anadolu', null),
    ('22', 'Edirne', 41.68, 26.56, 'Marmara', null),
    ('23', 'Elazığ', 38.68, 39.22, 'Doğu Anadolu', null),
    ('24', 'Erzincan', 39.75, 39.49, 'Doğu Anadolu', null),
    ('25', 'Erzurum', 39.90, 41.27, 'Doğu Anadolu', null),
    ('26', 'Eskişehir', 39.78, 30.52, 'İç Anadolu', null),
    ('27', 'Gaziantep', 37.07, 37.38, 'Güneydoğu Anadolu', null),
    ('28', 'Giresun', 40.91, 38.39, 'Karadeniz', null),
    ('29', 'Gümüşhane', 40.46, 39.48, 'Karadeniz', null),
    ('30', 'Hakkâri', 37.58, 43.74, 'Doğu Anadolu', null),
    ('31', 'Hatay', 36.20, 36.16, 'Akdeniz', 'Antakya'),
    ('32', 'Isparta', 37.76, 30.55, 'Akdeniz', null),
    ('33', 'Mersin', 36.81, 34.64, 'Akdeniz', null),
    ('34', 'İstanbul', 41.04, 28.99, 'Marmara', null),
    ('35', 'İzmir', 38.42, 27.13, 'Ege', null),
    ('36', 'Kars', 40.60, 43.10, 'Doğu Anadolu', null),
    ('37', 'Kastamonu', 41.38, 33.78, 'Karadeniz', null),
    ('38', 'Kayseri', 38.73, 35.48, 'İç Anadolu', null),
    ('39', 'Kırklareli', 41.74, 27.22, 'Marmara', null),
    ('40', 'Kırşehir', 39.15, 34.17, 'İç Anadolu', null),
    ('41', 'Kocaeli', 40.77, 29.92, 'Marmara', 'İzmit'),
    ('42', 'Konya', 37.87, 32.48, 'İç Anadolu', null),
    ('43', 'Kütahya', 39.42, 29.98, 'Ege', null),
    ('44', 'Malatya', 38.35, 38.31, 'Doğu Anadolu', null),
    ('45', 'Manisa', 38.61, 27.43, 'Ege', null),
    ('46', 'Kahramanmaraş', 37.58, 36.94, 'Akdeniz', null),
    ('47', 'Mardin', 37.31, 40.74, 'Güneydoğu Anadolu', null),
    ('48', 'Muğla', 37.22, 28.36, 'Ege', null),
    ('49', 'Muş', 38.74, 41.49, 'Doğu Anadolu', null),
    ('50', 'Nevşehir', 38.62, 34.71, 'İç Anadolu', null),
    ('51', 'Niğde', 37.97, 34.68, 'İç Anadolu', null),
    ('52', 'Ordu', 40.98, 37.88, 'Karadeniz', null),
    ('53', 'Rize', 41.02, 40.52, 'Karadeniz', null),
    ('54', 'Sakarya', 40.78, 30.40, 'Marmara', 'Adapazarı'),
    ('55', 'Samsun', 41.29, 36.33, 'Karadeniz', null),
    ('56', 'Siirt', 37.93, 41.94, 'Güneydoğu Anadolu', null),
    ('57', 'Sinop', 42.03, 35.15, 'Karadeniz', null),
    ('58', 'Sivas', 39.75, 37.02, 'İç Anadolu', null),
    ('59', 'Tekirdağ', 40.98, 27.51, 'Marmara', null),
    ('60', 'Tokat', 40.31, 36.55, 'Karadeniz', null),
    ('61', 'Trabzon', 41.00, 39.72, 'Karadeniz', null),
    ('62', 'Tunceli', 39.11, 39.55, 'Doğu Anadolu', null),
    ('63', 'Şanlıurfa', 37.16, 38.80, 'Güneydoğu Anadolu', null),
    ('64', 'Uşak', 38.68, 29.41, 'Ege', null),
    ('65', 'Van', 38.50, 43.38, 'Doğu Anadolu', null),
    ('66', 'Yozgat', 39.82, 34.81, 'İç Anadolu', null),
    ('67', 'Zonguldak', 41.45, 31.79, 'Karadeniz', null),
    ('68', 'Aksaray', 38.37, 34.03, 'İç Anadolu', null),
    ('69', 'Bayburt', 40.26, 40.23, 'Karadeniz', null),
    ('70', 'Karaman', 37.18, 33.22, 'İç Anadolu', null),
    ('71', 'Kırıkkale', 39.85, 33.51, 'İç Anadolu', null),
    ('72', 'Batman', 37.89, 41.13, 'Güneydoğu Anadolu', null),
    ('73', 'Şırnak', 37.52, 42.46, 'Güneydoğu Anadolu', null),
    ('74', 'Bartın', 41.63, 32.34, 'Karadeniz', null),
    ('75', 'Ardahan', 41.11, 42.70, 'Doğu Anadolu', null),
    ('76', 'Iğdır', 39.92, 44.04, 'Doğu Anadolu', null),
    ('77', 'Yalova', 40.66, 29.27, 'Marmara', null),
    ('78', 'Karabük', 41.20, 32.62, 'Karadeniz', null),
    ('79', 'Kilis', 36.72, 37.12, 'Güneydoğu Anadolu', null),
    ('80', 'Osmaniye', 37.07, 36.25, 'Akdeniz', null),
    ('81', 'Düzce', 40.84, 31.16, 'Karadeniz', null),
  ];

  /// Türkçe karakterleri ASCII'ye indirip id üretir: "Şanlıurfa" -> "sanliurfa".
  static String idOf(String name) {
    const map = {
      'ç': 'c', 'ğ': 'g', 'ı': 'i', 'i̇': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u',
      'â': 'a', 'Ç': 'c', 'Ğ': 'g', 'İ': 'i', 'Ö': 'o', 'Ş': 's', 'Ü': 'u',
    };
    final b = StringBuffer();
    for (final ch in name.split('')) {
      b.write(map[ch] ?? ch.toLowerCase());
    }
    return b.toString();
  }

  /// 81 il, plaka sırasıyla. Elle hazırlanmış kayıtlar tercih edilir.
  static final List<CityModel> all = () {
    final curated = {for (final c in MockDatabase.cities) c.id: c};
    return [
      for (final (plate, name, lat, lng, region, wiki) in _raw)
        curated[idOf(name)] ??
            CityModel(
              id: idOf(name),
              name: name,
              plateCode: plate,
              wikiTitle: wiki ?? name,
              tagline: '$region Bölgesi',
              center: GeoPoint(lat, lng),
              referencePoints: [
                ReferencePoint(
                  id: '${idOf(name)}_merkez',
                  name: 'Şehir Merkezi',
                  description: '$name il merkezi',
                  location: GeoPoint(lat, lng),
                ),
              ],
            ),
    ];
  }();
}
