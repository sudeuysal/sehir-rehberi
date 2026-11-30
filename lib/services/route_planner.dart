import '../data/mock_database.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';
import '../models/route_step_model.dart';
import 'location_service.dart';

/// Seçilen kategorileri mantıklı bir gün akışına ve coğrafi yakınlığa göre
/// sıralı bir rotaya dönüştürür.
class RoutePlanner {
  final LocationService location;
  const RoutePlanner(this.location);

  static DateTime get _dayStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 10, 0);
  }

  /// Çoklu plan: her kategori için (gün sırasıyla) bir durak seçer.
  /// Durak seçimi = popülerlik - önceki durağa uzaklık cezası.
  List<RouteStepModel> buildTripPlan({
    required List<RankedPlace> candidates,
    required GeoPoint start,
  }) {
    final byCategory = <String, List<RankedPlace>>{};
    for (final c in candidates) {
      byCategory.putIfAbsent(c.place.categoryId, () => []).add(c);
    }
    final orderedCats = byCategory.keys.toList()
      ..sort((a, b) => MockDatabase.categoryById(a)
          .dayOrder
          .compareTo(MockDatabase.categoryById(b).dayOrder));

    final chosen = <RankedPlace>[];
    var cursor = start;
    for (final cat in orderedCats) {
      final options = byCategory[cat]!;
      RankedPlace? best;
      double bestScore = double.negativeInfinity;
      for (final o in options) {
        final km = location.roadKm(cursor, o.place.location);
        final score = o.popularityScore - km * 4;
        if (score > bestScore) {
          bestScore = score;
          best = o;
        }
      }
      chosen.add(best!);
      cursor = best.place.location;
    }
    return _toSteps(chosen, start);
  }

  /// Tek hedef modunda: en iyi ilk N mekanı en yakın komşu sırasıyla gezer.
  List<RouteStepModel> buildNearestTour({
    required List<RankedPlace> candidates,
    required GeoPoint start,
    int maxStops = 5,
  }) {
    final pool = [...candidates]
      ..sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    final remaining = pool.take(maxStops).toList();
    final ordered = <RankedPlace>[];
    var cursor = start;
    while (remaining.isNotEmpty) {
      remaining.sort((a, b) => location
          .roadKm(cursor, a.place.location)
          .compareTo(location.roadKm(cursor, b.place.location)));
      final next = remaining.removeAt(0);
      ordered.add(next);
      cursor = next.place.location;
    }
    return _toSteps(ordered, start);
  }

  List<RouteStepModel> _toSteps(List<RankedPlace> stops, GeoPoint start) {
    final steps = <RouteStepModel>[];
    var cursor = start;
    var clock = _dayStart;
    for (var i = 0; i < stops.length; i++) {
      final s = stops[i];
      final km = location.roadKm(cursor, s.place.location);
      final min = location.driveMinutes(km);
      clock = clock.add(Duration(minutes: min));
      steps.add(RouteStepModel(
        order: i + 1,
        rankedPlace: s,
        legDistanceKm: km,
        legMinutes: min,
        eta: clock,
      ));
      final stay = MockDatabase.categoryById(s.place.categoryId).stayMinutes;
      clock = clock.add(Duration(minutes: stay));
      cursor = s.place.location;
    }
    return steps;
  }
}
