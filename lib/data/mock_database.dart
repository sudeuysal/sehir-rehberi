import 'package:flutter/material.dart';

import '../models/category_model.dart';
import '../models/city_model.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';

/// Wikimedia Commons üzerindeki gerçek fotoğrafların doğrudan küçük resim
/// (thumbnail) adresleri. upload.wikimedia.org CORS başlığı döndürdüğü için
/// Flutter Web dahil tüm platformlarda yüklenir.
String _commons(String hashPath, String encodedName) =>
    'https://upload.wikimedia.org/wikipedia/commons/thumb/'
    '$hashPath/$encodedName/1280px-$encodedName';

/// Uygulamanın tamamen çevrimdışı test edilebilmesi için zengin mock veri.
/// Mekan isimleri ve koordinatlar gerçek şehir dokusuna göre hazırlanmıştır;
/// puan / yorum sayıları örnek amaçlıdır.
class MockDatabase {
  MockDatabase._();

  // ---------------------------------------------------------------------------
  // KATEGORİLER
  // ---------------------------------------------------------------------------
  static const List<CategoryModel> categories = [
    CategoryModel(
      id: 'giyim',
      name: 'Giyim Alışverişi',
      icon: Icons.checkroom_rounded,
      dayOrder: 1,
      stayMinutes: 60,
      subCategories: [
        SubCategoryModel(id: 'old_money', categoryId: 'giyim', name: 'Old Money'),
        SubCategoryModel(id: 'vintage', categoryId: 'giyim', name: 'Vintage / Retro'),
        SubCategoryModel(id: 'streetwear', categoryId: 'giyim', name: 'Yeni Stil / Streetwear'),
        SubCategoryModel(id: 'damatlik', categoryId: 'giyim', name: 'Damatlık & Klasik'),
        SubCategoryModel(id: 'casual', categoryId: 'giyim', name: 'Günlük / Casual'),
        SubCategoryModel(id: 'spor', categoryId: 'giyim', name: 'Spor & Outdoor'),
        SubCategoryModel(id: 'luks', categoryId: 'giyim', name: 'Lüks & Tasarım'),
      ],
    ),
    CategoryModel(
      id: 'yemek',
      name: 'Yemek',
      icon: Icons.restaurant_rounded,
      dayOrder: 2,
      stayMinutes: 75,
      subCategories: [
        SubCategoryModel(id: 'yoresel', categoryId: 'yemek', name: 'Yöresel Lezzetler'),
        SubCategoryModel(id: 'kebap', categoryId: 'yemek', name: 'Kebap / Et'),
        SubCategoryModel(id: 'fastfood', categoryId: 'yemek', name: 'Fast Food / Burger'),
        SubCategoryModel(id: 'finedining', categoryId: 'yemek', name: 'Fine Dining'),
        SubCategoryModel(id: 'esnaf', categoryId: 'yemek', name: 'Esnaf Lokantası'),
      ],
    ),
    CategoryModel(
      id: 'tatli',
      name: 'Tatlı & Kafe',
      icon: Icons.local_cafe_rounded,
      dayOrder: 3,
      stayMinutes: 45,
      subCategories: [
        SubCategoryModel(id: 'geleneksel', categoryId: 'tatli', name: 'Geleneksel Tatlı'),
        SubCategoryModel(id: 'kahve3', categoryId: 'tatli', name: '3. Nesil Kahve'),
        SubCategoryModel(id: 'pastane', categoryId: 'tatli', name: 'Pastane / Cheesecake'),
        SubCategoryModel(id: 'manzara', categoryId: 'tatli', name: 'Manzara Kafe'),
      ],
    ),
    CategoryModel(
      id: 'oyun',
      name: 'Oyun & Eğlence',
      icon: Icons.sports_esports_rounded,
      dayOrder: 4,
      stayMinutes: 90,
      subCategories: [
        SubCategoryModel(id: 'kutuoyunu', categoryId: 'oyun', name: 'Kutu Oyunu Kafe'),
        SubCategoryModel(id: 'ps5', categoryId: 'oyun', name: 'PS5 / E-Spor'),
        SubCategoryModel(id: 'bowling', categoryId: 'oyun', name: 'Bowling & Bilardo'),
        SubCategoryModel(id: 'kacis', categoryId: 'oyun', name: 'Kaçış Evi'),
      ],
    ),
    CategoryModel(
      id: 'gece',
      name: 'Alkol & Gece Hayatı',
      icon: Icons.nightlife_rounded,
      dayOrder: 5,
      stayMinutes: 120,
      subCategories: [
        SubCategoryModel(id: 'pub', categoryId: 'gece', name: 'Pub & Craft Bira'),
        SubCategoryModel(id: 'kokteyl', categoryId: 'gece', name: 'Kokteyl Bar'),
        SubCategoryModel(id: 'meyhane', categoryId: 'gece', name: 'Meyhane'),
        SubCategoryModel(id: 'canli', categoryId: 'gece', name: 'Canlı Müzik'),
      ],
    ),
    CategoryModel(
      id: 'otel',
      name: 'Otel & Konaklama',
      icon: Icons.hotel_rounded,
      dayOrder: 6,
      stayMinutes: 0,
      subCategories: [
        SubCategoryModel(id: 'butik', categoryId: 'otel', name: 'Butik Otel'),
        SubCategoryModel(id: 'is', categoryId: 'otel', name: 'Şehir Merkezi İş Oteli'),
        SubCategoryModel(id: 'luks_spa', categoryId: 'otel', name: 'Lüks / Spa Otel'),
        SubCategoryModel(id: 'butce', categoryId: 'otel', name: 'Bütçe Dostu'),
      ],
    ),
  ];

  static CategoryModel categoryById(String id) =>
      categories.firstWhere((c) => c.id == id);

  static SubCategoryModel? subCategoryById(String id) {
    for (final c in categories) {
      for (final s in c.subCategories) {
        if (s.id == id) return s;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // ŞEHİRLER
  // ---------------------------------------------------------------------------
  static final List<CityModel> cities = [
    CityModel(
      id: 'adana',
      name: 'Adana',
      plateCode: '01',
      imageUrl: _commons('c/c2', 'Stone_Bridge_%28Adana%29.jpg'),
      tagline: 'Taşköprü, Seyhan ve efsane kebap',
      center: const GeoPoint(36.9862, 35.3253),
      referencePoints: const [
        ReferencePoint(id: 'adana_merkez', name: 'Şehir Merkezi', description: 'Taşköprü / Seyhan', location: GeoPoint(36.9862, 35.3253)),
        ReferencePoint(id: 'adana_tren', name: 'Tren Garı', description: 'Adana Garı, Kurtuluş', location: GeoPoint(37.0039, 35.3215)),
        ReferencePoint(id: 'adana_otogar', name: 'Otogar', description: 'Adana Merkez Otogarı', location: GeoPoint(36.9975, 35.2722)),
        ReferencePoint(id: 'adana_havalimani', name: 'Havalimanı', description: 'Şakirpaşa Havalimanı', location: GeoPoint(36.9822, 35.2804)),
        ReferencePoint(id: 'adana_turgut', name: 'Ziyapaşa / Turgut Özal', description: 'Çukurova kafeler bölgesi', location: GeoPoint(37.0150, 35.3080)),
      ],
    ),
    CityModel(
      id: 'istanbul',
      name: 'İstanbul',
      plateCode: '34',
      imageUrl: _commons('a/ac', 'K%C4%B1z_Kulesi_Mars_2013.jpg'),
      tagline: 'Boğaz, Kız Kulesi ve iki kıta',
      center: const GeoPoint(41.0370, 28.9850),
      referencePoints: const [
        ReferencePoint(id: 'ist_taksim', name: 'Taksim Meydanı', description: 'Beyoğlu', location: GeoPoint(41.0370, 28.9850)),
        ReferencePoint(id: 'ist_sultanahmet', name: 'Sultanahmet', description: 'Tarihi Yarımada', location: GeoPoint(41.0054, 28.9768)),
        ReferencePoint(id: 'ist_kadikoy', name: 'Kadıköy İskele', description: 'Anadolu Yakası', location: GeoPoint(40.9919, 29.0237)),
        ReferencePoint(id: 'ist_otogar', name: 'Esenler Otogarı', description: 'Büyük İstanbul Otogarı', location: GeoPoint(41.0400, 28.8940)),
        ReferencePoint(id: 'ist_havalimani', name: 'İstanbul Havalimanı', description: 'Arnavutköy', location: GeoPoint(41.2753, 28.7519)),
      ],
    ),
    CityModel(
      id: 'ankara',
      name: 'Ankara',
      plateCode: '06',
      imageUrl: _commons('2/2a', 'An%C4%B1tkabir%2C_Ankara%2C_Turqu%C3%ADa%2C_2024-10-03%2C_DD_30.jpg'),
      tagline: 'Anıtkabir, Kızılay ve Tunalı',
      center: const GeoPoint(39.9208, 32.8541),
      referencePoints: const [
        ReferencePoint(id: 'ank_kizilay', name: 'Kızılay', description: 'Şehir Merkezi', location: GeoPoint(39.9208, 32.8541)),
        ReferencePoint(id: 'ank_gar', name: 'Ankara YHT Garı', description: 'Hızlı Tren Garı', location: GeoPoint(39.9360, 32.8430)),
        ReferencePoint(id: 'ank_asti', name: 'AŞTİ Otogar', description: 'Söğütözü', location: GeoPoint(39.9184, 32.8105)),
        ReferencePoint(id: 'ank_tunali', name: 'Tunalı Hilmi', description: 'Kavaklıdere', location: GeoPoint(39.9040, 32.8610)),
        ReferencePoint(id: 'ank_esenboga', name: 'Esenboğa Havalimanı', description: 'Çubuk yolu', location: GeoPoint(40.1281, 32.9951)),
      ],
    ),
    CityModel(
      id: 'izmir',
      name: 'İzmir',
      plateCode: '35',
      imageUrl: _commons('7/78', 'Izmir_Clock_tower_4074.jpg'),
      tagline: 'Saat Kulesi, Kordon ve gün batımı',
      center: const GeoPoint(38.4189, 27.1287),
      referencePoints: const [
        ReferencePoint(id: 'izm_konak', name: 'Konak Meydanı', description: 'Saat Kulesi', location: GeoPoint(38.4189, 27.1287)),
        ReferencePoint(id: 'izm_alsancak', name: 'Alsancak', description: 'Kordon boyu', location: GeoPoint(38.4370, 27.1430)),
        ReferencePoint(id: 'izm_otogar', name: 'İzmir Otogarı', description: 'Pınarbaşı', location: GeoPoint(38.4330, 27.2330)),
        ReferencePoint(id: 'izm_karsiyaka', name: 'Karşıyaka İskele', description: 'Karşıyaka çarşı', location: GeoPoint(38.4555, 27.1110)),
        ReferencePoint(id: 'izm_adnan', name: 'Adnan Menderes Havalimanı', description: 'Gaziemir', location: GeoPoint(38.2924, 27.1570)),
      ],
    ),
    CityModel(
      id: 'duzce',
      name: 'Düzce',
      plateCode: '81',
      imageUrl: _commons('4/48', 'AK%C3%87AKOCA%2C_D%C3%BCzce%2C_Turkey_-_Murat_%C3%96zsoy_11.jpg'),
      tagline: 'Akçakoca sahili ve yeşilin her tonu',
      center: const GeoPoint(40.8438, 31.1565),
      referencePoints: const [
        ReferencePoint(id: 'dzc_merkez', name: 'Şehir Merkezi', description: 'Anıt Park', location: GeoPoint(40.8438, 31.1565)),
        ReferencePoint(id: 'dzc_otogar', name: 'Düzce Otogarı', description: 'Şehirlerarası terminal', location: GeoPoint(40.8330, 31.1430)),
        ReferencePoint(id: 'dzc_uni', name: 'Düzce Üniversitesi', description: 'Konuralp Kampüsü', location: GeoPoint(40.9050, 31.1760)),
        ReferencePoint(id: 'dzc_akcakoca', name: 'Akçakoca Sahil', description: 'Karadeniz kıyısı', location: GeoPoint(41.0870, 31.1170)),
      ],
    ),
  ];

  // ---------------------------------------------------------------------------
  // MEKANLAR
  // ---------------------------------------------------------------------------
  static PlaceModel _p(String id, String city, String name, String cat,
          List<String> subs, double rating, int reviews, int price,
          String why, String address, double lat, double lng) =>
      PlaceModel(
        id: id,
        cityId: city,
        name: name,
        categoryId: cat,
        subCategoryIds: subs,
        rating: rating,
        reviewCount: reviews,
        priceLevel: price,
        whyHere: why,
        address: address,
        location: GeoPoint(lat, lng),
      );

  static final List<PlaceModel> places = [
    // ============================== ADANA (01) ==============================
    // Giyim
    _p('ad01', 'adana', 'Vakko – 01 Burda AVM', 'giyim', ['old_money', 'luks', 'damatlik'], 4.6, 1840, 4, 'Kaşmir triko, keten gömlek ve sade ton paletiyle şehrin en net "quiet luxury" adresi.', '01 Burda AVM, Seyhan', 37.0062, 35.2960),
    _p('ad02', 'adana', 'Beymen Club – M1 Adana', 'giyim', ['old_money', 'casual'], 4.5, 1320, 3, 'Polo yaka, chino ve loafer kombinleri için en çok önerilen mağaza.', 'M1 Adana AVM, Yüreğir', 37.0105, 35.3651),
    _p('ad03', 'adana', 'Kuruköprü Vintage Butik', 'giyim', ['vintage'], 4.7, 412, 2, 'Seçilmiş 80\'ler-90\'lar denim ve deri ceketler; her hafta yeni parça gelir.', 'Kuruköprü, Seyhan', 36.9905, 35.3305),
    _p('ad04', 'adana', 'Ziyapaşa Second Hand & Retro', 'giyim', ['vintage', 'casual'], 4.4, 268, 1, 'Öğrencilerin favorisi: uygun fiyatlı retro tişört ve kolej ceketleri.', 'Ziyapaşa Blv., Seyhan', 37.0040, 35.3170),
    _p('ad05', 'adana', 'Sneaks Up – Optimum', 'giyim', ['streetwear', 'spor'], 4.5, 980, 3, 'Limitli sneaker çıkışları ve oversize streetwear koleksiyonu.', 'Optimum AVM, Yüreğir', 37.0010, 35.3780),
    _p('ad06', 'adana', 'Kiğılı – Atatürk Caddesi', 'giyim', ['damatlik', 'old_money'], 4.6, 860, 3, 'Damatlık provası ve terzi tadilatı aynı gün; klasik kesimde güçlü seçenek.', 'Atatürk Cd., Seyhan', 36.9985, 35.3225),
    _p('ad07', 'adana', 'Decathlon Adana', 'giyim', ['spor', 'casual'], 4.4, 2100, 2, 'Outdoor, kamp ve koşu ekipmanında en geniş stok.', 'Adana Park Yanı, Seyhan', 37.0230, 35.2810),
    // Yemek
    _p('ad08', 'adana', 'Kebapçı Mesut', 'yemek', ['kebap', 'yoresel'], 4.7, 5400, 2, 'Zırh kıyması, közde patlıcan ve şalgamla gerçek Adana kebabı deneyimi.', 'Reşatbey, Seyhan', 36.9935, 35.3275),
    _p('ad09', 'adana', 'Onbaşılar Kebap', 'yemek', ['kebap', 'yoresel'], 4.6, 3900, 2, 'Şehrin en eski ustalarından; sabah ciğer şiş için bile kuyruk olur.', 'Atatürk Cd., Seyhan', 36.9978, 35.3240),
    _p('ad10', 'adana', 'Yüzevler Kebap', 'yemek', ['kebap'], 4.5, 4100, 2, 'Yerel halkın tercihi; ekmek arası yerine porsiyon tavsiye edilir.', 'Ziyapaşa, Seyhan', 37.0050, 35.3110),
    _p('ad11', 'adana', 'Hacı Hüseyin Esnaf Lokantası', 'yemek', ['esnaf', 'yoresel'], 4.5, 1650, 1, 'Analı kızlı, içli köfte ve günlük tencere yemekleri; hızlı ve ekonomik.', 'Tepebağ, Seyhan', 36.9890, 35.3290),
    _p('ad12', 'adana', 'Big Chefs Burger Lab', 'yemek', ['fastfood'], 4.3, 980, 2, 'Smash burger ve gece geç saate kadar açık mutfak.', 'Turgut Özal Blv., Çukurova', 37.0200, 35.3050),
    _p('ad13', 'adana', 'Seyhan Terrace Fine Dining', 'yemek', ['finedining'], 4.6, 540, 4, 'Seyhan manzaralı, yerel ürünlerle tadım menüsü.', 'Seyhan Baraj Yolu', 37.0350, 35.3250),
    // Tatlı & Kafe
    _p('ad14', 'adana', 'Kazancılar Künefe', 'tatli', ['geleneksel'], 4.7, 2200, 2, 'Odun ateşinde künefe; antep fıstığıyla şehrin klasiği.', 'Kazancılar Çarşısı, Seyhan', 36.9880, 35.3315),
    _p('ad15', 'adana', 'Kahve Dünyası Lab – Ziyapaşa', 'tatli', ['kahve3'], 4.4, 860, 2, 'Single-origin filtre kahve ve V60 demlemeleri.', 'Ziyapaşa Blv.', 37.0062, 35.3140),
    _p('ad16', 'adana', 'Coffee Roasters Adana', 'tatli', ['kahve3', 'pastane'], 4.6, 740, 2, 'Kendi kavurdukları çekirdek + San Sebastian cheesecake ikilisi.', 'Turgut Özal Blv., Çukurova', 37.0175, 35.3020),
    _p('ad17', 'adana', 'Taşköprü Seyir Kafe', 'tatli', ['manzara'], 4.5, 1300, 2, 'Gün batımında Taşköprü ve Sabancı Camii manzarası.', 'Seyhan Nehri Kıyısı', 36.9850, 35.3270),
    // Oyun
    _p('ad18', 'adana', 'Zar Atölyesi Board Game Cafe', 'oyun', ['kutuoyunu'], 4.7, 610, 2, '400+ kutu oyunu ve oyunu anlatan "game master" ekip.', 'Çukurova', 37.0185, 35.3010),
    _p('ad19', 'adana', 'Level Up PS5 Lounge', 'oyun', ['ps5'], 4.5, 720, 1, '4K ekranlı özel odalar, FIFA turnuvaları.', 'Gazipaşa Blv., Seyhan', 37.0010, 35.3200),
    _p('ad20', 'adana', 'Strike Bowling & Bilardo', 'oyun', ['bowling'], 4.4, 950, 2, '12 kulvar bowling ve profesyonel bilardo masaları.', 'M1 Adana AVM', 37.0100, 35.3645),
    _p('ad21', 'adana', 'Kilit Kaçış Oyunları', 'oyun', ['kacis'], 4.8, 530, 2, 'Korku ve dedektif temalı 5 oda; arkadaş grupları için ideal.', 'Kurtuluş, Seyhan', 37.0005, 35.3235),
    // Gece
    _p('ad22', 'adana', 'Hops & Barley Pub', 'gece', ['pub', 'canli'], 4.5, 680, 3, 'Yerli craft biralar ve hafta sonu canlı rock.', 'Turgut Özal Blv.', 37.0190, 35.3040),
    _p('ad23', 'adana', 'Babil Kokteyl Bar', 'gece', ['kokteyl'], 4.6, 410, 4, 'Şalgam ve narenciye esinli imza kokteyller.', 'Ziyapaşa, Seyhan', 37.0045, 35.3125),
    _p('ad24', 'adana', 'Tarihi Kazancılar Meyhanesi', 'gece', ['meyhane', 'canli'], 4.5, 890, 3, 'Fasıl eşliğinde mezeler; Adana usulü acılı ezme.', 'Kazancılar, Seyhan', 36.9875, 35.3320),
    // Otel
    _p('ad25', 'adana', 'Hilton Adana', 'otel', ['luks_spa', 'is'], 4.6, 3100, 4, 'Seyhan nehri kenarında spa ve havuzlu lüks otel.', 'Sinanpaşa, Seyhan', 37.0110, 35.3230),
    _p('ad26', 'adana', 'Sheraton Grand Adana', 'otel', ['luks_spa', 'is'], 4.6, 2800, 4, 'Şehir merkezine yakın, iş seyahati için toplantı olanakları.', 'Ziyapaşa, Seyhan', 37.0065, 35.3175),
    _p('ad27', 'adana', 'Bosnalı Otel', 'otel', ['butik'], 4.7, 920, 3, 'Restore edilmiş tarihi konakta, Taşköprü\'ye yürüme mesafesi.', 'Seyhan Cd., Seyhan', 36.9858, 35.3290),
    _p('ad28', 'adana', 'Seyhan Ekonomik Otel', 'otel', ['butce'], 4.1, 640, 1, 'Merkezi konum, temiz oda, uygun fiyat.', 'Kuruköprü, Seyhan', 36.9920, 35.3300),

    // ============================ İSTANBUL (34) ============================
    _p('is01', 'istanbul', 'Beymen Nişantaşı', 'giyim', ['old_money', 'luks'], 4.6, 4200, 4, 'Abdi İpekçi\'de quiet luxury\'nin kalbi.', 'Abdi İpekçi Cd., Şişli', 41.0505, 28.9935),
    _p('is02', 'istanbul', 'Kadıköy Vintage Sokağı', 'giyim', ['vintage'], 4.7, 2300, 2, 'Moda – Kadıköy arası onlarca vintage dükkan.', 'Caferağa, Kadıköy', 40.9885, 29.0270),
    _p('is03', 'istanbul', 'Les Benjamins Galata', 'giyim', ['streetwear', 'luks'], 4.5, 1100, 4, 'Dünyaca bilinen İstanbul çıkışlı streetwear markası.', 'Galata, Beyoğlu', 41.0260, 28.9740),
    _p('is04', 'istanbul', 'Damat Tween – İstiklal', 'giyim', ['damatlik', 'old_money'], 4.5, 1700, 3, 'Takım elbise ve damatlıkta güçlü kalıp seçenekleri.', 'İstiklal Cd., Beyoğlu', 41.0340, 28.9790),
    _p('is05', 'istanbul', 'Zorlu Center', 'giyim', ['luks', 'casual', 'spor'], 4.6, 9800, 4, 'Lüks ve günlük markaları tek çatı altında toplar.', 'Beşiktaş', 41.0670, 29.0170),
    _p('is06', 'istanbul', 'Hamdi Restaurant', 'yemek', ['kebap', 'yoresel'], 4.6, 12000, 3, 'Haliç manzarası eşliğinde fıstıklı kebap.', 'Eminönü, Fatih', 41.0170, 28.9715),
    _p('is07', 'istanbul', 'Çiya Sofrası', 'yemek', ['yoresel', 'esnaf'], 4.6, 8900, 2, 'Anadolu\'nun unutulmuş yemekleri tek sofrada.', 'Kadıköy Çarşı', 40.9905, 29.0260),
    _p('is08', 'istanbul', 'Mikla', 'yemek', ['finedining'], 4.7, 3100, 4, 'Panoramik teras; modern Anadolu tadım menüsü.', 'The Marmara Pera, Beyoğlu', 41.0310, 28.9740),
    _p('is09', 'istanbul', 'Bun & Bar', 'yemek', ['fastfood'], 4.4, 2100, 2, 'Şehrin en çok konuşulan smash burgerlerinden.', 'Kadıköy', 40.9870, 29.0290),
    _p('is10', 'istanbul', 'Karaköy Güllüoğlu', 'tatli', ['geleneksel'], 4.7, 25000, 2, '1949\'dan beri baklavanın referans noktası.', 'Karaköy, Beyoğlu', 41.0225, 28.9790),
    _p('is11', 'istanbul', 'Petra Roasting Co.', 'tatli', ['kahve3'], 4.6, 1800, 2, 'İstanbul 3. nesil kahve sahnesinin öncülerinden.', 'Gayrettepe, Beşiktaş', 41.0680, 29.0080),
    _p('is12', 'istanbul', 'Pierre Loti Kafe', 'tatli', ['manzara'], 4.4, 15000, 1, 'Haliç\'e tepeden bakan efsanevi manzara.', 'Eyüpsultan', 41.0545, 28.9335),
    _p('is13', 'istanbul', 'Mandabatmaz', 'tatli', ['kahve3', 'geleneksel'], 4.7, 6000, 1, 'Köpüğü bol, yoğun Türk kahvesi efsanesi.', 'Beyoğlu', 41.0335, 28.9770),
    _p('is23', 'istanbul', 'Baylan Pastanesi', 'tatli', ['pastane'], 4.5, 4300, 2, '1923''ten beri Kadıköy''ün efsane pastanesi; Kup Griye mutlaka denenmeli.', 'Caferağa, Kadıköy', 40.9890, 29.0275),
    _p('is14', 'istanbul', 'Game Bar Kadıköy', 'oyun', ['kutuoyunu', 'ps5'], 4.5, 1300, 2, 'Kutu oyunu kütüphanesi ve konsol köşesi.', 'Kadıköy', 40.9895, 29.0245),
    _p('is15', 'istanbul', 'Escape Lab Beşiktaş', 'oyun', ['kacis'], 4.7, 900, 2, 'Yüksek prodüksiyonlu kaçış odaları.', 'Beşiktaş', 41.0430, 29.0050),
    _p('is16', 'istanbul', 'Bowling Joy – Kanyon', 'oyun', ['bowling'], 4.3, 1500, 2, 'Bowling ve bilardo bir arada.', 'Levent', 41.0780, 29.0110),
    _p('is17', 'istanbul', 'Arkaoda', 'gece', ['pub', 'canli'], 4.5, 2400, 2, 'Kadıköy\'ün bahçeli bar & konser mekanı.', 'Kadıköy', 40.9880, 29.0300),
    _p('is18', 'istanbul', 'Alexandra Cocktail Bar', 'gece', ['kokteyl'], 4.6, 1500, 4, 'Dünya listelerine giren kokteyl menüsü.', 'Kuruçeşme', 41.0570, 29.0330),
    _p('is19', 'istanbul', 'Krependeki İmroz', 'gece', ['meyhane'], 4.6, 3400, 3, 'Nevizade\'nin klasik meyhanesi.', 'Beyoğlu', 41.0360, 28.9800),
    _p('is20', 'istanbul', 'Pera Palace Hotel', 'otel', ['butik', 'luks_spa'], 4.7, 6200, 4, 'Agatha Christie\'nin kaldığı tarihi otel.', 'Tepebaşı, Beyoğlu', 41.0315, 28.9745),
    _p('is21', 'istanbul', 'Divan Taksim', 'otel', ['is'], 4.5, 3800, 3, 'Taksim\'e yürüme mesafesinde iş oteli.', 'Taksim', 41.0400, 28.9870),
    _p('is22', 'istanbul', 'Cheers Hostel', 'otel', ['butce'], 4.4, 5100, 1, 'Ayasofya\'ya 2 dakika, bütçe dostu.', 'Sultanahmet', 41.0085, 28.9780),

    // ============================== ANKARA (06) ============================
    _p('an01', 'ankara', 'Vakko – Armada', 'giyim', ['old_money', 'luks', 'damatlik'], 4.6, 1900, 4, 'Klasik ve sade lüks parçalar.', 'Armada AVM, Söğütözü', 39.9135, 32.8095),
    _p('an02', 'ankara', 'Tunalı Vintage Market', 'giyim', ['vintage', 'casual'], 4.5, 640, 2, 'Tunalı ara sokaklarında seçme retro parçalar.', 'Tunalı Hilmi Cd.', 39.9045, 32.8605),
    _p('an03', 'ankara', 'Snipes – Ankamall', 'giyim', ['streetwear', 'spor'], 4.4, 1100, 3, 'Sneaker ve streetwear markaları.', 'Ankamall, Akköprü', 39.9510, 32.8310),
    _p('an04', 'ankara', 'Kiğılı – Kızılay', 'giyim', ['damatlik'], 4.5, 760, 3, 'Damatlık ve takım elbisede geniş beden aralığı.', 'Kızılay', 39.9210, 32.8545),
    _p('an05', 'ankara', 'Kebabistan Kızılay', 'yemek', ['kebap'], 4.5, 4100, 2, 'Öğrenci ve memurların vazgeçilmez kebapçısı.', 'Kızılay', 39.9195, 32.8535),
    _p('an06', 'ankara', 'Aspava', 'yemek', ['kebap', 'esnaf'], 4.3, 6000, 1, 'İkramlarıyla meşhur Ankara klasiği.', 'Sakarya Cd., Kızılay', 39.9200, 32.8560),
    _p('an07', 'ankara', 'Trilye', 'yemek', ['finedining'], 4.7, 2100, 4, 'Ankara\'nın en iyi deniz ürünleri restoranı.', 'Gaziosmanpaşa', 39.8980, 32.8650),
    _p('an08', 'ankara', 'Hacı Arif Bey', 'yemek', ['yoresel'], 4.5, 5200, 2, 'Ankara tava ve İskender için güvenli liman.', 'Kızılay', 39.9175, 32.8550),
    _p('an21', 'ankara', 'Burger Lab Tunalı', 'yemek', ['fastfood'], 4.4, 1900, 2, 'El yapımı köfte ve brioche ekmekle Tunalı''nın burger durağı.', 'Tunalı Hilmi Cd.', 39.9035, 32.8612),
    _p('an09', 'ankara', 'Hacı Bekir', 'tatli', ['geleneksel'], 4.6, 1200, 2, 'Lokum ve baklavada 240 yıllık marka.', 'Kızılay', 39.9205, 32.8550),
    _p('an10', 'ankara', 'Coffee Lab Tunalı', 'tatli', ['kahve3', 'pastane'], 4.5, 900, 2, 'Specialty kahve ve ev yapımı cheesecake.', 'Tunalı Hilmi', 39.9050, 32.8615),
    _p('an11', 'ankara', 'Atakule Seyir Terası', 'tatli', ['manzara'], 4.4, 3300, 3, 'Ankara\'yı 360° izleyebileceğiniz kafe.', 'Çankaya', 39.8858, 32.8560),
    _p('an12', 'ankara', 'Oyun Masası Board Games', 'oyun', ['kutuoyunu'], 4.7, 520, 2, 'Kutu oyunu meraklılarının buluşma noktası.', 'Bahçelievler 7. Cd.', 39.9230, 32.8270),
    _p('an13', 'ankara', 'Kaçış Ankara', 'oyun', ['kacis', 'ps5'], 4.6, 700, 2, 'Kaçış odaları ve PS5 salonu yan yana.', 'Kızılay', 39.9190, 32.8570),
    _p('an14', 'ankara', 'Bowl Ankara – Panora', 'oyun', ['bowling'], 4.3, 800, 2, 'Bowling, bilardo ve langırt.', 'Panora AVM, Oran', 39.8520, 32.8380),
    _p('an15', 'ankara', 'IF Performance Hall', 'gece', ['canli', 'pub'], 4.5, 2600, 2, 'Ankara\'nın en bilinen canlı müzik mekanı.', 'Tunalı Hilmi', 39.9030, 32.8620),
    _p('an16', 'ankara', 'Sakal Kokteyl', 'gece', ['kokteyl'], 4.5, 450, 3, 'Sakin ortamda imza kokteyller.', 'Kavaklıdere', 39.9060, 32.8630),
    _p('an17', 'ankara', 'Boğaziçi Meyhanesi', 'gece', ['meyhane'], 4.4, 900, 3, 'Klasik meze çeşitleri ve fasıl.', 'Çankaya', 39.9100, 32.8590),
    _p('an18', 'ankara', 'JW Marriott Ankara', 'otel', ['luks_spa', 'is'], 4.6, 3600, 4, 'Spa, havuz ve toplantı salonları.', 'Söğütözü', 39.9110, 32.8090),
    _p('an19', 'ankara', 'Divan Çukurhan', 'otel', ['butik'], 4.7, 900, 3, 'Ankara Kalesi\'nde tarihi han içinde butik otel.', 'Ulus', 39.9385, 32.8640),
    _p('an20', 'ankara', 'Kızılay Ekonomik Otel', 'otel', ['butce'], 4.0, 700, 1, 'Merkezde uygun fiyatlı konaklama.', 'Kızılay', 39.9215, 32.8530),

    // =============================== İZMİR (35) ============================
    _p('iz01', 'izmir', 'Beymen – İstinyePark İzmir', 'giyim', ['old_money', 'luks'], 4.6, 1400, 4, 'Sade lüks ve klasik kesimler.', 'Balçova', 38.3920, 27.0710),
    _p('iz02', 'izmir', 'Kıbrıs Şehitleri Vintage', 'giyim', ['vintage', 'casual'], 4.5, 700, 2, 'Alsancak\'ın retro butikleri.', 'Alsancak', 38.4375, 27.1440),
    _p('iz03', 'izmir', 'Kemeraltı Terziler Çarşısı', 'giyim', ['damatlik'], 4.6, 1500, 2, 'Ölçüye özel damatlık dikimi.', 'Kemeraltı, Konak', 38.4180, 27.1320),
    _p('iz04', 'izmir', 'Streetwear Lab Alsancak', 'giyim', ['streetwear', 'spor'], 4.4, 520, 3, 'Yeni nesil yerel streetwear markaları.', 'Alsancak', 38.4360, 27.1450),
    _p('iz05', 'izmir', 'Kemeraltı Boyoz & Gevrek', 'yemek', ['yoresel', 'esnaf'], 4.6, 3200, 1, 'Boyoz, gevrek ve sübye ile İzmir kahvaltısı.', 'Kemeraltı', 38.4190, 27.1300),
    _p('iz06', 'izmir', 'Kasap Fuat', 'yemek', ['kebap', 'finedining'], 4.6, 2500, 4, 'Dry-aged et ve ızgarada uzman.', 'Alsancak', 38.4380, 27.1420),
    _p('iz07', 'izmir', 'Deniz Restaurant', 'yemek', ['finedining'], 4.6, 3100, 4, 'Kordon\'da deniz ürünleri klasiği.', 'Kordon, Alsancak', 38.4350, 27.1400),
    _p('iz08', 'izmir', 'Burger Station Bornova', 'yemek', ['fastfood'], 4.3, 1100, 2, 'Öğrenci dostu burger durağı.', 'Bornova', 38.4620, 27.2170),
    _p('iz09', 'izmir', 'Kemeraltı Tarihi Kızlarağası Hanı', 'tatli', ['geleneksel', 'kahve3'], 4.6, 4000, 1, 'Tarihi handa közde Türk kahvesi ve lokma.', 'Kemeraltı', 38.4185, 27.1305),
    _p('iz10', 'izmir', 'Kordon Gün Batımı Kafe', 'tatli', ['manzara', 'pastane'], 4.5, 2100, 2, 'Körfeze karşı cheesecake keyfi.', 'Kordon', 38.4320, 27.1390),
    _p('iz11', 'izmir', 'Zar & Pul Oyun Kafe', 'oyun', ['kutuoyunu', 'ps5'], 4.6, 480, 2, 'Kutu oyunu ve konsol bir arada.', 'Alsancak', 38.4365, 27.1460),
    _p('iz12', 'izmir', 'Escape İzmir', 'oyun', ['kacis', 'bowling'], 4.5, 620, 2, 'Kaçış odaları ve bilardo salonu.', 'Bornova', 38.4600, 27.2150),
    _p('iz13', 'izmir', 'Alsancak Barlar Sokağı – Sardunya', 'gece', ['pub', 'canli'], 4.4, 1800, 2, 'Craft bira ve canlı performanslar.', 'Kıbrıs Şehitleri Cd.', 38.4385, 27.1455),
    _p('iz14', 'izmir', 'Kordon Meyhanesi', 'gece', ['meyhane'], 4.5, 1300, 3, 'Deniz kıyısında rakı-balık.', 'Kordon', 38.4340, 27.1395),
    _p('iz18', 'izmir', 'Alsancak Kokteyl Atölyesi', 'gece', ['kokteyl'], 4.6, 640, 3, 'Ege otlarıyla hazırlanan imza kokteyller ve sakin bahçe.', 'Alsancak', 38.4372, 27.1448),
    _p('iz15', 'izmir', 'Swissôtel Büyük Efes', 'otel', ['luks_spa', 'is'], 4.6, 4300, 4, 'Kültürpark yanında spa ve bahçeli otel.', 'Alsancak', 38.4280, 27.1360),
    _p('iz16', 'izmir', 'Key Hotel', 'otel', ['butik'], 4.7, 900, 3, 'Tarihi banka binasında butik otel.', 'Konak', 38.4220, 27.1330),
    _p('iz17', 'izmir', 'Basmane Bütçe Otel', 'otel', ['butce'], 4.0, 520, 1, 'Basmane garına yürüme mesafesi.', 'Basmane', 38.4230, 27.1470),

    // =============================== DÜZCE (81) ============================
    _p('dz01', 'duzce', 'Kiğılı – Kremrose AVM', 'giyim', ['damatlik', 'old_money'], 4.4, 410, 3, 'Klasik giyim ve damatlıkta şehrin ana adresi.', 'Kremrose AVM, Merkez', 40.8420, 31.1610),
    _p('dz02', 'duzce', 'Düzce Retro Butik', 'giyim', ['vintage', 'casual'], 4.3, 150, 2, 'Küçük ama özenli vintage seçki.', 'İstanbul Cd., Merkez', 40.8440, 31.1570),
    _p('dz03', 'duzce', 'Sport Station Düzce', 'giyim', ['spor', 'streetwear'], 4.3, 380, 2, 'Sneaker ve outdoor ekipman.', 'Kremrose AVM', 40.8418, 31.1605),
    _p('dz16', 'duzce', 'Kremrose Tasarım Butikleri', 'giyim', ['luks', 'old_money'], 4.2, 190, 3, 'Şehirdeki tasarım ve premium markaların toplandığı kat.', 'Kremrose AVM', 40.8421, 31.1608),
    _p('dz04', 'duzce', 'Konuralp Köftecisi', 'yemek', ['yoresel', 'esnaf'], 4.6, 1400, 1, 'Düzce köftesi ve mancar çorbası.', 'Konuralp', 40.9030, 31.1500),
    _p('dz05', 'duzce', 'Ocakbaşı Düzce', 'yemek', ['kebap'], 4.4, 760, 2, 'Kömür ateşinde kebap ve kuzu şiş.', 'Merkez', 40.8450, 31.1590),
    _p('dz06', 'duzce', 'Burger Point Düzce', 'yemek', ['fastfood'], 4.2, 500, 2, 'Üniversite öğrencilerinin favorisi.', 'Üniversite Cd.', 40.8990, 31.1720),
    _p('dz17', 'duzce', 'Melen Bistro', 'yemek', ['finedining'], 4.5, 320, 3, 'Karadeniz ürünleriyle modern tabaklar; özel akşamlar için.', 'Merkez', 40.8448, 31.1575),
    _p('dz07', 'duzce', 'Akçakoca Fındık Tatlıcısı', 'tatli', ['geleneksel'], 4.6, 620, 1, 'Fındıklı baklava ve fındık ezmesi.', 'Akçakoca', 41.0860, 31.1180),
    _p('dz08', 'duzce', 'Sahil Seyir Kafe', 'tatli', ['manzara', 'kahve3'], 4.5, 840, 2, 'Karadeniz manzarasında filtre kahve.', 'Akçakoca Sahil', 41.0880, 31.1160),
    _p('dz18', 'duzce', 'Fındık Pastanesi Düzce', 'tatli', ['pastane'], 4.4, 540, 1, 'Fındıklı cheesecake ve yaş pasta; yerel favori.', 'İstanbul Cd., Merkez', 40.8442, 31.1568),
    _p('dz09', 'duzce', 'Oyun Durağı Düzce', 'oyun', ['kutuoyunu', 'ps5'], 4.5, 260, 1, 'Kutu oyunları ve PS5 odaları.', 'Merkez', 40.8435, 31.1580),
    _p('dz10', 'duzce', 'Düzce Bowling & Bilardo', 'oyun', ['bowling', 'kacis'], 4.2, 310, 2, 'Bowling, bilardo ve mini kaçış odası.', 'Kremrose AVM', 40.8422, 31.1612),
    _p('dz11', 'duzce', 'Melen Pub', 'gece', ['pub', 'canli'], 4.3, 290, 2, 'Hafta sonu canlı akustik.', 'Merkez', 40.8445, 31.1560),
    _p('dz19', 'duzce', 'Kuzey Kokteyl Bar', 'gece', ['kokteyl'], 4.3, 210, 3, 'Küçük ama özenli kokteyl menüsü, hafta sonu DJ.', 'Merkez', 40.8436, 31.1585),
    _p('dz12', 'duzce', 'Akçakoca Balık Meyhanesi', 'gece', ['meyhane'], 4.4, 470, 3, 'Taze Karadeniz balığı ve meze.', 'Akçakoca', 41.0865, 31.1190),
    _p('dz13', 'duzce', 'Düzce Grand Otel', 'otel', ['is', 'luks_spa'], 4.3, 620, 3, 'Merkezde spa olanaklı iş oteli.', 'Merkez', 40.8430, 31.1600),
    _p('dz14', 'duzce', 'Akçakoca Butik Konak', 'otel', ['butik'], 4.6, 230, 3, 'Deniz manzaralı ahşap konak.', 'Akçakoca', 41.0875, 31.1175),
    _p('dz15', 'duzce', 'Öğretmenevi Düzce', 'otel', ['butce'], 4.1, 400, 1, 'Temiz ve uygun fiyatlı.', 'Merkez', 40.8410, 31.1550),
  ];
}
