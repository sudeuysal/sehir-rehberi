import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/place_repository.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';

/// Kullanıcıların eklediği (çok beğendikleri) mekanlar.
///
/// Şimdilik telefonda saklanır (shared_preferences). Backend hazır olunca
/// aynı liste API'ye (POST/GET /places) gönderilip oradan okunacak.
class UserPlacesNotifier extends StateNotifier<List<PlaceModel>> {
  UserPlacesNotifier() : super(const []) {
    _load();
  }

  static const _key = 'user_places_v1';

  /// Kullanıcı önerileri gerçek ziyaretçi beğenisi olduğu için sıralamada
  /// üst sıralara çıksın.
  static const recommendedScore = 95;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => _fromJson(e as Map<String, dynamic>))
          .toList();
      // Yükleme sürerken eklenen mekan kaybolmasın.
      state = [...list, ...state.where((p) => !list.any((l) => l.id == p.id))];
    } catch (_) {
      // Bozuk kayıt uygulamayı durdurmasın.
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.map(_toJson).toList()));
  }

  Future<void> add({
    required String cityId,
    required String name,
    required String categoryId,
    required List<String> subCategoryIds,
    required GeoPoint location,
    required String address,
    required String note,
  }) async {
    final place = PlaceModel(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
      cityId: cityId,
      name: name.trim(),
      categoryId: categoryId,
      subCategoryIds: subCategoryIds,
      whyHere: note.trim().isEmpty
          ? 'Bir kullanıcı bu mekanı çok beğenip önerdi.'
          : note.trim(),
      address: address.trim(),
      location: location,
      infoScore: recommendedScore,
      source: PlaceSource.user,
    );
    state = [place, ...state];
    await _save();
  }

  Future<void> remove(String id) async {
    state = state.where((p) => p.id != id).toList();
    await _save();
  }

  /// Seçilen şehir ve kategorilere uyan kullanıcı mekanları.
  static List<PlaceModel> matching(List<PlaceModel> all, String cityId,
      List<CategorySelection> selections) {
    return all.where((p) {
      if (p.cityId != cityId) return false;
      return selections.any((s) =>
          s.categoryId == p.categoryId &&
          (s.subCategoryIds.isEmpty ||
              p.subCategoryIds.isEmpty ||
              p.subCategoryIds.any(s.subCategoryIds.contains)));
    }).toList();
  }

  static Map<String, dynamic> _toJson(PlaceModel p) => {
        'id': p.id,
        'cityId': p.cityId,
        'name': p.name,
        'categoryId': p.categoryId,
        'subCategoryIds': p.subCategoryIds,
        'whyHere': p.whyHere,
        'address': p.address,
        'lat': p.location.lat,
        'lng': p.location.lng,
      };

  static PlaceModel _fromJson(Map<String, dynamic> j) => PlaceModel(
        id: j['id'] as String,
        cityId: j['cityId'] as String,
        name: j['name'] as String,
        categoryId: j['categoryId'] as String,
        subCategoryIds: (j['subCategoryIds'] as List<dynamic>).cast<String>(),
        whyHere: j['whyHere'] as String,
        address: j['address'] as String,
        location: GeoPoint(
            (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
        infoScore: recommendedScore,
        source: PlaceSource.user,
      );
}

final userPlacesProvider =
    StateNotifierProvider<UserPlacesNotifier, List<PlaceModel>>(
        (ref) => UserPlacesNotifier());
