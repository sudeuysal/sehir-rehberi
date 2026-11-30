import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../models/geo_point.dart';
import '../models/place_model.dart';

enum SortOption { nearest, popular, value }

extension SortOptionLabel on SortOption {
  String get label => switch (this) {
        SortOption.nearest => 'Konuma En Yakın',
        SortOption.popular => 'En Çok Tercih Edilen',
        SortOption.value => 'Fiyat/Performans',
      };
}

class LocationException implements Exception {
  final String message;
  LocationException(this.message);
  @override
  String toString() => message;
}

/// GPS erişimi, Haversine mesafe hesabı ve sıralama mantığı.
class LocationService {
  const LocationService();

  static const double _earthRadiusKm = 6371.0;

  /// Şehir içi ortalama sürüş hızı (trafik dahil) — dakika tahmini için.
  static const double _avgCitySpeedKmh = 24.0;

  /// Kuş uçuşu mesafeyi yol mesafesine yaklaştıran katsayı.
  static const double _roadFactor = 1.3;

  /// Haversine formülü ile iki koordinat arası kuş uçuşu mesafe (km).
  double haversineKm(GeoPoint a, GeoPoint b) {
    final dLat = _rad(b.lat - a.lat);
    final dLng = _rad(b.lng - a.lng);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(a.lat)) *
            math.cos(_rad(b.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthRadiusKm * math.asin(math.min(1.0, math.sqrt(h)));
  }

  /// Tahmini yol mesafesi (km).
  double roadKm(GeoPoint a, GeoPoint b) => haversineKm(a, b) * _roadFactor;

  /// Tahmini sürüş süresi (dakika, en az 1).
  int driveMinutes(double roadDistanceKm) =>
      math.max(1, (roadDistanceKm / _avgCitySpeedKmh * 60).round());

  /// Puan ve yorum sayısını birleştiren "Tercih Edilme Skoru" (0-100).
  /// Puanı olmayan (OpenStreetMap) mekanlarda bilgi zenginliği kullanılır.
  double popularityScore(PlaceModel p) {
    if (!p.hasRating) return p.infoScore.toDouble().clamp(0, 100);
    final raw = p.rating! * math.log(p.reviewCount! + 1) / math.ln10;
    // 5.0 puan & ~25.000 yorum ≈ 22 => 100'e normalize
    return (raw / 22 * 100).clamp(0, 100).toDouble();
  }

  double _rad(double deg) => deg * math.pi / 180;

  List<RankedPlace> rank(List<PlaceModel> places, GeoPoint reference) {
    return places.map((p) {
      final km = roadKm(reference, p.location);
      return RankedPlace(
        place: p,
        distanceKm: km,
        driveMinutes: driveMinutes(km),
        popularityScore: popularityScore(p),
      );
    }).toList();
  }

  List<RankedPlace> sort(List<RankedPlace> items, SortOption option) {
    final list = [...items];
    switch (option) {
      case SortOption.nearest:
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case SortOption.popular:
        list.sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
      case SortOption.value:
        double v(RankedPlace r) =>
            r.popularityScore / (r.place.priceLevel ?? 2) - r.distanceKm * 0.5;
        list.sort((a, b) => v(b).compareTo(v(a)));
    }
    return list;
  }

  /// Cihazın mevcut GPS konumunu döndürür; izin yoksa anlaşılır hata fırlatır.
  Future<GeoPoint> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException('Konum servisleri kapalı. Lütfen GPS\'i açın.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException('Konum izni reddedildi.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
          'Konum izni kalıcı olarak reddedildi. Ayarlardan izin verin.');
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return GeoPoint(pos.latitude, pos.longitude);
  }
}
