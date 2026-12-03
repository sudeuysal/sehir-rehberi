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
    required String authorName,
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
      authorName: authorName.trim(),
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
        'author': p.authorName,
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
        authorName: (j['author'] as String?) ?? 'Anonim',
      );
}

final userPlacesProvider =
    StateNotifierProvider<UserPlacesNotifier, List<PlaceModel>>(
        (ref) => UserPlacesNotifier());

// -----------------------------------------------------------------------------
// Öneren kişinin takma adı
// -----------------------------------------------------------------------------
class NicknameNotifier extends StateNotifier<String> {
  NicknameNotifier() : super('') {
    SharedPreferences.getInstance().then((p) {
      final v = p.getString(_key);
      if (v != null && state.isEmpty) state = v;
    }).catchError((_) {});
  }

  static const _key = 'nickname_v1';

  Future<void> set(String name) async {
    state = name.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, state);
  }
}

final nicknameProvider =
    StateNotifierProvider<NicknameNotifier, String>((ref) => NicknameNotifier());

// -----------------------------------------------------------------------------
// Oylar: mekana gidenler "beğendim / beğenmedim" der, öneren güven kazanır.
// -----------------------------------------------------------------------------
class PlaceVotes {
  final int up;
  final int down;

  /// Bu cihazın verdiği oy: 1, -1 ya da 0 (oy vermedi).
  final int mine;
  const PlaceVotes({this.up = 0, this.down = 0, this.mine = 0});

  int get total => up + down;
}

/// Şimdilik oylar bu cihazda tutulur; backend gelince sunucudaki toplam
/// oylar buraya yüklenecek (her kullanıcı her mekana bir kez oy verebilir).
class VotesNotifier extends StateNotifier<Map<String, PlaceVotes>> {
  VotesNotifier() : super(const {}) {
    _load();
  }

  static const _key = 'place_votes_v1';

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      state = {
        for (final e in m.entries)
          e.key: PlaceVotes(
            up: (e.value['up'] as num).toInt(),
            down: (e.value['down'] as num).toInt(),
            mine: (e.value['mine'] as num).toInt(),
          ),
        ...state,
      };
    } catch (_) {}
  }

  /// [value]: 1 beğendim, -1 beğenmedim. Aynı oya tekrar basmak oyu geri alır.
  Future<void> vote(String placeId, int value) async {
    final v = state[placeId] ?? const PlaceVotes();
    var up = v.up, down = v.down;
    if (v.mine == 1) up--;
    if (v.mine == -1) down--;
    final mine = v.mine == value ? 0 : value;
    if (mine == 1) up++;
    if (mine == -1) down++;
    state = {...state, placeId: PlaceVotes(up: up, down: down, mine: mine)};
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _key,
        jsonEncode({
          for (final e in state.entries)
            e.key: {'up': e.value.up, 'down': e.value.down, 'mine': e.value.mine}
        }));
  }
}

final votesProvider =
    StateNotifierProvider<VotesNotifier, Map<String, PlaceVotes>>(
        (ref) => VotesNotifier());

/// Bir önericinin güvenilirliği: önerdiği tüm mekanlara gelen oylardan.
class AuthorTrust {
  final int up;
  final int down;
  const AuthorTrust(this.up, this.down);

  int get total => up + down;

  /// 0-100. Az oyda uç değerlere kaçmasın diye 2 olumlu + 1 olumsuz
  /// "varsayılan oy" eklenir (yeni önerici ~%67'den başlar).
  int get percent => ((up + 2) / (total + 3) * 100).round();

  String get label {
    if (total < 3) return 'Yeni Önerici';
    if (percent >= 85) return 'Çok Güvenilir';
    if (percent >= 65) return 'Güvenilir';
    return 'Az Güvenilir';
  }

  /// Sıralamada kullanılacak skor (50-100).
  int get score => 50 + percent ~/ 2;

  static AuthorTrust of(
      String? author, List<PlaceModel> places, Map<String, PlaceVotes> votes) {
    var up = 0, down = 0;
    for (final p in places) {
      if (p.authorName == null || p.authorName != author) continue;
      final v = votes[p.id];
      if (v == null) continue;
      up += v.up;
      down += v.down;
    }
    return AuthorTrust(up, down);
  }
}

final authorTrustProvider = Provider.family<AuthorTrust, String?>((ref, a) =>
    AuthorTrust.of(a, ref.watch(userPlacesProvider), ref.watch(votesProvider)));
