import 'place_model.dart';

class RouteStepModel {
  final int order;
  final RankedPlace rankedPlace;

  /// Bir önceki duraktan (ilk durak için referans konumdan) mesafe.
  final double legDistanceKm;
  final int legMinutes;

  /// Tahmini varış saati (09:30 başlangıç baz alınır).
  final DateTime eta;

  const RouteStepModel({
    required this.order,
    required this.rankedPlace,
    required this.legDistanceKm,
    required this.legMinutes,
    required this.eta,
  });
}
