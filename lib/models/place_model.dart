import 'geo_point.dart';

/// Mekan verisinin nereden geldiği (arayüzde dürüstçe gösterilir).
enum PlaceSource { sample, openStreetMap, google, user }

class PlaceModel {
  final String id;
  final String cityId;
  final String name;
  final String categoryId;
  final List<String> subCategoryIds;

  /// Kullanıcı puanı (Google). OpenStreetMap'te yoktur, null kalır.
  final double? rating;
  final int? reviewCount;

  /// 1 - 4 arası (₺ - ₺₺₺₺). Kaynakta yoksa null.
  final int? priceLevel;
  final String whyHere;
  final String address;
  final GeoPoint location;
  final String? imageUrl;

  /// Puan yokken sıralamada kullanılan "bilgi zenginliği" (0-100):
  /// web sitesi, telefon, açılış saatleri, marka vb. ne kadar dolu.
  final int infoScore;
  final String? openingHours;
  final PlaceSource source;

  /// Kullanıcı önerisinde mekanı öneren kişinin takma adı.
  final String? authorName;

  const PlaceModel({
    required this.id,
    required this.cityId,
    required this.name,
    required this.categoryId,
    required this.subCategoryIds,
    this.rating,
    this.reviewCount,
    this.priceLevel,
    required this.whyHere,
    required this.address,
    required this.location,
    this.imageUrl,
    this.infoScore = 0,
    this.openingHours,
    this.source = PlaceSource.sample,
    this.authorName,
  });

  bool get hasRating => rating != null && reviewCount != null;

  String? get priceLabel =>
      priceLevel == null ? null : '₺' * priceLevel!.clamp(1, 4);

  PlaceModel copyWith(
          {String? categoryId, List<String>? subCategoryIds, int? infoScore}) =>
      PlaceModel(
        id: id,
        cityId: cityId,
        name: name,
        categoryId: categoryId ?? this.categoryId,
        subCategoryIds: subCategoryIds ?? this.subCategoryIds,
        rating: rating,
        reviewCount: reviewCount,
        priceLevel: priceLevel,
        whyHere: whyHere,
        address: address,
        location: location,
        imageUrl: imageUrl,
        infoScore: infoScore ?? this.infoScore,
        openingHours: openingHours,
        source: source,
        authorName: authorName,
      );
}

/// Referans konuma göre mesafesi hesaplanmış mekan.
class RankedPlace {
  final PlaceModel place;
  final double distanceKm;
  final int driveMinutes;
  final double popularityScore;

  const RankedPlace({
    required this.place,
    required this.distanceKm,
    required this.driveMinutes,
    required this.popularityScore,
  });
}
