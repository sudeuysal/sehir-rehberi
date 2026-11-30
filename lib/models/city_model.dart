import 'geo_point.dart';

/// Şehir içinde seçilebilen özel referans noktası (Merkez, Otogar, Havalimanı...).
class ReferencePoint {
  final String id;
  final String name;
  final String description;
  final GeoPoint location;

  const ReferencePoint({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
  });
}

class CityModel {
  final String id;
  final String name;
  final String plateCode;

  /// Elle seçilmiş fotoğraf. Yoksa [wikiTitle] ile Vikipedi'den çekilir.
  final String? imageUrl;

  /// Türkçe Vikipedi'deki sayfa adı (fotoğraf için). Boşsa [name] kullanılır.
  final String? wikiTitle;
  final String tagline;
  final GeoPoint center;
  final List<ReferencePoint> referencePoints;

  const CityModel({
    required this.id,
    required this.name,
    required this.plateCode,
    this.imageUrl,
    this.wikiTitle,
    required this.tagline,
    required this.center,
    required this.referencePoints,
  });

  /// Zorunlu gösterim formatı: `Adana (01)`
  String get displayName => '$name ($plateCode)';
}
