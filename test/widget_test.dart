import 'package:flutter_test/flutter_test.dart';
import 'package:sehir_rehberi/models/geo_point.dart';
import 'package:sehir_rehberi/services/location_service.dart';

void main() {
  test('Haversine: Adana Taşköprü -> Adana Garı ≈ 2 km', () {
    const s = LocationService();
    final km = s.haversineKm(
        const GeoPoint(36.9862, 35.3253), const GeoPoint(37.0039, 35.3215));
    expect(km, closeTo(2.0, 0.2));
  });
}
